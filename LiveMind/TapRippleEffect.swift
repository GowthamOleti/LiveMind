import SwiftUI
import UIKit

// Brink's tap ripple (TapRippleEffect.swift and the `Ripple` shader there), with the
// same wave: amplitude 10, frequency 18, decay 3.5, speed 900.
//
// Brink applies the shader straight to the view that was tapped. A page here is a
// scroll view inside a navigation stack, and iOS will not run a layer shader over
// those. So the page is photographed at the moment of the tap, and the ripple runs
// through that picture, laid exactly over the page, for as long as the wave lasts.

/// One ripple: the picture of the page, where it sits, and where the wave starts.
struct RippleShot: Identifiable {
    let id = UUID()
    let image: UIImage
    /// Where the page is, in the window.
    let frame: CGRect
    /// Where the wave starts, in the picture's own space.
    let origin: CGPoint
    let start = Date()
    /// Brink runs 0.65s, enough for a tap in the middle of a screen. From the
    /// bottom edge the wave needs longer to cross and settle.
    var duration: Double = 1.4

    /// Photographs the page on screen. `from` is the point in the window the
    /// ripple leaves from. Nil if there is no page to photograph.
    static func take(from point: CGPoint) -> RippleShot? {
        guard let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) else { return nil }

        // Each page is a navigation stack. The one showing is the one to photograph;
        // the capture strip and the bar at the bottom are not part of it.
        var pages: [UIView] = []
        func walk(_ view: UIView) {
            if view.next is UINavigationController { pages.append(view); return }
            view.subviews.forEach(walk)
        }
        walk(window)
        guard let page = pages.first(where: showing), page.bounds.width > 0 else { return nil }

        // On the page's own paper, so the picture hides the page while it ripples
        // and nothing shows twice.
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = true
        let image = UIGraphicsImageRenderer(bounds: page.bounds, format: format).image { context in
            UIColor(LM.paper).setFill()
            context.fill(page.bounds)
            page.drawHierarchy(in: page.bounds, afterScreenUpdates: false)
        }
        let frame = page.convert(page.bounds, to: nil)
        return RippleShot(image: image, frame: frame,
                          origin: CGPoint(x: point.x - frame.minX, y: point.y - frame.minY))
    }

    private static func showing(_ view: UIView) -> Bool {
        var alpha: CGFloat = 1
        var current: UIView? = view
        while let v = current {
            if v.isHidden { return false }
            alpha *= v.alpha
            current = v.superview
        }
        return alpha > 0.5
    }
}

/// The photographed page with the ripple running through it. Put it in an overlay
/// of the page's container; it places itself over the page.
struct RippleLayer: View {
    let shot: RippleShot
    /// Where this layer sat in the window when the ripple began. Read once: the
    /// page tilts and shrinks as Ask lifts off, and the picture has to go with it.
    @State private var home: CGPoint?

    var body: some View {
        GeometryReader { geo in
            let here = home ?? geo.frame(in: .global).origin
            TimelineView(.animation) { timeline in
                let time = timeline.date.timeIntervalSince(shot.start)
                Image(uiImage: shot.image)
                    .resizable()
                    .frame(width: shot.frame.width, height: shot.frame.height)
                    .layerEffect(
                        ShaderLibrary.Ripple(
                            .float2(Float(shot.origin.x), Float(shot.origin.y)),
                            .float(Float(time)),
                            .float(10.0),
                            .float(18.0),
                            .float(3.5),
                            .float(900.0)
                        ),
                        maxSampleOffset: CGSize(width: 28, height: 28),
                        isEnabled: time > 0 && time < shot.duration
                    )
            }
            .offset(x: shot.frame.minX - here.x, y: shot.frame.minY - here.y)
            .onAppear { if home == nil { home = geo.frame(in: .global).origin } }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
