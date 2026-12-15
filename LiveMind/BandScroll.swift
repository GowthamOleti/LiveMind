import SwiftUI

@Observable final class BandScroll {
    @ObservationIgnored private(set) var y: CGFloat = 0
    private(set) var under: CGFloat = 0

    func update(_ offset: CGFloat) {
        y = offset
        under = min(max(0, offset), 160)
    }
}

/// Home's greeting fades out before it slides under the page's top edge.
struct FadesUnderEdge: ViewModifier {
    var scroll: BandScroll

    func body(content: Content) -> some View {
        content.opacity(Double(max(0, min(1, 1 + (42 - scroll.under) / 70))))
    }
}

/// Once the greeting has gone, content dissolves as it nears the page's top edge.
struct EdgeDissolve: View {
    var scroll: BandScroll

    var body: some View {
        let on = scroll.under >= 150
        LinearGradient(colors: [LM.paper, LM.paper.opacity(0)],
                       startPoint: .top, endPoint: .bottom)
            .frame(height: 28)
            .opacity(on ? 1 : 0)
            .animation(.easeInOut(duration: 0.2), value: on)
            .allowsHitTesting(false)
    }
}

/// The two corners the page leaves when it ends above the strip at the bottom:
/// a bar, less the page's round-cornered foot.
struct PageFoot: Shape {
    var radius: CGFloat

    func path(in rect: CGRect) -> Path {
        var p = Path(rect)
        p.addPath(UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius,
                                         style: .continuous).path(in: rect))
        return p
    }
}
