import SwiftUI

/// LiveMind's settings for the MF kit (MFKit.swift, kept exactly as it was given).
/// Ink on white like the rest of the app; the only colour is in the finishing
/// effects, which borrow the Ask glow's violet, blue and cyan.
struct LiveMindLook: MFLook {
    var isDark: Bool { false }
    var surface: Color { .white }
    var fill: Color { LM.ink }
    var fillHover: Color { Color(white: 0.16) }
    var ink: Color { LM.ink }
    var ink2: Color { LM.ink2 }
    var focus: Color { LM.ink }

    var size: Double { 44 }
    var roundness: Double { 1 }
    var pad: Double { 4 }
    var shadow: Double { 0.5 }
    var tray: Bool { false }
    var speed: Double { 1 }
    var bounce: Double { 0.7 }
    var blur: Double { 1 }
    var press: Double { 1 }

    // Sparks and embers are drawn in code and work as they are. Holo, glitch,
    // aura and flare need the kit's two Metal shaders, which are not in the app.
    var doneEffect: String { "sparks" }
    var doneLength: Double { 1 }
    var doneStrength: Double { 1 }
    var doneSize: Double { 1.15 }
    // The Done bar is wide, so it takes this many to read as a burst.
    var doneCount: Int { 40 }
    var sheenColor: Color { .white }
    var holoA: Color { Color(mfHex: 0x8B7CFF) }
    var holoB: Color { Color(mfHex: 0x5AA8FF) }
    var holoC: Color { Color(mfHex: 0x6FE3F2) }
    var holoGlitter: Color { .white }
    var sparkA: Color { Color(mfHex: 0x8B7CFF) }
    var sparkB: Color { Color(mfHex: 0x5AA8FF) }
    var sparkC: Color { Color(mfHex: 0x6FE3F2) }
    var sparkD: Color { LM.ink }
    var auraA: Color { Color(mfHex: 0x8B7CFF) }
    var auraB: Color { Color(mfHex: 0x5AA8FF) }
    var auraC: Color { Color(mfHex: 0x6FE3F2) }

    var errorEffect: String { "embers" }
    var errorLength: Double { 1 }
    var errorStrength: Double { 1 }
    var errorSize: Double { 1 }
    var errorCount: Int { 10 }
    var glitchA: Color { LM.ink }
    var glitchB: Color { LM.ink2 }
    var emberA: Color { LM.ink }
    var emberB: Color { LM.ink2 }
    var emberC: Color { LM.ink3 }
    var flareA: Color { LM.ink }
    var flareB: Color { LM.ink2 }
    var flareC: Color { LM.ink3 }
}

extension MFTheme {
    static let liveMind = LiveMindLook().mfTheme
}

/// A number that rolls to its next value: digits slide up when it grows and
/// down when it shrinks. Takes its font and colour from where it is used.
struct Rolling: View {
    let text: String
    /// The type size it sits in, which sets how far a digit travels.
    var size: CGFloat = 15

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(_ text: String, size: CGFloat = 15) {
        self.text = text
        self.size = size
    }

    var body: some View {
        if reduceMotion {
            Text(text)
        } else {
            MFMorphText(text, t: .liveMind, em: size)
        }
    }
}
