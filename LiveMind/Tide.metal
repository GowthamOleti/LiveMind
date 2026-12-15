#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// The two shaders the Tide lift draws with: the luminous tide that rises from
// the bottom of the screen, and the light that climbs the screen's rim.

static float tideHash(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

static float tideNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(tideHash(i), tideHash(i + float2(1.0, 0.0)), f.x),
               mix(tideHash(i + float2(0.0, 1.0)), tideHash(i + float2(1.0, 1.0)), f.x), f.y);
}

static float tideFbm(float2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * tideNoise(p);
        p = p * 2.03 + float2(17.1, 9.2);
        a *= 0.5;
    }
    return v;
}

[[ stitchable ]] half4 tideGlow(float2 pos, half4 color,
                                float2 size, float t, float flow, float rise, float2 knob,
                                float pull, float part, float cx,
                                float glow, float pools, float motes, float sink,
                                half4 deepC, half4 indigoC, half4 cobaltC, half4 cyanC,
                                half4 lavenderC, half4 rimC)
{
    float W = size.x;
    float H = size.y;
    float3 deep = float3(deepC.rgb), indigo = float3(indigoC.rgb), cobalt = float3(cobaltC.rgb);
    float3 cyan = float3(cyanC.rgb), lavender = float3(lavenderC.rgb), rim = float3(rimC.rgb);

    // Height above the bottom edge. Sinking tips the tide away from you.
    float up = (H - pos.y) / max(cos(sink), 0.12);
    float xn = pos.x / W;

    // The surface: a slow swell.
    float swell = 0.045 * sin(xn * 7.2 + flow * 0.9)
                + 0.030 * sin(xn * 13.0 - flow * 0.62 + 1.7)
                + 0.10 * (tideFbm(float2(xn * 2.4 + flow * 0.05, flow * 0.08)) - 0.5);
    float top = rise * H * 1.05 * (1.0 + swell);

    // It reaches for the knob.
    float kx = (pos.x - knob.x) / W;
    float nearK = exp(-kx * kx / (2.0 * 0.05 * (0.6 + 0.8 * pull)));
    top += nearK * max(0.0, (H - knob.y) * 1.18 - top + 26.0) * (0.35 + 0.65 * pull);

    // And parts down the middle as the send goes through.
    float px = (pos.x - cx) / W;
    float gap = part * exp(-px * px / (2.0 * 0.035 * (0.3 + part)));
    top *= 1.0 - 0.7 * gap;

    float u = up / max(top, 1.0);
    float a = smoothstep(1.08, 0.16, u);

    float3 c = mix(deep, cobalt, smoothstep(0.0, 0.34, u));
    c = mix(c, indigo, smoothstep(0.26, 0.62, u));
    c = mix(c, lavender, smoothstep(0.52, 0.96, u));

    // Pools of colour drifting through the body.
    float n1 = tideFbm(float2(xn * 2.6 + flow * 0.06, up / H * 4.2 - flow * 0.10));
    float n2 = tideFbm(float2(xn * 3.4 - flow * 0.05 + 7.0, up / H * 3.0 + flow * 0.07 + 3.0));
    c = mix(c, cyan, smoothstep(0.46, 0.78, n1) * 0.75 * pools * (1.0 - 0.45 * clamp(u, 0.0, 1.0)));
    c = mix(c, lavender, smoothstep(0.52, 0.85, n2) * 0.5 * pools);

    // Light gathers round the knob.
    float kd = distance(pos, knob);
    float reach = 70.0 + 60.0 * pull;
    float halo = exp(-kd * kd / (2.0 * reach * reach)) * (0.25 + 0.6 * pull);
    c = mix(c, rim, halo * 0.55);
    a += halo * 0.3 * smoothstep(1.5, 0.6, u);

    // A bright line just under the surface.
    float line = exp(-pow((u - 0.9) / 0.07, 2.0));
    c = mix(c, rim, line * 0.45);
    a += line * 0.10;

    // Motes rising.
    float2 g = float2(pos.x, up - t * 14.0) / 26.0;
    float2 id = floor(g);
    float2 f = fract(g) - 0.5;
    float r = tideHash(id);
    float2 o = (float2(tideHash(id + 3.1), tideHash(id + 7.7)) - 0.5) * 0.6;
    float tw = 0.5 + 0.5 * sin(t * (1.5 + r * 3.0) + r * 40.0);
    float m = smoothstep(0.10, 0.0, length(f - o)) * step(0.72, r) * tw * motes * smoothstep(1.25, 0.45, u);
    c = mix(c, rim, clamp(m, 0.0, 1.0));
    a += m * 0.4;

    a = clamp(a * glow, 0.0, 1.0) * 0.95;
    return half4(half3(c * a), half(a));
}

[[ stitchable ]] half4 tideBorder(float2 pos, half4 color,
                                  float2 size, float t, float corner, float climb,
                                  float width, float strength, float head,
                                  float comet, float cometSpeed,
                                  half4 cyanC, half4 lavenderC, half4 indigoC, half4 rimC)
{
    float W = size.x;
    float H = size.y;
    float3 cyan = float3(cyanC.rgb), lavender = float3(lavenderC.rgb);
    float3 indigo = float3(indigoC.rgb), rim = float3(rimC.rgb);

    float2 hs = size * 0.5;
    float2 p = pos - hs;
    float r = min(corner, min(hs.x, hs.y));
    float2 q = abs(p) - (hs - r);
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    float e = max(-d, 0.0);                       // how far in from the screen's edge

    // Where this point sits along the rim, measured from the bottom centre.
    float sx = hs.x - r;
    float sy = hs.y - r;
    float arc = r * 1.5707963;
    float ax = abs(p.x);
    float s;
    if (q.x > 0.0 && q.y > 0.0) {
        float ang = atan2(q.y, q.x);
        s = p.y > 0.0 ? sx + r * (1.5707963 - ang) : sx + arc + 2.0 * sy + r * ang;
    } else if (q.x > q.y) {
        s = sx + arc + (sy - p.y);
    } else if (p.y > 0.0) {
        s = ax;
    } else {
        s = sx + 2.0 * arc + 2.0 * sy + (sx - ax);
    }
    float sn = s / (W + H);

    // Lit from the bottom up to where the light has climbed.
    float lit = 1.0 - smoothstep(climb - 0.12, climb + 0.015, sn);
    float tip = head * exp(-pow((sn - climb) / 0.04, 2.0));
    // Light runs along the rim in two waves, and the whole rim breathes.
    float shimmer = 0.72 + 0.20 * sin(sn * 14.0 - t * 2.6) + 0.14 * sin(sn * 5.0 + t * 1.7);
    float breathe = 1.0 + 0.14 * sin(t * 2.4);

    // The comet that circles while it works.
    float lap = p.x >= 0.0 ? sn * 0.5 : 1.0 - sn * 0.5;
    float back = fract(t * cometSpeed - lap);
    // The tail fades in behind the head, so its front is never a hard line.
    float tail = exp(-back * 3.6) * smoothstep(0.0, 0.035, back);
    float dot_ = exp(-pow(min(back, 1.0 - back) / 0.03, 2.0));
    float cometI = comet * (tail * 1.1 + dot_ * 1.6);

    // A wide soft band, a nearer bright band, and a line right on the edge.
    float soft = exp(-e / max(width * 0.5, 1.0));
    float near = exp(-e / max(width * 0.16, 1.0));
    float core = exp(-e / 3.5);
    // The comet keeps to the edge; only the steady light reaches far in.
    float I = strength * breathe * (lit * shimmer + tip * 1.1);
    float a = clamp(I * (soft * 0.5 + near * 0.45 + core * 0.6) + cometI * (near * 0.9 + core * 0.6), 0.0, 1.0);

    float3 c = mix(cyan, lavender, smoothstep(0.0, 0.45, sn + 0.08 * sin(t * 0.7)));
    c = mix(c, indigo, smoothstep(0.5, 1.0, sn) * 0.6);
    c = mix(c, rim, clamp(core * 0.8 + tip * 0.6 + dot_ * comet, 0.0, 1.0));

    return half4(half3(c * a), half(a));
}
