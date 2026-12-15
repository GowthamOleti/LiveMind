import SwiftUI

private struct ThoughtCloud: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 12, y: 33))
        p.addCurve(to: CGPoint(x: 9, y: 10), control1: CGPoint(x: -3, y: 33), control2: CGPoint(x: -4, y: 13))
        p.addCurve(to: CGPoint(x: 29, y: 4), control1: CGPoint(x: 11, y: 1), control2: CGPoint(x: 21, y: -3))
        p.addCurve(to: CGPoint(x: 48, y: 11), control1: CGPoint(x: 36, y: 0), control2: CGPoint(x: 46, y: 2))
        p.addCurve(to: CGPoint(x: 45, y: 33), control1: CGPoint(x: 61, y: 13), control2: CGPoint(x: 60, y: 32))
        p.addCurve(to: CGPoint(x: 28, y: 35), control1: CGPoint(x: 41, y: 39), control2: CGPoint(x: 33, y: 39))
        p.addCurve(to: CGPoint(x: 12, y: 33), control1: CGPoint(x: 22, y: 40), control2: CGPoint(x: 15, y: 38))
        p.closeSubpath()
        return p.applying(CGAffineTransform(scaleX: rect.width / 57, y: rect.height / 39))
    }
}

struct KleeThought: View {
    let count: Int
    let open: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: open) {
            GlassEffectContainer(spacing: 0) {
                ZStack {
                    Circle().frame(width: 10, height: 10)
                        .foregroundStyle(.clear).glassEffect(.regular, in: Circle())
                        .offset(x: 23, y: 24)
                    Circle().frame(width: 6, height: 6)
                        .foregroundStyle(.clear).glassEffect(.regular, in: Circle())
                        .offset(x: 34, y: 30)
                    HStack(spacing: 4) {
                        ForEach(0..<3) { index in
                            Circle().fill(LM.ink.opacity(0.78)).frame(width: 5, height: 5)
                                .keyframeAnimator(initialValue: 0.0, repeating: !reduceMotion) { dot, lift in
                                    dot.offset(y: -lift * 3).opacity(0.55 + lift * 0.45)
                                } keyframes: { _ in
                                    LinearKeyframe(0, duration: 0.15 + Double(index) * 0.14)
                                    CubicKeyframe(1, duration: 0.23)
                                    CubicKeyframe(0, duration: 0.23)
                                    LinearKeyframe(0, duration: 0.99 - Double(index) * 0.14)
                                }
                        }
                    }
                    .frame(width: 57, height: 39)
                    .glassEffect(.regular.interactive(), in: ThoughtCloud())
                }
            }
            .overlay(alignment: .topTrailing) {
                if count > 0 {
                    Text(count > 99 ? "99+" : String(count))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .frame(minWidth: 21, minHeight: 21)
                        .background(Color(red: 0.23, green: 0.42, blue: 0.85), in: Capsule())
                        .overlay(Capsule().stroke(.white, lineWidth: 1.5))
                        .contentTransition(.numericText())
                        .offset(x: 4, y: -5)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? nil : .snappy, value: count)
            .scaleEffect(0.8)
            .frame(width: 48, height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Smart cues")
        .accessibilityValue(Text("\(count) pending"))
    }
}
