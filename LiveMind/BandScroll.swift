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
    /// The page's edge sits this far above where Home's content starts. The
    /// dissolve reaches up to it, so nothing shows in between.
    var above: CGFloat = 6
    /// Kept solid below that too: the gap above something that floats there,
    /// so nothing shows through it.
    var hold: CGFloat = 0

    var body: some View {
        let on = scroll.under >= 150
        let fade: CGFloat = 64
        let solid = above + hold
        let height = fade + solid
        LinearGradient(stops: [.init(color: LM.paper, location: 0),
                               .init(color: LM.paper, location: solid / height),
                               .init(color: LM.paper.opacity(0.92), location: (solid + fade * 0.42) / height),
                               .init(color: LM.paper.opacity(0), location: 1)],
                       startPoint: .top, endPoint: .bottom)
            .frame(height: height)
            .offset(y: -above)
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
