#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// From Brink (Shaders.metal), unchanged.

/// Voice-reactive light spilling up from the player's bottom edge.
///
/// Driven by an eight-band spectrum, not by one amplitude. Amplitude alone
/// moves every pixel together, which reads as the whole strip blinking; the
/// bands let the light be uneven along its length and follow pitch — a low
/// voice lifts the left, sibilance lifts the right. `level` stays as a master
/// gain so silence still goes fully dark.
///
/// Drawn in a band whose bottom aligns with the sheet's bottom edge, so the
/// brightest line sits on the edge itself and the light travels upward behind
/// the transport controls. The falloff reaches zero before the band's top; the
/// left and right ends are deliberately NOT tapered, because they are the
/// screen edges and fading them made the light read as an inset panel.
///
/// A shader rather than a `.shadow()`, which is a CPU gaussian on the main
/// thread even at radius 0.
[[ stitchable ]] half4 voiceEdgeGlow(
    float2 position,
    half4 color,
    float2 size,
    float time,
    float level,
    float4 bandsLow,
    float4 bandsHigh,
    float intensity,
    half4 tint
) {
    if (size.x <= 0.0 || size.y <= 0.0 || level <= 0.002) { return half4(0.0); }

    float2 uv = position / size;
    // 0 at the bottom edge, 1 at the top of the band.
    float dist = 1.0 - uv.y;

    // Interpolate between the eight bands across the width, low to high, so
    // the silhouette is continuous rather than eight visible blocks.
    float bands[8] = { bandsLow.x,  bandsLow.y,  bandsLow.z,  bandsLow.w,
                       bandsHigh.x, bandsHigh.y, bandsHigh.z, bandsHigh.w };
    float pos = uv.x * 7.0;
    int index = int(clamp(floor(pos), 0.0, 6.0));
    float frac = clamp(pos - float(index), 0.0, 1.0);
    float energy = mix(bands[index], bands[index + 1], smoothstep(0.0, 1.0, frac));

    float w1 = sin(uv.x * 4.3 - time * 0.90) * 0.5 + 0.5;
    float w2 = sin(uv.x * 7.1 - time * 0.55 + 1.4) * 0.5 + 0.5;
    float flow = 0.78 + 0.22 * (w1 * 0.6 + w2 * 0.4);
    float undulate = 1.0 + 0.26 * ((w1 - 0.5) * 0.7 + (w2 - 0.5) * 0.3);
    float reachScale = clamp((0.42 + 1.70 * energy) * undulate, 0.10, 0.86);
    float d = dist / max(reachScale, 0.04);

    float edgeLine = exp(-d * 22.0);
    // Two terms only. There used to be a third -- `exp(-d * 2.1) * 0.24` --
    // whose job was to carry a faint wash far above the light. It peaked at
    // about 7/255 and then took most of the band's height to reach zero, and a
    // gradient that shallow spread over that many pixels is exactly where
    // 8-bit alpha quantises into visible stripes. The wash was the banding.
    // Steepened the bloom a little to keep the body it was contributing, and
    // now the falloff is genuinely dark long before the top edge.
    float bloom = exp(-d * 4.6) * 0.62;

    // Raised from 0.72 to 0.90: it exists only to hide the layer's own top
    // edge, and at 0.72 it was cutting into the light itself.
    float topGuard = 1.0 - smoothstep(0.90, 1.0, dist);

    // Master gain. Speech sits at middling amplitude for most of a sentence,
    // so a linear map would leave the whole strip dim while someone talks.
    float shaped = pow(level, 0.62);

    float volume = (edgeLine + bloom) * flow * topGuard * shaped * 1.15 * intensity;

    float a = saturate(volume) * 0.90 * float(tint.a);
    // Sub-LSB dither. Whatever ramp is left still crosses a handful of 8-bit
    // alpha steps, and any one of those steps landing on a straight-ish line
    // reads as an edge. A static interleaved-gradient pattern scatters the
    // rounding by well under one level, so the steps dissolve without adding
    // visible noise. Position-only on purpose: no `time` in it, so there is no
    // float precision to lose as the clock grows.
    float dither = fract(52.9829189 * fract(dot(position, float2(0.06711056, 0.00583715))));
    a = max(a + (dither - 0.5) * (1.0 / 255.0), 0.0);

    half alpha = half(a);
    return half4(tint.rgb * alpha, alpha);
}
