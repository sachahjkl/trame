struct Metal_Plane {
    float4 dst, src, frame, bounds;
    float4 rows[3];
    float4 cuts[6];
    float2 screen;
    uint2 target;
    float opacity, taps;
    uint count, mips, src_linear, dst_linear, has_mask, padding;
};
static_assert(sizeof(Metal_Plane) == 256, "Metal_Plane layout");

// RGBA32Float filtering is optional. Scale by the actual dimensions for odd mip sizes.
static float4 plane_level(texture2d<float, access::read> image, float2 tc, uint mip) {
    if (mip == 0) return spatial_sample(image, tc, true);
    uint2 size = uint2(image.get_width(mip), image.get_height(mip));
    float2 scale = float2(size) / float2(image.get_width(), image.get_height());
    float2 pos = clamp(tc * scale - 0.5f, float2(0), float2(size - 1u));
    uint2 lo = uint2(pos);
    uint2 hi = min(lo + 1u, size - 1u);
    float2 w = pos - float2(lo);
    float4 top = mix(image.read(lo, mip), image.read(uint2(hi.x, lo.y), mip), w.x);
    float4 bottom = mix(image.read(uint2(lo.x, hi.y), mip), image.read(hi, mip), w.x);
    return mix(top, bottom, w.y);
}

static float4 plane_filter(texture2d<float, access::read> image, constant Metal_Plane &p,
                           float2 uv, float2 dx, float2 dy) {
    // The eigenvectors of J transpose J give the screen directions of the footprint axes.
    float a = dot(dx, dx), b = dot(dx, dy), c = dot(dy, dy);
    float mid = (a + c) * 0.5f;
    float disc = length(float2((a - c) * 0.5f, b));
    float major = sqrt(mid + disc);
    float minor = sqrt(max(mid - disc, 0.0f));
    float2 axis = a >= c ? float2(1, 0) : float2(0, 1);
    if (abs(b) > 1e-12f * (a + c)) {
        axis = normalize(a >= c ? float2(mid + disc - c, b) : float2(b, mid + disc - a));
    }
    float2 span = axis.x * dx + axis.y * dy;
    float ratio = p.mips ? major / max(minor, 1e-3f) : major;
    float taps = clamp(ceil(ratio - 0.05f), 1.0f, p.taps);
    float lod = 0.0f;
    if (p.mips) {
        lod = log2(max(max(major / taps, minor), 1.0f));
        lod = min(lod, float(image.get_num_mip_levels() - 1u));
    }
    uint low = uint(lod), high = uint(ceil(lod));
    float margin = 0.5f * exp2(float(high));
    float2 lo = p.bounds.xy + margin;
    float2 hi = max(p.bounds.zw - margin, lo);
    float4 sum = float4(0);
    for (uint k = 0; k < uint(taps); ++k) {
        float2 tc = clamp(uv + span * ((float(k) + 0.5f) / taps - 0.5f), lo, hi);
        float4 color = plane_level(image, tc, low);
        if (high != low) color = mix(color, plane_level(image, tc, high), lod - float(low));
        sum += color;
    }
    return sum / taps;
}

kernel void project_plane(texture2d<float, access::read> source [[texture(0)]],
                          texture2d<float, access::read_write> destination [[texture(1)]],
                          texture2d<float, access::read> mask [[texture(2)]],
                          constant Metal_Plane &p [[buffer(0)]],
                          uint2 pixel [[thread_position_in_grid]]) {
    float2 screen = p.screen + float2(pixel) + 0.5f;
    // Intersect the two lines Hx - screen.x Hw and Hy - screen.y Hw in plane space.
    float3 hw = p.rows[2].xyz;
    float3 x = p.rows[0].xyz - screen.x * hw;
    float3 y = p.rows[1].xyz - screen.y * hw;
    float3 q = cross(x, y);
    if (q.z == 0.0f) return;
    float2 local = q.xy / q.z;
    float3 point = float3(local, 1.0f);
    float w = dot(hw, point);
    if (!(w > 0.0f)) return;
    for (uint k = 0; k < p.count; ++k) {
        if (dot(p.cuts[k].xyz, point) < 0.0f) return;
    }

    // Keep the vertex shader's 64-texel growth limit near the horizon and hard tile seams.
    float4 grow = select(float4(0), float4(64), abs(p.dst - p.frame) < 0.01f);
    if (any(local < p.dst.xy - grow.xy) || any(local >= p.dst.zw + grow.zw)) return;
    float2 delta = local - (p.frame.xy + p.frame.zw) * 0.5f;
    float2 d = abs(delta) - (p.frame.zw - p.frame.xy) * 0.5f;
    float2 outside = max(d, float2(0));
    float distance = length(outside) + min(max(d.x, d.y), 0.0f);
    float2 normal = d.x > d.y ? float2(1, 0) : float2(0, 1);
    if (distance > 0.0f) normal = outside / distance;
    normal *= select(float2(1), float2(-1), delta < 0.0f);

    // Implicit differentiation gives the inverse Jacobian without neighbouring threads.
    float2 dx = float2(y.y, -y.x) * (w / q.z);
    float2 dy = float2(-x.y, x.x) * (w / q.z);
    float width = length(float2(dot(normal, dx), dot(normal, dy)));
    float coverage = saturate(0.5f - distance / max(width, 1e-6f));
    if (p.has_mask) coverage *= mask.read(pixel).r;
    if (coverage <= 0.0f) return;

    float2 scale = (p.src.zw - p.src.xy) / (p.dst.zw - p.dst.xy);
    float2 uv = p.src.xy + (local - p.dst.xy) * scale;
    float4 color = plane_filter(source, p, uv, dx * scale, dy * scale);
    if (color.a <= 0.0f) return;
    if (p.src_linear != p.dst_linear) {
        float3 rgb = color.rgb / color.a;
        color.rgb = (p.src_linear ? encode_srgb(rgb) : decode_srgb(rgb)) * color.a;
    }
    color *= p.opacity * coverage;
    uint2 target = p.target + pixel;
    destination.write(color + destination.read(target) * (1.0f - color.a), target);
}
