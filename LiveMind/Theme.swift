import SwiftUI
import UIKit
import CoreText

/// LiveMind's monochrome system. Color lives only in the illustrations.
enum LM {
    static let ink = Color(white: 0.07)
    static let ink2 = Color(white: 0.43)
    static let ink3 = Color(white: 0.64)
    static let surface = Color(white: 0.965)
    static let fill = Color(white: 0.93)
    static let hairline = Color.black.opacity(0.08)

    /// The page behind the cards: a cool off-white the frosted cards sit on.
    static let paper = Color(red: 0.951, green: 0.955, blue: 0.972)

    static let page: CGFloat = 20
    /// Between two cards in a list.
    static let gap: CGFloat = 12
    /// Between one section of a page and the next.
    static let section: CGFloat = 24
    static let cardRadius: CGFloat = 28
    /// The large frosted cards on Home.
    static let heroRadius: CGFloat = 38
}

// MARK: - Materials

/// What a raised surface is made of.
enum Lit {
    /// White: buttons, chips and keys on the page.
    case paper
    /// Black: the thing to do, and whatever is picked.
    case ink
    /// A colour, on the pages that have one.
    case tint(Color)
}

/// A surface that stands off the page, lit from above. Its face is a touch
/// brighter at the top, its rim catches the light along the upper edge and
/// falls into shade along the lower one, and its shadow comes in two parts:
/// a tight one where it meets the page and a wide soft one further out.
struct LitSurface<S: InsettableShape>: View {
    var kind: Lit = .paper
    var shape: S
    /// How far off the page it stands. 1 is a button; less for small chips.
    var lift: CGFloat = 1

    var body: some View {
        shape
            .fill(face)
            .overlay(shape.fill(sheen))
            .overlay(shape.strokeBorder(rim, lineWidth: 1))
            .shadow(color: cast, radius: 11 * lift, y: 6 * lift)
            .shadow(color: .black.opacity(contact), radius: 1.2, y: 1)
    }

    private var face: Color {
        switch kind {
        case .paper: .white
        case .ink: Color(white: 0.085)
        case .tint(let colour): colour
        }
    }

    /// Light falling across the face from above.
    private var sheen: LinearGradient {
        let stops: [Gradient.Stop] = switch kind {
        case .paper: [.init(color: .clear, location: 0.35), .init(color: .black.opacity(0.045), location: 1)]
        case .ink: [.init(color: .white.opacity(0.17), location: 0), .init(color: .clear, location: 0.62)]
        case .tint: [.init(color: .white.opacity(0.26), location: 0), .init(color: .clear, location: 0.6),
                     .init(color: .black.opacity(0.06), location: 1)]
        }
        return LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom)
    }

    private var rim: LinearGradient {
        let colours: [Color] = switch kind {
        case .paper: [.white, .black.opacity(0.10)]
        case .ink: [.white.opacity(0.38), .white.opacity(0.07)]
        case .tint: [.white.opacity(0.6), .black.opacity(0.16)]
        }
        return LinearGradient(colors: colours, startPoint: .top, endPoint: .bottom)
    }

    private var cast: Color {
        switch kind {
        case .paper: .black.opacity(0.10)
        case .ink: .black.opacity(0.24)
        case .tint(let colour): colour.opacity(0.36)
        }
    }

    private var contact: Double {
        switch kind {
        case .paper: 0.07
        case .ink: 0.26
        case .tint: 0.14
        }
    }
}

/// A surface pressed into the page: a track, a quiet chip, a field. Shade
/// gathers under its upper lip and light catches the lower one.
struct WellSurface<S: InsettableShape>: View {
    var shape: S
    var tone: Color = LM.fill

    var body: some View {
        shape
            .fill(tone)
            .overlay(shape.fill(LinearGradient(stops: [.init(color: .black.opacity(0.05), location: 0),
                                                       .init(color: .clear, location: 0.45)],
                                               startPoint: .top, endPoint: .bottom)))
            .overlay(shape.strokeBorder(LinearGradient(colors: [.black.opacity(0.10), .white.opacity(0.95)],
                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1))
    }
}

/// One choice in a row of them: a black key when it is picked. When it is not,
/// a white key, a well, or nothing at all (inside a track that is the well).
struct PickSurface: View {
    enum Off { case paper, well, none }

    var on: Bool
    var off: Off = .paper

    var body: some View {
        if on {
            LitSurface(kind: .ink, shape: Capsule(), lift: 0.5)
        } else {
            switch off {
            case .paper: LitSurface(shape: Capsule(), lift: 0.5)
            case .well: WellSurface(shape: Capsule())
            case .none: Color.clear
            }
        }
    }
}

extension View {
    /// Sits this on a raised surface.
    func lit(_ kind: Lit = .paper, in shape: some InsettableShape = Capsule(), lift: CGFloat = 1) -> some View {
        background(LitSurface(kind: kind, shape: shape, lift: lift))
    }

    /// Sits this in a surface pressed into the page.
    func well(in shape: some InsettableShape = Capsule(), tone: Color = LM.fill) -> some View {
        background(WellSurface(shape: shape, tone: tone))
    }

    /// A picture finished like a tile: a fine dark edge to hold it against
    /// white, light along its upper edge, and a small shadow under it.
    func tile(radius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return clipShape(shape)
            .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.55), .black.opacity(0.10)],
                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1))
            .shadow(color: .black.opacity(0.12), radius: 5, y: 3)
            .shadow(color: .black.opacity(0.06), radius: 1, y: 1)
    }
}

// MARK: - Soft surfaces

/// The raised, pillowy pill from the references: white, lit from above.
struct SoftPillStyle: ButtonStyle {
    var height: CGFloat = 40
    var padding: CGFloat = 18

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.lm(.subheadline, .medium))
            .foregroundStyle(LM.ink)
            .lineLimit(1)
            .padding(.horizontal, padding)
            .frame(height: height)
            .lit(lift: configuration.isPressed ? 0.35 : 0.9)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(BrinkMotion.pop, value: configuration.isPressed)
    }
}

/// The one black pill on a card: tall, full width, the thing to do.
struct InkPillStyle: ButtonStyle {
    var height: CGFloat = 56
    var wide = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.lm(.callout, .medium))
            .foregroundStyle(.white)
            .lineLimit(1)
            .padding(.horizontal, wide ? 0 : 20)
            .frame(maxWidth: wide ? .infinity : nil)
            .frame(height: height)
            .lit(.ink, lift: configuration.isPressed ? 0.3 : 0.8)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(BrinkMotion.pop, value: configuration.isPressed)
    }
}

extension View {
    /// A soft white card that floats a little off the page.
    func softCard(radius: CGFloat = 30) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background(
            shape
                .fill(.white)
                // The card's edge: light along the top, a hair of shade along the bottom.
                .overlay(shape.strokeBorder(LinearGradient(colors: [.white, .black.opacity(0.055)],
                                                           startPoint: .top, endPoint: .bottom), lineWidth: 1))
                .shadow(color: .black.opacity(0.07), radius: 22, y: 10)
                .shadow(color: .black.opacity(0.045), radius: 1.5, y: 1)
        )
    }

    /// A light sweep across placeholder content while something loads.
    func shimmer(_ active: Bool = true) -> some View { modifier(Shimmer(active: active)) }
}

private struct Shimmer: ViewModifier {
    var active: Bool
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay {
                if active {
                    GeometryReader { g in
                        LinearGradient(colors: [.clear, .white.opacity(0.75), .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: g.size.width * 0.6)
                            .offset(x: phase * g.size.width * 1.3)
                    }
                    .blendMode(.plusLighter)
                    .allowsHitTesting(false)
                }
            }
            .mask(content)
            .onAppear {
                withAnimation(.linear(duration: 1.3).repeatForever(autoreverses: false)) { phase = 1 }
            }
    }
}

// MARK: - Illustration

/// Full-bleed Figma scene used edge to edge on cards and detail heroes.
struct SceneImage: View {
    let illo: Illo
    /// "scene" is the 3:2 landscape set; "card" is the square set composed
    /// with the subject in the upper half, clear of the inbox card's panel.
    var set: String = "scene"
    var anchor: Alignment = .center
    var body: some View {
        Color(white: 0.94)
            .overlay(alignment: anchor) {
                Image("\(set)-\(illo.rawValue)")
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

// MARK: - Buttons

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.lm(.subheadline, .semibold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .lit(.ink, lift: configuration.isPressed ? 0.3 : 0.7)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(BrinkMotion.pop, value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.lm(.subheadline, .semibold))
            .foregroundStyle(LM.ink)
            .lineLimit(1)
            .padding(.horizontal, 18)
            .frame(height: 46)
            .well()
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(BrinkMotion.pop, value: configuration.isPressed)
    }
}

// MARK: - Avatars

struct Avatar: View {
    let person: Person
    var size: CGFloat = 28
    var body: some View {
        Group {
            if person.hasFace {
                Image(person.photo)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
            } else {
                // No face drawn yet: their initial, the way your own circle is.
                Text(String(person.initials.prefix(1)))
                    .font(.custom(Geist.family, size: size * 0.42).weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(LM.ink)
            }
        }
            .frame(width: size, height: size)
            .background(LM.fill)
            .clipShape(Circle())
            // A fine edge holds the face against white, then the ring, then a small shadow.
            .overlay(Circle().strokeBorder(.black.opacity(0.07), lineWidth: 0.5))
            .overlay(Circle().stroke(.white, lineWidth: size > 32 ? 0 : 1.5))
            .shadow(color: .black.opacity(0.13), radius: size > 32 ? 5 : 2.5, y: size > 32 ? 3 : 1.5)
            .accessibilityLabel(person.name)
    }
}

struct AvatarStack: View {
    let people: [Person]
    var size: CGFloat = 24
    /// The most faces to show. Past it, the rest become a count.
    var limit: Int? = nil

    private var shown: [Person] { limit.map { Array(people.prefix($0)) } ?? people }
    private var more: Int { people.count - shown.count }

    var body: some View {
        HStack(spacing: -size * 0.22) {
            ForEach(shown) { Avatar(person: $0, size: size) }
            if more > 0 {
                Text("+\(more)")
                    .font(.lm(.caption2, .semibold))
                    .foregroundStyle(LM.ink2)
                    .frame(width: size, height: size)
                    .background(LM.fill, in: Circle())
                    .overlay(Circle().stroke(.white, lineWidth: 1.5))
                    .accessibilityLabel("and \(more) more")
            }
        }
    }
}

/// Small animated level bars used while LiveMind is listening.
struct LevelBars: View {
    var active: Bool
    var bars: Int = 4
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: !active)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            HStack(spacing: 2) {
                ForEach(0..<bars, id: \.self) { i in
                    Capsule()
                        .frame(width: 3)
                        .frame(maxHeight: .infinity)
                        .scaleEffect(y: active ? 0.35 + 0.65 * abs(sin(t * 4.2 + Double(i) * 1.1)) : 0.3)
                }
            }
        }
    }
}

// MARK: - Type

/// The app's typeface, bundled so it works fully offline. Google Sans is used
/// when its file is in the bundle; Geist (SIL OFL) otherwise.
enum Geist {
    static var family = "Geist"

    static func register() {
        for (file, name) in [("Geist", "Geist"), ("GoogleSansFlex", "Google Sans Flex")] {
            guard let url = Bundle.main.url(forResource: file, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            family = name
        }

        // Large navigation titles are UIKit; give them the same face.
        let ink = UIColor(white: 0.07, alpha: 1)
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: ui(28, .semibold), .kern: -0.5, .foregroundColor: ink]
        UINavigationBar.appearance().titleTextAttributes = [.font: ui(17, .semibold), .foregroundColor: ink]
    }

    static func ui(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
        let d = UIFontDescriptor(fontAttributes: [
            .family: family,
            .traits: [UIFontDescriptor.TraitKey.weight: weight]
        ])
        return UIFont(descriptor: d, size: size)
    }
}

extension Font {
    /// Geist at the Dynamic Type size of `style`. Headline defaults to semibold,
    /// like the system style it replaces.
    static func lm(_ style: Font.TextStyle, _ weight: Font.Weight? = nil) -> Font {
        let (size, base): (CGFloat, Font.Weight) = switch style {
        case .largeTitle: (28, .bold)
        case .title: (24, .bold)
        case .title2: (20, .semibold)
        case .title3: (18, .semibold)
        case .headline: (17, .semibold)
        case .callout: (16, .regular)
        case .subheadline: (15, .regular)
        case .footnote: (13, .regular)
        case .caption: (12, .regular)
        case .caption2: (11, .regular)
        default: (17, .regular)
        }
        return .custom(Geist.family, size: size, relativeTo: style).weight(weight ?? base)
    }

    /// Display type at a fixed size: the big, tight headings.
    static func display(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        .custom(Geist.family, size: size, relativeTo: .largeTitle).weight(weight)
    }
}

/// Figures that tick. Each sits in a cell as wide as a nought, so the line
/// keeps its width while the numbers change. The letters stay the app's own:
/// asking the font itself for fixed-width figures sets a whole line looser.
struct Ticker: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { _, ch in
                if ch.isNumber {
                    ZStack {
                        Text("0").hidden()
                        Text(String(ch))
                    }
                } else {
                    Text(String(ch))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}
