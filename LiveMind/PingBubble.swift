import SwiftUI

struct PingBubble: Shape {
    func path(in rect: CGRect) -> Path {
        let x = rect.midX
        let y = rect.minY + 14
        let box = CGRect(x: rect.minX, y: y, width: rect.width, height: rect.height - 14)
        let body = RoundedRectangle(cornerRadius: 26, style: .continuous).path(in: box)
        var tail = Path()
        tail.move(to: CGPoint(x: x - 20, y: y))
        tail.addCurve(to: CGPoint(x: x - 3, y: y - 12),
                      control1: CGPoint(x: x - 10, y: y), control2: CGPoint(x: x - 7, y: y - 7))
        tail.addQuadCurve(to: CGPoint(x: x + 3, y: y - 12), control: CGPoint(x: x, y: y - 16))
        tail.addCurve(to: CGPoint(x: x + 20, y: y),
                      control1: CGPoint(x: x + 7, y: y - 7), control2: CGPoint(x: x + 10, y: y))
        tail.addLine(to: CGPoint(x: x, y: y + 6))
        tail.closeSubpath()
        return body.union(tail)
    }
}

private nonisolated struct PingWord: TextAttribute {
    let index: Int
}

private nonisolated struct PingReveal: TextRenderer {
    var progress: Double
    let count: Int

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for line in layout {
            for run in line {
                let index = run[PingWord.self]?.index ?? count - 1
                let delay = 0.65 * Double(index) / Double(max(1, count - 1))
                let t = min(1, max(0, (progress - delay) / 0.35))
                guard t > 0 else { continue }
                var layer = context
                let remaining = pow(1 - t, 3)
                layer.opacity *= 1 - remaining
                layer.translateBy(x: 0, y: remaining * 5)
                layer.draw(run)
            }
        }
    }
}

struct PingMessage: View {
    let message: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress = 0.0
    @State private var sweep: CGFloat = -1

    var body: some View {
        let words = message.split(separator: " ")
        let sentence = words.enumerated().reduce(Text("")) { result, pair in
            let word = Text(verbatim: (pair.offset == 0 ? "" : " ") + String(pair.element))
                .customAttribute(PingWord(index: pair.offset))
            return Text("\(result)\(word)")
        }
        let chevron = Text(Image(systemName: "chevron.right"))
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(LM.ink2)
            .baselineOffset(2)
        Text("\(sentence)\u{00A0}\(chevron)")
            .font(.display(19, .medium))
            .tracking(-0.4)
            .foregroundStyle(LM.ink)
            .lineSpacing(2)
            .textRenderer(PingReveal(progress: reduceMotion ? 1 : progress, count: words.count))
            .fixedSize(horizontal: false, vertical: true)
            .overlay {
                if !reduceMotion {
                    GeometryReader { geometry in
                        LinearGradient(colors: [.clear, .indigo, .blue, .purple, .pink, .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .offset(x: sweep * geometry.size.width)
                    }
                    .mask {
                        Text("\(sentence)\u{00A0}\(chevron)")
                            .font(.display(19, .medium))
                            .tracking(-0.4)
                            .lineSpacing(2)
                            .textRenderer(PingReveal(progress: progress, count: words.count))
                    }
                    .allowsHitTesting(false)
                }
            }
            .accessibilityLabel(Text(message))
            .accessibilityAddTraits(.isHeader)
            .onAppear {
                withAnimation(reduceMotion ? nil : .linear(duration: 0.85)) { progress = 1 }
                if !reduceMotion {
                    withAnimation(.linear(duration: 1.45).delay(0.45)) { sweep = 1 }
                }
            }
    }
}
