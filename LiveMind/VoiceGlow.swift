import SwiftUI

/// Brink's voice glow on the capture strip: light along the screen's edge that
/// moves the way a voice does. The shader is Brink's, as it is. There is no
/// microphone in the prototype, so the level and the eight bands it reads are
/// made up here to rise and fall like speech: syllables, words, and a breath
/// between phrases.
struct VoiceGlow: View {
    /// Someone is being heard. Off, nothing is drawn: nothing glows at rest.
    var on: Bool
    /// How far the light reaches in from the edge.
    var reach: CGFloat = 110
    /// The light comes down from the top edge instead of up from the bottom.
    var fromTop = false
    var tint: Color = .white
    var intensity: Double = 1.25

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityDimFlashingLights) private var dimFlashing

    var body: some View {
        ZStack {
            Color.clear
            if on, !reduceMotion, !dimFlashing {
                GeometryReader { proxy in
                    let width = proxy.size.width
                    TimelineView(.animation(minimumInterval: 1 / 30)) { tl in
                        let t = tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1000)
                        let voice = Speech.at(t)
                        Rectangle()
                            .fill(tint)
                            .frame(width: width, height: reach)
                            .colorEffect(ShaderLibrary.voiceEdgeGlow(
                                .float2(Float(width), Float(reach)),
                                .float(Float(t)),
                                .float(voice.level),
                                .float4(voice.bands[0], voice.bands[1], voice.bands[2], voice.bands[3]),
                                .float4(voice.bands[4], voice.bands[5], voice.bands[6], voice.bands[7]),
                                .float(Float(intensity)),
                                .color(tint)))
                    }
                }
                .frame(height: reach)
                .scaleEffect(y: fromTop ? -1 : 1, anchor: .center)
                .transition(.opacity)
            }
        }
        .frame(height: reach)
        .animation(.easeInOut(duration: 0.5), value: on)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// A stand-in for a voice: a function of time only, so it needs no state.
    private enum Speech {
        static func at(_ t: Double) -> (level: Float, bands: [Float]) {
            // A phrase lasts a few seconds, then there is a breath.
            let swell: Double = 0.5 + 0.5 * sin(t * 0.83) * cos(t * 0.31 + 1.2)
            let drift: Double = 0.25 * sin(t * 0.47)
            let phrase: Double = smooth(0.05, 0.45, swell + drift)
            // Words inside it, and syllables inside those.
            let word: Double = 0.55 + 0.45 * sin(t * 2.9 + sin(t * 1.3))
            let syllable: Double = pow(abs(sin(t * 6.1 + 0.6 * sin(t * 2.3))), 0.7)
            let level: Double = phrase * (0.28 + 0.72 * word * syllable)
            var bands: [Float] = []
            for i in 0..<8 {
                let f = Double(i)
                // Low bands carry the voice; the high ones flick with consonants.
                let weight: Double = 1 - f * 0.085
                let wobble: Double = 0.5 + 0.5 * sin(t * (3.1 + f * 0.9) + f * 1.7)
                let flick: Double = pow(abs(sin(t * 9.3 + f)), 6) * 0.5
                let hiss: Double = f > 4 ? flick * phrase * 0.6 : 0
                let body: Double = level * (0.35 + 0.65 * wobble) * weight
                bands.append(Float(min(1, max(0, body + hiss))))
            }
            return (Float(level), bands)
        }

        private static func smooth(_ a: Double, _ b: Double, _ x: Double) -> Double {
            let t = min(1, max(0, (x - a) / (b - a)))
            return t * t * (3 - 2 * t)
        }
    }
}
