// Mode numbers follow BLEND_* in rect.bento. CSS uses straight sRGB colors.
static float layer_hard_light(float b, float s) {
    if (s <= 0.5f) return b * 2.0f * s;
    float t = 2.0f * s - 1.0f;
    return b + t - b * t;
}

static float layer_channel(float b, float s, uint mode) {
    switch (mode) {
        case 1: return b * s; // Multiply
        case 2: return b + s - b * s; // Screen
        case 3: return layer_hard_light(s, b); // Overlay
        case 4: return min(b, s); // Darken
        case 5: return max(b, s); // Lighten
        case 6: // Color dodge
            if (b <= 0.0f) return 0.0f;
            if (s >= 1.0f) return 1.0f;
            return min(1.0f, b / (1.0f - s));
        case 7: // Color burn
            if (b >= 1.0f) return 1.0f;
            if (s <= 0.0f) return 0.0f;
            return 1.0f - min(1.0f, (1.0f - b) / s);
        case 8: return layer_hard_light(b, s);
        case 9: { // Soft light
            if (s <= 0.5f) return b - (1.0f - 2.0f * s) * b * (1.0f - b);
            float d = b <= 0.25f ? ((16.0f * b - 12.0f) * b + 4.0f) * b : sqrt(b);
            return b + (2.0f * s - 1.0f) * (d - b);
        }
        case 10: return abs(b - s); // Difference
        case 11: return b + s - 2.0f * b * s; // Exclusion
        default: return s;
    }
}

static float layer_lum(float3 c) {
    return dot(c, float3(0.3f, 0.59f, 0.11f));
}

static float3 layer_set_lum(float3 c, float target) {
    c += target - layer_lum(c);
    float l = layer_lum(c);
    float lo = min(c.r, min(c.g, c.b));
    float hi = max(c.r, max(c.g, c.b));
    if (lo < 0.0f) c = l + (c - l) * l / max(l - lo, 1e-6f);
    if (hi > 1.0f) c = l + (c - l) * (1.0f - l) / max(hi - l, 1e-6f);
    return c;
}

static float layer_sat(float3 c) {
    return max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
}

static float3 layer_set_sat(float3 c, float target) {
    float span = layer_sat(c);
    if (span <= 0.0f) return float3(0.0f);
    return (c - min(c.r, min(c.g, c.b))) * target / span;
}

static float3 layer_color(float3 b, float3 s, uint mode) {
    switch (mode) {
        case 12: return layer_set_lum(layer_set_sat(s, layer_sat(b)), layer_lum(b)); // Hue
        case 13: return layer_set_lum(layer_set_sat(b, layer_sat(s)), layer_lum(b)); // Saturation
        case 14: return layer_set_lum(s, layer_lum(b)); // Color
        case 15: return layer_set_lum(b, layer_lum(s)); // Luminosity
        default: return float3(layer_channel(b.r, s.r, mode),
                               layer_channel(b.g, s.g, mode),
                               layer_channel(b.b, s.b, mode));
    }
}

static float4 layer_blend(float4 src, float4 dst, uint mode, bool linear) {
    if (mode == 0) return src + (1.0f - src.a) * dst;

    float asrc = saturate(src.a);
    float ab = saturate(dst.a);
    float3 cs = asrc > 0.0f ? src.rgb / asrc : float3(0.0f);
    float3 cb = ab > 0.0f ? dst.rgb / ab : float3(0.0f);
    cs = saturate(linear ? encode_srgb(cs) : cs);
    cb = saturate(linear ? encode_srgb(cb) : cb);

    float ao;
    float3 co;
    if (mode == 17) { // Plus lighter
        ao = min(1.0f, asrc + ab);
        co = min(float3(1.0f), cs * asrc + cb * ab);
    } else if (mode == 16) { // Plus darker
        ao = min(1.0f, asrc + ab);
        co = max(float3(0.0f), float3(ao) - (asrc - cs * asrc) - (ab - cb * ab));
    } else {
        float3 mixed = (1.0f - ab) * cs + ab * saturate(layer_color(cb, cs, mode));
        ao = asrc + ab * (1.0f - asrc);
        co = asrc * mixed + (1.0f - asrc) * ab * cb;
    }
    if (ao <= 0.0f) return float4(0.0f);
    float3 rgb = saturate(co / ao);
    return float4((linear ? decode_srgb(rgb) : rgb) * ao, ao);
}
