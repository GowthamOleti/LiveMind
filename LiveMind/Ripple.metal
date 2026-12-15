#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// The tap ripple from Brink (`Ripple` in Brink's Shaders.metal), copied as it is.

/// Ripple (ondulacion) effect for taps, adapted from:
/// https://swiftuisnippets.wordpress.com/2024/06/27/efecto-de-ondulacion-usando-metal-shaders-en-swiftui/
[[ stitchable ]]
half4 Ripple(
    float2 position,
    SwiftUI::Layer layer,
    float2 origin,
    float time,
    float amplitude,
    float frequency,
    float decay,
    float speed
) {
    // The distance of the current pixel position from `origin`.
    float distance = length(position - origin);
    // The amount of time it takes for the ripple to arrive at the current pixel position.
    float delay = distance / speed;

    // Adjust for delay, clamp to 0.
    float t = max(0.0, time - delay);

    // The ripple is a sine wave scaled by an exponential decay.
    float rippleAmount = amplitude * sin(frequency * t) * exp(-decay * t);

    // A vector of length 1 that points away from origin.
    float2 n = (position - origin) / max(distance, 0.001);
    float2 newPosition = position + rippleAmount * n;

    half4 color = layer.sample(newPosition);
    // Lighten or darken based on ripple sign/magnitude.
    color.rgb += half(0.3 * (rippleAmount / max(amplitude, 0.0001)) * color.a);
    return color;
}
