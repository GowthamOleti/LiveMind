import SwiftUI
import UIKit

/// The top of Home: the moment said in one sentence, three lines at most. The
/// words that matter are in ink, the rest is quiet, and the people in it show
/// their faces in the line.
struct HomeHeadline: View {
    enum Part {
        case quiet(String)
        case ink(String)
        case face(Person)
        /// A symbol in a circle, for a thing that has no face: a flight.
        case symbol(String)
        /// A few circles, overlapping: the things a count stands for.
        case stack([InlineFace.Mark])
    }

    let parts: [Part]
    var size: CGFloat = 22
    var lines = 3

    var body: some View {
        held.reduce(Text("")) { line, part in
            switch part {
            case .quiet(let s): Text("\(line)\(Text(s).foregroundStyle(LM.ink3))")
            case .ink(let s): Text("\(line)\(Text(s).foregroundStyle(LM.ink))")
            case .face(let p): Text("\(line)\(Text(InlineFace.image(p, size: size)).baselineOffset(InlineFace.drop(size)))")
            case .symbol(let name): Text("\(line)\(Text(InlineFace.stack([.symbol(name)], size: size)).baselineOffset(InlineFace.drop(size)))")
            case .stack(let marks): Text("\(line)\(Text(InlineFace.stack(marks, size: size)).baselineOffset(InlineFace.drop(size)))")
            }
        }
        .font(.display(size))
        .tracking(-size * 0.027)
        // Every line the same height, whether or not it carries a picture: tall
        // enough for a circle with its ring and the shadow under it.
        .lineHeight(.exact(points: (size * 1.5).rounded()))
        .lineLimit(lines)
        .minimumScaleFactor(0.86)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .contentTransition(.opacity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(.isHeader)
    }

    /// The parts, with each picture held to the word after it, so a line never
    /// ends on a face with its name on the next.
    private var held: [Part] {
        parts.indices.map { i in
            guard i > 0 else { return parts[i] }
            switch parts[i - 1] {
            case .face, .symbol, .stack: break
            case .quiet, .ink: return parts[i]
            }
            switch parts[i] {
            case .quiet(let s) where s.hasPrefix(" "): return .quiet("\u{00A0}" + s.dropFirst())
            case .ink(let s) where s.hasPrefix(" "): return .ink("\u{00A0}" + s.dropFirst())
            default: return parts[i]
            }
        }
    }

    private var spoken: String {
        parts.map { part in
            switch part {
            case .quiet(let s), .ink(let s): s
            case .face, .symbol, .stack: ""
            }
        }.joined()
    }
}

/// The day stays in view even when a new capture starts.
struct PingDetail: Identifiable {
    let id = UUID()
    let kind: String
    let headline: String
    let session: String
    let quote: String
    let source: String
    let url: URL?
}

struct ContextHeadline: View {
    let log: LiveLog
    let moment: Moment
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var ping: PingDetail {
        let session = log.session?.title ?? "Conversation"
        let quote = log.active ? log.heard : ""
        if quote.localizedCaseInsensitiveContains("Granola") {
            return PingDetail(kind: "Competitor insight",
                              headline: "Granola lets teams tailor meeting notes with custom templates.",
                              session: session, quote: quote, source: "Granola · Getting started",
                              url: URL(string: "https://docs.granola.ai/help-center/getting-started/granola-101"))
        }
        if quote.localizedCaseInsensitiveContains("Otter only sends a transcript") {
            return PingDetail(kind: "Fact check",
                              headline: "Otter can also email meeting summaries with action items.",
                              session: session, quote: quote, source: "Otter · Meeting summaries",
                              url: URL(string: "https://help.otter.ai/hc/en-us/articles/9156381229079-Meeting-Summary-Overview"))
        }
        return PingDetail(kind: "Live ping", headline: briefing, session: session,
                          quote: quote, source: "", url: nil)
    }

    private var briefing: String {
        if log.fresh { return "Capture your next meeting to track decisions and follow-ups." }
        switch moment {
        case Moments.workday:
            return "Standup at 9. The Home redesign is on the agenda for your 11 AM design sync."
        case Moments.meeting where log.phase == .during:
            let topic = log.discussion?.topic.lowercased() ?? ""
            if topic.contains("onboarding") {
                return "Your notes suggest leading with the benefit on screen two."
            }
            if topic.contains("review") {
                return "Monday’s review starts at 10. You’ll be in Kochi."
            }
            if topic.contains("home") {
                return "The design sync paired Smart Stack and Memory Lane for January."
            }
            if log.current.contains(where: { $0.newVoice != nil }) {
                return "Sana from research joined the roadmap sync."
            }
            return "Roadmap sync ends at 3:45. The Home PRD is due Monday."
        case Moments.meeting, Moments.gym:
            if log.stage == .handled {
                return "Aradhana is in the loop for Monday’s Home review."
            }
            return "Daniel needs a one-page brief on the Home redesign for Monday’s review."
        case Moments.date:
            return "Monday’s review covers Smart Stack and Memory Lane, the two parts of the Home redesign."
        case Moments.sunday, Moments.flight:
            return "Leadership reviews the Home PRD tomorrow at 10 AM. You can join remotely."
        default:
            return "What’s the focus for your next meeting?"
        }
    }

    var body: some View {
        let briefing = ping.headline
        VStack(alignment: .leading, spacing: 7) {
            Text(moment == Moments.flight ? "Good morning, Gowtham" : moment.greeting)
                .font(.lm(.subheadline, .medium))
                .foregroundStyle(LM.ink2)
            let chevron = Text(Image(systemName: "chevron.right"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(LM.ink2)
                .baselineOffset(2)
            Text("\(briefing)\u{00A0}\(chevron)")
                .accessibilityLabel(Text(briefing))
                .font(.display(23, .medium))
                .tracking(-0.5)
                .foregroundStyle(LM.ink)
                .lineSpacing(2)
                .accessibilityAddTraits(.isHeader)
                .fixedSize(horizontal: false, vertical: true)
                .keyframeAnimator(initialValue: CGFloat(-1), trigger: briefing) { content, x in
                    content.overlay {
                        if !reduceMotion {
                            GeometryReader { g in
                                LinearGradient(colors: [.clear, .indigo, .purple, .blue, .clear],
                                               startPoint: .leading, endPoint: .trailing)
                                    .offset(x: x * g.size.width)
                            }.mask(content)
                        }
                    }
                } keyframes: { _ in
                    MoveKeyframe(CGFloat(-1))
                    LinearKeyframe(CGFloat(1), duration: 1.25)
                }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .multilineTextAlignment(.leading)
        .contentTransition(.opacity)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: briefing)
        .accessibilityElement(children: .combine)
    }
}

/// A person's face as a round picture that can sit in a line of text.
enum InlineFace {
    /// What a circle shows: someone's face, or a symbol on ink.
    enum Mark {
        case person(Person)
        case symbol(String)

        fileprivate var key: String {
            switch self {
            case .person(let p): p.photo
            case .symbol(let name): "sf." + name
            }
        }
    }

    private static var made: [String: UIImage] = [:]

    /// The white ring each circle wears.
    private static let ring: CGFloat = 1.5
    /// Room round the picture for the shadow under each circle.
    private static let pad: CGFloat = 2

    /// How far a picture drops to sit on its line of text.
    static func drop(_ size: CGFloat) -> CGFloat { -(size * 0.18) - pad }

    static func image(_ person: Person, size: CGFloat) -> Image {
        stack([.person(person)], size: size)
    }

    /// One circle, or a few overlapping. Each is a small chip of its own: a
    /// white ring, a fine edge inside it, and a shadow that lifts it off the
    /// page and off the circle before it.
    static func stack(_ marks: [Mark], size: CGFloat) -> Image {
        let key = marks.map(\.key).joined(separator: "+") + "-\(size)"
        if let picture = made[key] { return Image(uiImage: picture) }
        let step = (size * 0.64).rounded()
        let width = size + step * CGFloat(max(marks.count - 1, 0)) + pad * 2
        let picture = UIGraphicsImageRenderer(size: CGSize(width: max(width, 1), height: size + pad * 2)).image { _ in
            for (i, mark) in marks.enumerated() {
                draw(mark, in: CGRect(x: pad + step * CGFloat(i), y: pad, width: size, height: size))
            }
        }.withRenderingMode(.alwaysOriginal)
        made[key] = picture
        return Image(uiImage: picture)
    }

    private static func draw(_ mark: Mark, in box: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }

        // The ring, and the shadow under it.
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: 1), blur: 2,
                          color: UIColor.black.withAlphaComponent(0.24).cgColor)
        UIColor.white.setFill()
        UIBezierPath(ovalIn: box).fill()
        context.restoreGState()

        let inner = box.insetBy(dx: ring, dy: ring)
        context.saveGState()
        UIBezierPath(ovalIn: inner).addClip()
        switch mark {
        case .person(let person):
            UIColor(white: 0.93, alpha: 1).setFill()
            UIRectFill(inner)
            if let face = UIImage(named: person.photo) {
                let scale = max(inner.width / face.size.width, inner.height / face.size.height)
                let w = face.size.width * scale, h = face.size.height * scale
                face.draw(in: CGRect(x: inner.midX - w / 2, y: inner.midY - h / 2, width: w, height: h))
            }
        case .symbol(let name):
            UIColor(white: 0.085, alpha: 1).setFill()
            UIRectFill(inner)
            // Lit from above, like every other ink key.
            let sheen = [UIColor.white.withAlphaComponent(0.20).cgColor, UIColor.white.withAlphaComponent(0).cgColor]
            if let light = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: sheen as CFArray, locations: [0, 1]) {
                context.drawLinearGradient(light, start: CGPoint(x: inner.midX, y: inner.minY),
                                           end: CGPoint(x: inner.midX, y: inner.minY + inner.height * 0.62), options: [])
            }
            let weight = UIImage.SymbolConfiguration(pointSize: inner.width * 0.5, weight: .semibold)
            if let glyph = UIImage(systemName: name, withConfiguration: weight)?
                .withTintColor(.white, renderingMode: .alwaysOriginal) {
                glyph.draw(at: CGPoint(x: inner.midX - glyph.size.width / 2, y: inner.midY - glyph.size.height / 2))
            }
        }
        context.restoreGState()

        // A fine edge between the picture and its ring.
        UIColor.black.withAlphaComponent(0.10).setStroke()
        let edge = UIBezierPath(ovalIn: inner.insetBy(dx: 0.25, dy: 0.25))
        edge.lineWidth = 0.5
        edge.stroke()
    }
}
