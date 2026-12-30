// Included after effects.metal for the sRGB transfer functions.
struct Pass_Constants {
    float2 src_origin;
    float src_scale;
    uint mode;
    float2 src_size;
    float2 src_dim;
    float2 dst_origin;
    float dst_scale;
    uint flags;
    float2 src2_origin;
    float src2_scale;
    uint taps;
    float2 src2_size;
    float2 src2_dim;
    float2 dir;
    float2 offset;
    float4 color;
    uint matrix_count;
    float dst_size[2]; // Formula packs this pair at byte 116.
    float factor;
    float4 tap[32];
    float4 m[40];
};
static_assert(sizeof(Pass_Constants) == 1280, "Pass_Constants layout");

enum Spatial_Mode : uint {
    MODE_BLUR = 1, MODE_DOWNSAMPLE = 2, MODE_SHADOW = 3, MODE_MASK = 4,
    MODE_KAWASE_DOWN = 6, MODE_KAWASE_UP = 7
};

enum Spatial_Flag : uint {
    PASS_IN_LINEAR = 1, PASS_OUT_LINEAR = 2, PASS_CLAMP = 4, PASS_SRC2_LINEAR = 8,
    PASS_MASK_LUMINANCE = 16, PASS_MASK_DEST = 32, PASS_MASK_APPLY = 64
};

// RGBA32Float can lack hardware filtering. Each texture covers exactly its valid texels.
static float4 spatial_sample(texture2d<float, access::read> image, float2 tc, bool clamp_edges) {
    uint2 last = uint2(image.get_width(), image.get_height()) - 1u;
    float2 pos = tc - 0.5f;
    float2 bounded = clamp(pos, float2(0.0f), float2(last));
    uint2 lo = uint2(bounded);
    uint2 hi = min(lo + 1u, last);
    float2 w = bounded - float2(lo);
    float4 top = mix(image.read(lo), image.read(uint2(hi.x, lo.y)), w.x);
    float4 bottom = mix(image.read(uint2(lo.x, hi.y)), image.read(hi), w.x);
    float4 c = mix(top, bottom, w.y);
    if (clamp_edges) return c;

    // Only the part of the footprint inside the texture contributes at a transparent edge.
    float2 inside = saturate(1.0f - abs(pos - bounded));
    return c * (inside.x * inside.y);
}

static float4 spatial_color(texture2d<float, access::read> image, float2 tc, bool clamp_edges, bool linear_input) {
    float4 c = spatial_sample(image, tc, clamp_edges);
    if (!linear_input) return c;
    if (c.a <= 0.0f) return float4(0.0f);
    return float4(encode_srgb(c.rgb / c.a) * c.a, c.a);
}

kernel void spatial(texture2d<float, access::read> src [[texture(0)]],
                    texture2d<float, access::read> src2 [[texture(1)]],
                    texture2d<float, access::write> dst [[texture(2)]],
                    constant Pass_Constants &p [[buffer(0)]],
                    uint2 pixel [[thread_position_in_grid]]) {
    if (pixel.x >= dst.get_width() || pixel.y >= dst.get_height()) return;
    float2 point = p.dst_origin + (float2(pixel) + 0.5f) / p.dst_scale;
    float2 tc = (point - p.src_origin) * p.src_scale;
    bool edges = (p.flags & PASS_CLAMP) != 0;
    bool lin = (p.flags & PASS_IN_LINEAR) != 0;
    float4 c = float4(0.0f);

    if (p.mode == MODE_BLUR) {
        for (uint i = 0; i < min(p.taps, 64u); ++i) {
            float4 pair = p.tap[i / 2];
            float2 ow = (i & 1u) ? pair.zw : pair.xy;
            if (i == 0) {
                c += ow.y * spatial_color(src, tc, edges, lin);
            } else {
                float2 d = p.dir * ow.x;
                c += ow.y * (spatial_color(src, tc + d, edges, lin)
                           + spatial_color(src, tc - d, edges, lin));
            }
        }
    } else if (p.mode == MODE_DOWNSAMPLE) {
        // Each bilinear tap covers a pair of texels on each axis.
        uint n = uint(p.factor * 0.5f + 0.5f);
        float first = 1.0f - float(n);
        for (uint y = 0; y < n; ++y) {
            for (uint x = 0; x < n; ++x) {
                float2 d = first + 2.0f * float2(x, y);
                c += spatial_color(src, tc + d, edges, lin);
            }
        }
        c /= float(n * n);
    } else if (p.mode == MODE_KAWASE_DOWN || p.mode == MODE_KAWASE_UP) {
        float2 d = p.offset;
        float4 center = spatial_color(src, tc, edges, lin);
        float4 corners = spatial_color(src, tc - d, edges, lin)
                       + spatial_color(src, tc + float2(d.x, -d.y), edges, lin)
                       + spatial_color(src, tc + float2(-d.x, d.y), edges, lin)
                       + spatial_color(src, tc + d, edges, lin);
        if (p.mode == MODE_KAWASE_DOWN) {
            c = center * 0.5f + corners * 0.125f;
        } else {
            float4 sides = spatial_color(src, tc - float2(d.x, 0.0f), edges, lin)
                         + spatial_color(src, tc + float2(d.x, 0.0f), edges, lin)
                         + spatial_color(src, tc - float2(0.0f, d.y), edges, lin)
                         + spatial_color(src, tc + float2(0.0f, d.y), edges, lin);
            c = (center * 4.0f + sides * 2.0f + corners) * (1.0f / 16.0f);
        }
    } else if (p.mode == MODE_SHADOW || p.mode == MODE_MASK) {
        float2 tc2 = (point - p.src2_origin) * p.src2_scale;
        float4 layer = spatial_color(src2, tc2, edges, (p.flags & PASS_SRC2_LINEAR) != 0);
        if (p.mode == MODE_MASK) {
            float s = layer.a;
            if (p.flags & PASS_MASK_LUMINANCE)
                s = saturate(dot(layer.rgb, float3(0.2125f, 0.7154f, 0.0721f)));
            // Coverage scales premultiplied content in its original color space.
            if (p.flags & PASS_MASK_APPLY) {
                c = spatial_sample(src, tc, edges) * s;
            } else {
                if (p.flags & PASS_MASK_DEST) {
                    float d = spatial_sample(src, tc, edges).a;
                    switch ((p.flags >> 8) & 3u) {
                        case 0: s = s + d * (1.0f - s); break;
                        case 1: s = s * (1.0f - d); break;
                        case 2: s = s * d; break;
                        case 3: s = s * (1.0f - d) + d * (1.0f - s); break;
                    }
                }
                c = float4(s);
            }
            dst.write(c, pixel);
            return;
        }
        // Shadow offsets use screen pixels. Kawase offsets use source texels.
        float2 shadow_tc = (point - p.offset - p.src_origin) * p.src_scale;
        float a = spatial_sample(src, shadow_tc, edges).a;
        float4 shadow = float4(p.color.rgb * p.color.a, p.color.a) * a;
        c = layer + shadow * (1.0f - layer.a);
    }

    if (p.flags & PASS_OUT_LINEAR) {
        if (c.a <= 0.0f) c = float4(0.0f);
        else c.rgb = decode_srgb(c.rgb / c.a) * c.a;
    }
    dst.write(c, pixel);
}
