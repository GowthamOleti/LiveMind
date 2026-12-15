import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Shared visual metrics for Brink's primary app surfaces.
/// Keep screen edges, gaps, and surface shapes on this small scale so new
/// features inherit the same rhythm instead of introducing one-off values.
///
/// Lives in `Shared/` rather than the iOS app because the Watch renders the same
/// design language at a smaller scale. Duplicating these numbers per platform is
/// how the two apps drift into looking like different products.
enum BrinkUI {
    enum Size {
        /// Apple's standard minimum comfortable touch target for primary controls.
        nonisolated static let control: CGFloat = 44
        nonisolated static let compactControl: CGFloat = 36
    }

    enum Spacing {
        nonisolated static let compact: CGFloat = 8
        nonisolated static let item: CGFloat = 12
        nonisolated static let section: CGFloat = 16
        /// Consistent breathing room between a section heading and its first item.
        nonisolated static let headingToContent: CGFloat = 16
        nonisolated static let page: CGFloat = 18
        nonisolated static let pageSlideGap: CGFloat = 12
        nonisolated static let spacious: CGFloat = 24
        /// Separation between peer, full-width sections in a scrolling page.
        nonisolated static let majorSection: CGFloat = 32
        /// Home's section rhythm. Its section stack runs at zero spacing and
        /// every section pads the gap above itself, because the calendar rails
        /// keep a zero-size observer mounted while they have nothing to show —
        /// stack spacing would reserve this gap for each silent rail.
        nonisolated static let homeSection: CGFloat = 48
    }

    enum Radius {
        nonisolated static let artwork: CGFloat = 10
        nonisolated static let control: CGFloat = 14
        nonisolated static let card: CGFloat = 20
        nonisolated static let feature: CGFloat = 24
    }

    enum Typography {
        nonisolated static var screenTitle: Font { .title2.weight(.bold) }
        nonisolated static var sectionTitle: Font { .title3.weight(.semibold) }
        nonisolated static var cardTitle: Font { .headline }
        nonisolated static var body: Font { .subheadline }
        nonisolated static var metadata: Font { .caption }
    }
}

/// Brink's named springs — one recognisable feel across every surface.
///
/// The app had grown ~40 ad-hoc spring curves scattered inline, so no two
/// surfaces moved alike and nothing read as intentional. These named springs
/// give Brink one recognisable feel: a confident, lightly-overshooting press
/// and a livelier reveal. Reach for these instead of inline `.spring(...)`.
enum BrinkMotion {
    /// Press / tap feedback — snappy with a restrained settle. Matches the
    /// tactile transport keys (`BrinkTactileButtonStyle`) so every pressable
    /// surface, raised cap or flat pill, depresses with the same Brink feel.
    static let pop = Animation.spring(response: 0.2, dampingFraction: 0.82)

    /// State reveals, expands, content swaps — the signature lively spring.
    static let bounce = Animation.spring(response: 0.42, dampingFraction: 0.68)

    /// Large surfaces, sheets, ambient shifts — smooth, minimal overshoot.
    static let gentle = Animation.spring(response: 0.5, dampingFraction: 0.86)

    /// The reverse shelf cascade — a little quicker than the fall while still
    /// letting each row visibly find its original ledge.
    static let shelfRestore = Animation.spring(duration: 0.50, bounce: 0.12)

    /// Utility transitions where character would just be noise.
    static let quick = Animation.spring(response: 0.22, dampingFraction: 0.92)

    /// Every change to Up Next's order, on every surface that draws it: the
    /// Up Next page, Home's carousel, the player's Up Next pane. Play Next,
    /// Play Later, Move to Top, Move to Bottom, a drag and a removal used to
    /// move differently — or not at all — depending on the surface, the
    /// direction and the queue's length (owner 2026-12-10: "it is confusing").
    static let queueChange = Animation.smooth(duration: 0.32)

    /// The horizontal episode-page slide. Button-driven slides start at rest.
    static func pageSlide(initialVelocity: Double = 0) -> Animation {
        .interpolatingSpring(duration: 0.34, bounce: 0, initialVelocity: initialVelocity)
    }

    /// Reduce Motion replacement — a quick, overshoot-free fade-equivalent.
    static let accessibleDuration: TimeInterval = 0.18
    static let accessible = Animation.easeOut(duration: accessibleDuration)

    /// Honours Reduce Motion: returns `accessible` when the user has it on,
    /// otherwise the requested `motion`.
    static func resolved(_ motion: Animation, reduceMotion: Bool) -> Animation {
        (reduceMotion || BrinkMotionPreference.isAppMotionDisabled) ? accessible : motion
    }

    /// The same as `resolved(_:reduceMotion:)`, reading the system Reduce Motion
    /// flag directly. Use it where the environment is out of reach (view models,
    /// `withAnimation` in helpers) or where adding an `@Environment` read would
    /// widen a large view's invalidation.
    @MainActor static func resolved(_ motion: Animation) -> Animation {
        #if os(iOS)
        resolved(motion, reduceMotion: UIAccessibility.isReduceMotionEnabled)
        #else
        resolved(motion, reduceMotion: false)
        #endif
    }
}

/// The in-app "Disable Brink Motion" switch, readable from `Shared/`.
///
/// This folder also builds into the widget and Mac targets, which do not have
/// `AppExperienceSettings`, so the key lives here and
/// `AppExperienceSettings.disableMotionKey` points at it. Outside the iPhone
/// app the key is never set and this reads `false`.
enum BrinkMotionPreference {
    nonisolated static let disableMotionKey = "brink.app.disableMotionEnabled"

    nonisolated static var isAppMotionDisabled: Bool {
        UserDefaults.standard.bool(forKey: disableMotionKey)
    }

    /// System "Prefer Cross-Fade Transitions" (Accessibility › Motion).
    /// UIKit declares the flag main-actor only.
    @MainActor static var prefersCrossFadeTransitions: Bool {
        #if os(iOS)
        UIAccessibility.prefersCrossFadeTransitions
        #else
        false
        #endif
    }
}

/// Brink's named transitions — the entrance and exit half of `BrinkMotion`.
///
/// `BrinkMotion` named the curves but nothing named the *movement*, so 137
/// `.transition(...)` call sites had grown into ~30 spellings: four scale
/// amplitudes for the same badge role, `.move(edge:.bottom).combined(with:
/// .opacity)` and `.opacity.combined(with: .move(edge:.bottom))` side by side,
/// and a `brinkSectionReveal` helper with zero call sites. Reach for these
/// instead of assembling a transition inline.
///
/// Amplitude is a parameter, not a new spelling: a surface that genuinely needs
/// a deeper scale says `emerge(scale: 0.84)` rather than inventing one.
enum BrinkTransition {
    /// Content that appears in place, with no direction to communicate.
    static var fade: AnyTransition { .opacity }

    /// Content arriving from below: results, rows, inline panels, bottom chrome.
    static var rise: AnyTransition { .opacity.combined(with: .move(edge: .bottom)) }

    /// Content arriving from above: toasts, banners, filter and status bars.
    static var drop: AnyTransition { .opacity.combined(with: .move(edge: .top)) }

    /// The default `emerge` amplitude. One value for every control-sized swap,
    /// so a badge and a pill do not scale by different amounts.
    static let emergeScale: CGFloat = 0.94

    /// A control or card materialising in place: badges, pills, state swaps.
    static var emerge: AnyTransition { emerge(scale: emergeScale) }

    static func emerge(scale: CGFloat = emergeScale, anchor: UnitPoint = .center) -> AnyTransition {
        .opacity.combined(with: .scale(scale: scale, anchor: anchor))
    }

    /// Movement with no fade, for opaque chrome — a docked player strip that
    /// faded while it slid would show the page through its own glass.
    static func slide(from edge: Edge) -> AnyTransition {
        .move(edge: edge)
    }

    /// A small positional nudge rather than a full slide — for content that
    /// changes inside a fixed frame, where `rise` would travel the whole height.
    static func lift(by offset: CGFloat = 6) -> AnyTransition {
        .opacity.combined(with: .offset(y: offset))
    }

    /// Arrive with motion, leave by fading. The asymmetry is deliberate: an
    /// exit that retraces the entrance reads as an undo, not a dismissal.
    static func arrive(from edge: Edge) -> AnyTransition {
        .asymmetric(
            insertion: .opacity.combined(with: .move(edge: edge)),
            removal: .opacity
        )
    }

    /// A horizontal page or step change, directional like a navigation push.
    static func page(forward: Bool, fades: Bool = true) -> AnyTransition {
        let insertion: AnyTransition = .move(edge: forward ? .trailing : .leading)
        let removal: AnyTransition = .move(edge: forward ? .leading : .trailing)
        guard fades else { return .asymmetric(insertion: insertion, removal: removal) }
        return .asymmetric(
            insertion: insertion.combined(with: .opacity),
            removal: removal.combined(with: .opacity)
        )
    }

    /// Honours Reduce Motion, the in-app motion switch and Prefer Cross-Fade
    /// Transitions: every token collapses to a plain fade, which is the one
    /// transition that carries no movement to suppress.
    @MainActor
    static func resolved(_ transition: AnyTransition, reduceMotion: Bool) -> AnyTransition {
        let prefersFade = reduceMotion
            || BrinkMotionPreference.isAppMotionDisabled
            || BrinkMotionPreference.prefersCrossFadeTransitions
        return prefersFade ? fade : transition
    }
}
