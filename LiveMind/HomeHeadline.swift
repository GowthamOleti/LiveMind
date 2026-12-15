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

extension HomeHeadline {
    /// Nothing has been captured yet.
    static let firstOpen = HomeHeadline(parts: [
        .quiet("Hey Gowtham, nothing here yet. "), .ink("Start a capture"), .quiet(" & what needs you lands here.")
    ])

    /// A first capture is running.
    static let listening = HomeHeadline(parts: [
        .quiet("Hey Gowtham, LiveMind is listening. "), .ink("What it finds"), .quiet(" lands here as you talk.")
    ])

    /// The moment, said in a sentence. Friday is made from what is in
    /// Important; the weekend's moments have their own words.
    init(moment: Moment, inbox: [Actionable]) {
        switch moment.id {
        case "fri-pm":
            self.init(parts: [.quiet("Hey Gowtham, work's done. "), .face(People.meera), .quiet(" Meera has you "),
                              .ink("tomorrow at 8"), .quiet(" & "), .ink("Kochi is Sunday.")])
        case "sat-pm":
            self.init(parts: [.quiet("Hey Gowtham, tonight is "), .face(People.meera), .quiet(" Meera at "),
                              .ink("Toit, 8 PM"), .quiet(" & you "), .ink("fly to Kochi tomorrow.")])
        case "sun-am":
            self.init(parts: [.quiet("Morning Gowtham, nothing needs you until "), .ink("11:45"), .quiet(". "),
                              .face(People.rahul), .quiet(" Rahul meets you "), .ink("in Kochi.")])
        case "sun-noon":
            self.init(parts: [.quiet("Time to go, Gowtham. "), .ink("Cab at 11:45"), .quiet(", checked in & "),
                              .face(People.rahul), .quiet(" Rahul is "), .ink("at arrivals.")])
        default:
            self.init(inbox: inbox)
        }
    }

    /// The two things that matter most, each with its picture, then how many
    /// more there are behind a stack of theirs:
    /// "you fly Sunday to Kochi, Daniel wants the PRD & 3 more tasks."
    init(inbox: [Actionable]) {
        let named = Self.clauses.filter { clause in inbox.contains { $0.title.hasPrefix(clause.key) } }.prefix(2)
        let rest = inbox.filter { item in !named.contains { item.title.hasPrefix($0.key) } }
        let more: [Part] = [.stack(rest.prefix(3).map(Self.mark)),
                            .ink(" \(rest.count) more task\(rest.count == 1 ? "" : "s")")]

        var parts: [Part] = [.quiet("Hey Gowtham, ")]
        switch (named.count, rest.isEmpty) {
        case (0, true):
            parts += [.ink("nothing needs you"), .quiet(" right now. Enjoy the quiet")]
        case (0, false):
            parts += [.stack(rest.prefix(3).map(Self.mark)),
                      .ink(" \(rest.count) task\(rest.count == 1 ? "" : "s")"),
                      .quiet(rest.count == 1 ? " needs you" : " need you")]
        case (1, true):
            parts += named[0].parts
        case (1, false):
            parts += named[0].parts + [.quiet(" & ")] + more
        case (_, true):
            parts += named[0].parts + [.quiet(" & ")] + named[1].parts
        default:
            parts += named[0].parts + [.quiet(", ")] + named[1].parts + [.quiet(" & ")] + more
        }
        self.init(parts: parts + [.ink(".")])
    }

    /// What the headline says about one thing in Important.
    private struct Clause {
        /// How the thing's title starts.
        let key: String
        let mark: InlineFace.Mark
        let parts: [Part]
    }

    /// In the order the headline reaches for them.
    private static let clauses: [Clause] = [
        Clause(key: "Flight to Kochi", mark: .symbol("airplane"),
               parts: [.quiet("you "), .ink("fly Sunday to\u{00A0}"), .symbol("airplane"), .ink(" Kochi")]),
        Clause(key: "Write the home PRD", mark: .person(People.daniel),
               parts: [.face(People.daniel), .quiet(" Daniel wants "), .ink("the\u{00A0}PRD")]),
        Clause(key: LiveLog.actionTitle, mark: .person(People.aradhana),
               parts: [.face(People.aradhana), .quiet(" Aradhana needs "), .ink("a heads-up")]),
        Clause(key: "Send Kunal", mark: .person(People.kunal),
               parts: [.face(People.kunal), .quiet(" Kunal needs "), .ink("your notes")]),
        Clause(key: Mock.boardTitle, mark: .person(People.anmol),
               parts: [.quiet("the "), .ink("board review"), .quiet(" left "), .ink("5 follow-ups")]),
        Clause(key: "Take Meera", mark: .person(People.meera),
               parts: [.face(People.meera), .quiet(" Meera wants "), .ink("date night")]),
        Clause(key: "Book a stay", mark: .person(People.rahul),
               parts: [.quiet("you need "), .ink("a stay in Kochi")])
    ]

    /// The circle that stands for a thing: who it is with, or what it is.
    private static func mark(_ item: Actionable) -> InlineFace.Mark {
        if let clause = clauses.first(where: { item.title.hasPrefix($0.key) }) { return clause.mark }
        if let person = item.people.first { return .person(person) }
        return .symbol(item.route != nil ? "airplane" : item.source.symbol)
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
