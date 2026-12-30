#include <metal_stdlib>
using namespace metal;

// Formula aligns every field to four bytes, including the first matrix at byte 44.
struct Metal_Kernel {
    uint mode;
    uint src_linear;
    uint dst_linear;
    float opacity;
    int origin[2];
    int clip[4];
    uint count;
    float matrices[8][20];
    uint blend;
    float scale;
    uint clamp_edges;
};
static_assert(sizeof(Metal_Kernel) == 696, "Metal_Kernel layout");

static float4 layer_blend(float4 src, float4 dst, uint mode, bool linear);
static float4 spatial_sample(texture2d<float, access::read> image, float2 tc, bool clamp_edges);

static float3 encode_srgb(float3 value) {
    float3 c = saturate(value);
    return select(1.055f * pow(c, float3(1.0f / 2.4f)) - 0.055f, c * 12.92f, c <= 0.0031308f);
}

static float3 decode_srgb(float3 value) {
    float3 c = saturate(value);
    return select(pow((c + 0.055f) / 1.055f, float3(2.4f)), c / 12.92f, c <= 0.04045f);
}

static float matrix_row(constant float *row, float4 v) {
    return dot(float4(row[0], row[1], row[2], row[3]), v) + row[4];
}

static float4 transform_color(float4 c, constant Metal_Kernel &p, texture2d<float> lut) {
    if (p.mode != 1 && p.count == 0 && p.src_linear == p.dst_linear) return c;

    // A bias or the first LUT entry can give a transparent texel nonzero alpha.
    float4 v = float4(0.0f, 0.0f, 0.0f, c.a);
    if (c.a > 0.0f) v.rgb = c.rgb / c.a;
    if (p.src_linear) v.rgb = encode_srgb(v.rgb);
    if (p.mode == 1) {
        constexpr sampler table(coord::normalized, address::clamp_to_edge, filter::linear);
        float4 u = (saturate(v) * 255.0f + 0.5f) / 256.0f;
        v = float4(lut.sample(table, float2(u.r, 0.5f), level(0)).r,
                   lut.sample(table, float2(u.g, 0.5f), level(0)).g,
                   lut.sample(table, float2(u.b, 0.5f), level(0)).b,
                   lut.sample(table, float2(u.a, 0.5f), level(0)).a);
    } else {
        for (uint k = 0; k < p.count; ++k) {
            constant float *m = p.matrices[k];
            v = saturate(float4(matrix_row(m, v), matrix_row(m + 5, v),
                                matrix_row(m + 10, v), matrix_row(m + 15, v)));
        }
    }
    if (p.dst_linear) v.rgb = decode_srgb(v.rgb);
    return float4(v.rgb * v.a, v.a);
}

kernel void effects(texture2d<float, access::read> source [[texture(0)]],
                    texture2d<float, access::read_write> destination [[texture(1)]],
                    texture2d<float> lut [[texture(2)]],
                    texture2d<float, access::read> mask [[texture(3)]],
                    texture2d<float, access::write> output [[texture(4)]],
                    constant Metal_Kernel &p [[buffer(0)]],
                    constant uint &has_mask [[buffer(1)]],
                    uint2 pixel [[thread_position_in_grid]]) {
    if (p.mode == 3) {
        if (pixel.x >= output.get_width() || pixel.y >= output.get_height()) return;
        float4 c = source.read(pixel);
        // cpu_encode_bgra encodes premultiplied RGB. Metal handles BGRA channel order.
        if (p.src_linear) c.rgb = encode_srgb(c.rgb);
        output.write(c, pixel);
        return;
    }

    uint2 target = pixel;
    if (p.mode == 0) {
        int2 pos = int2(pixel) + int2(p.origin[0], p.origin[1]);
        if (pos.x < p.clip[0] || pos.y < p.clip[1] || pos.x >= p.clip[2] || pos.y >= p.clip[3]) return;
        target = uint2(pos);
    }
    if (target.x >= destination.get_width() || target.y >= destination.get_height()) return;
    float4 texel = p.scale > 0.0f
        ? spatial_sample(source, (float2(pixel) + 0.5f) * p.scale, p.clamp_edges != 0)
        : source.read(pixel);
    float4 c = transform_color(texel, p, lut);
    if (p.mode == 0) {
        float coverage = has_mask ? mask.read(pixel).r : 1.0f;
        c *= p.opacity * coverage;
        c = layer_blend(c, destination.read(target), p.blend, p.dst_linear != 0);
    }
    destination.write(c, target);
}
