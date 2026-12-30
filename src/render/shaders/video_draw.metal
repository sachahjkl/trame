struct Metal_Video_Draw {
    float4 dst, src, radii, tint;
    float4 inverse[2];
    float2 grow, corner;
    uint2 target;
    float2 screen;
    uint filter, tile, src_linear, dst_linear;
    uint clip_count, plain, circle, padding;
};
static_assert(sizeof(Metal_Video_Draw) == 160, "Metal_Video_Draw layout");

// Clip_Data layout. The CPU resolves each retained slot into its screen-to-clip transform.
struct Metal_Video_Clip {
    float4 inverse;
    float2 offset;
    float px;
    uint parent;
    float2 center, half_size;
    float4 radii;
    uint kind, first, count, flags;
    uint4 slot;
};
static_assert(sizeof(Metal_Video_Clip) == 96, "Clip_Data layout");

static float3 video_rrect(float2 p, float2 half_size, float4 radii, float2 corner) {
    float radius = p.x < 0.0f ? (p.y < 0.0f ? radii.x : radii.y) : (p.y < 0.0f ? radii.z : radii.w);
    float r = min(radius * corner.y, min(half_size.x, half_size.y));
    float2 d = abs(p) - half_size + r;
    float2 q = max(d, 0.0f);
    float len = length(q);
    float outside = len;
    if (corner.x > 2.01f) {
        float2 powers = pow(max(q, 1e-6f), float2(corner.x));
        outside = pow(powers.x + powers.y, 1.0f / corner.x);
    }
    float2 normal = d.x > d.y ? float2(1, 0) : float2(0, 1);
    if (q.x > 0.0f && q.y > 0.0f) normal = q / len;
    normal *= select(float2(1), float2(-1), p < 0.0f);
    return float3(min(max(d.x, d.y), 0.0f) + outside - r, normal);
}

static float video_ellipse(float2 p, float2 half_size) {
    float2 r = max(half_size, 1e-4f);
    if (abs(r.x - r.y) < 1e-4f) return length(p) - r.x;
    float k0 = length(p / r);
    float k1 = length(p / (r * r));
    return k1 > 1e-6f ? k0 * (k0 - 1.0f) / k1 : -min(r.x, r.y);
}

static bool video_inside(int winding, bool evenodd) {
    return evenodd ? (winding & 1) != 0 : winding != 0;
}

static float video_polygon(device const float2 *points, uint count, float2 p, bool evenodd) {
    if (count < 3u) return 1e9f;
    int winding = 0;
    float2 a = points[count - 1u];
    bool starts = a.x > 1e29f;
    for (uint k = 0; k < count; ++k) {
        float2 b = points[k];
        if (b.x > 1e29f) { starts = true; continue; }
        if (starts) { a = b; starts = false; continue; }
        float2 e = b - a, w = p - a;
        float side = e.x * w.y - e.y * w.x;
        if (a.y <= p.y) {
            if (b.y > p.y && side > 0.0f) ++winding;
        } else if (b.y <= p.y && side < 0.0f) {
            --winding;
        }
        a = b;
    }
    // Measure distance only to edges where the fill changes, including in overlapping contours.
    bool inside = video_inside(winding, evenodd);
    float d = 1e30f;
    a = points[count - 1u];
    starts = a.x > 1e29f;
    for (uint k = 0; k < count; ++k) {
        float2 b = points[k];
        if (b.x > 1e29f) { starts = true; continue; }
        if (starts) { a = b; starts = false; continue; }
        float2 e = b - a, w = p - a;
        float side = e.x * w.y - e.y * w.x;
        if (side == 0.0f) side = -e.y;
        if (side == 0.0f) side = e.x;
        if (video_inside(winding - (side > 0.0f ? 1 : -1), evenodd) != inside) {
            float t = saturate(dot(w, e) / max(dot(e, e), 1e-12f));
            float2 q = w - e * t;
            d = min(d, dot(q, q));
        }
        a = b;
    }
    return inside ? -sqrt(d) : sqrt(d);
}

static float video_clip(constant Metal_Video_Clip &c, device const float2 *points, float2 p, float2 corner) {
    float2 local = c.inverse.xy * p.x + c.inverse.zw * p.y + c.offset;
    float d;
    if (c.kind == 1) {
        d = video_ellipse(local - c.center, c.half_size);
    } else if (c.kind == 2) {
        d = video_polygon(points + c.first, c.count, local, (c.flags & 2u) != 0);
    } else {
        if ((c.flags & 1u) != 0) corner = float2(2, 1);
        d = video_rrect(local - c.center, c.half_size, c.radii, corner).x;
    }
    return saturate(0.5f - d * c.px);
}

static float4 video_sample(texture2d<float> source, constant Metal_Video_Draw &p, float2 uv, float2 dx, float2 dy) {
    constexpr sampler nearest(coord::normalized, address::clamp_to_edge, filter::nearest);
    constexpr sampler clamp_image(coord::normalized, address::clamp_to_edge, filter::linear, mip_filter::linear);
    constexpr sampler repeat_image(coord::normalized, address::repeat, filter::linear, mip_filter::linear);
    float2 dim = float2(source.get_width(), source.get_height());
    float2 a = min(p.src.xy, p.src.zw), b = max(p.src.xy, p.src.zw);
    if (p.filter == 2 || (p.filter == 1 && max(dot(dx, dx), dot(dy, dy)) <= 1.001f)) {
        float2 tc;
        if (p.tile) {
            tc = floor(uv - floor(uv / dim) * dim);
        } else {
            float2 lo = clamp(floor(a), float2(0), dim - 1.0f);
            float2 hi = clamp(ceil(b) - 1.0f, lo, dim - 1.0f);
            tc = clamp(floor(uv), lo, hi);
        }
        return source.sample(nearest, (tc + 0.5f) / dim, level(0));
    }

    // Keep the mip level based on the affine texel footprint, even where the crop clamps coordinates.
    float lod = log2(max(max(length(dx), length(dy)), 1.0f));
    if (p.tile) return source.sample(repeat_image, uv / dim, level(lod));
    float2 inset = min((b - a) * 0.5f, 0.5f);
    return source.sample(clamp_image, clamp(uv, a + inset, b - inset) / dim, level(lod));
}

kernel void draw_video(texture2d<float> source [[texture(0)]],
                       texture2d<float, access::read_write> destination [[texture(1)]],
                       constant Metal_Video_Draw &p [[buffer(0)]],
                       constant Metal_Video_Clip *clips [[buffer(1)]],
                       device const float2 *points [[buffer(2)]],
                       uint2 pixel [[thread_position_in_grid]]) {
    float2 screen = p.screen + float2(pixel) + 0.5f;
    float3 pos = float3(screen, 1.0f);
    float2 local = float2(dot(p.inverse[0].xyz, pos), dot(p.inverse[1].xyz, pos));
    if (any(local < p.dst.xy - p.grow) || any(local >= p.dst.zw + p.grow)) return;
    float2 dx = float2(p.inverse[0].x, p.inverse[1].x);
    float2 dy = float2(p.inverse[0].y, p.inverse[1].y);
    float2 size = p.dst.zw - p.dst.xy;
    float coverage = 1.0f;
    if (!p.plain) {
        float3 sdf = video_rrect(local - p.dst.xy - size * 0.5f, size * 0.5f, p.radii,
                                 p.circle ? float2(2, 1) : p.corner);
        float width = length(float2(dot(sdf.yz, dx), dot(sdf.yz, dy)));
        coverage = saturate(0.5f - sdf.x / max(width, 1e-6f));
    }
    for (uint k = 0; k < p.clip_count && coverage > 0.0f; ++k) coverage *= video_clip(clips[k], points, screen, p.corner);
    if (coverage <= 0.0f) return;

    float2 scale = (p.src.zw - p.src.xy) / size;
    float2 uv = p.src.xy + (local - p.dst.xy) * scale;
    float4 color = video_sample(source, p, uv, dx * scale, dy * scale);
    if (color.a <= 0.0f) return;
    if (p.src_linear != p.dst_linear) {
        float3 straight = color.rgb / color.a;
        color.rgb = (p.src_linear ? encode_srgb(straight) : decode_srgb(straight)) * color.a;
    }
    color.rgb *= p.dst_linear ? p.tint.rgb : encode_srgb(p.tint.rgb);
    color *= saturate(p.tint.a * coverage);
    uint2 target = p.target + pixel;
    destination.write(color + destination.read(target) * (1.0f - color.a), target);
}
