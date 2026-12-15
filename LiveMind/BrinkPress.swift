import SwiftUI

// Copied from Brink (ProjectBrink/Helpers/BrinkMotion.swift). Motion settings shim below.
enum AppExperienceSettings { static var isMotionDisabled: Bool { false } }


/// A flat, springy press for small / inline controls (mini-player transport,
/// pills) that shouldn't carry the raised skeuomorphic cap of
/// `BrinkTactileButtonStyle`, but should still depress with the same Brink feel.
/// Visual-only (scale): the button's action keeps its own haptic so press
/// timing stays identical to the tactile transport keys.
struct BrinkPressStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        PressBody(configuration: configuration, pressedScale: pressedScale)
    }

    private struct PressBody: View {
        let configuration: ButtonStyleConfiguration
        let pressedScale: CGFloat
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        // Read as a plain static, NOT `@AppStorage`. A ButtonStyle's body is
        // instantiated once per button, so an `@AppStorage` here means one
        // `UserDefaults.didChange` observer per pressable control — and every
        // observer re-evaluates on ANY defaults write, not just this key. That
        // is affordable at a few dozen call sites and an app-wide offender once
        // press response is universal. `brinkAnimation` already reads the
        // override this way; the cost is that flipping the toggle only takes
        // effect on the next render, which is fine for a control in a sheet.
        private var motionDisabled: Bool { AppExperienceSettings.isMotionDisabled }

        var body: some View {
            configuration.label
                .scaleEffect(configuration.isPressed && !reduceMotion && !motionDisabled ? pressedScale : 1.0)
                .opacity(configuration.isPressed ? 0.86 : 1)
                .animation(reduceMotion || motionDisabled ? nil : BrinkMotion.pop,
                           value: configuration.isPressed)
        }
    }
}

extension View {
    /// The soft, upward-floating entrance used by Brink's authored sheets.
    /// Callers own the reveal timing so several elements can be staged, while
    /// this primitive keeps the visual treatment identical across surfaces.
    func brinkFloatingEntry(_ isPresented: Bool, reduceMotion: Bool) -> some View {
        compositingGroup()
            .blur(radius: isPresented || reduceMotion ? 0 : 10)
            .opacity(isPresented || reduceMotion ? 1 : 0)
            .offset(y: isPresented || reduceMotion ? 0 : 80)
    }

    /// A state change, not an ambient effect. Keeps transport and saved-state
    /// symbols consistent while removing spatial motion for either preference.
    func brinkSymbolChange<Value: Equatable>(value: Value) -> some View {
        modifier(BrinkSymbolChangeModifier(value: value))
    }

    /// Flat springy press for small/inline controls: `Button { } label: { }.brinkPress()`.
    func brinkPress(pressedScale: CGFloat = 0.97) -> some View {
        buttonStyle(BrinkPressStyle(pressedScale: pressedScale))
    }

    /// One-shot reveal: the section starts offset + invisible, then springs into
    /// place the first time it mounts. `delay` lets the caller stagger siblings.
    /// Respects Reduce Motion. Plays the entrance only during the home's initial
    /// reveal cascade (a short window after the screen first appears). Sections
    /// that come on screen later — scrolled to, or re-entered after scrolling
    /// back — render instantly. This is deliberate: in a `LazyVStack` rows are
    /// re-created with fresh `@State` every time they scroll into view, so a
    /// per-appearance entrance meant a fast scroll-up re-hid each section at
    /// opacity 0 for ~0.2s, reading as a skipped/blank section.
    func brinkSectionReveal(delay: Double = 0) -> some View {
        modifier(BrinkSectionRevealModifier(delay: delay))
    }
}

private struct BrinkSymbolChangeModifier<Value: Equatable>: ViewModifier {
    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var motionDisabled: Bool { AppExperienceSettings.isMotionDisabled }

    func body(content: Content) -> some View {
        content
            .contentTransition(reduceMotion || motionDisabled ? .opacity : .symbolEffect(.replace))
            .symbolEffectsRemoved(reduceMotion || motionDisabled)
            .animation(reduceMotion || motionDisabled ? nil : BrinkMotion.quick, value: value)
    }
}

private struct BrinkSectionRevealModifier: ViewModifier {
    let delay: Double
    @State private var hasAppeared: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var motionDisabled: Bool { AppExperienceSettings.isMotionDisabled }

    /// Wall-clock start of the first reveal this session. Set once, on the first
    /// section to appear. Only sections appearing within `cascadeWindow` of it
    /// animate; everything after shows instantly. Main-thread-only access.
    nonisolated(unsafe) private static var cascadeStart: Date?
    private static let cascadeWindow: TimeInterval = 3.0

    init(delay: Double) {
        self.delay = delay
        let now = Date()
        if BrinkSectionRevealModifier.cascadeStart == nil {
            BrinkSectionRevealModifier.cascadeStart = now
        }
        let start = BrinkSectionRevealModifier.cascadeStart ?? now
        let withinCascade = now.timeIntervalSince(start) < BrinkSectionRevealModifier.cascadeWindow
        // Seed in init (not onAppear) so a re-mounted row never flashes at
        // opacity 0 for a frame: outside the cascade it starts fully revealed.
        _hasAppeared = State(initialValue: !withinCascade)
    }

    func body(content: Content) -> some View {
        content
            .opacity(hasAppeared ? 1 : 0)
            .offset(y: hasAppeared || reduceMotion || motionDisabled ? 0 : 12)
            .scaleEffect(hasAppeared || reduceMotion || motionDisabled ? 1 : 0.99, anchor: .bottom)
            .task {
                guard !hasAppeared else { return }
                if reduceMotion || motionDisabled {
                    hasAppeared = true
                    return
                }
                do { try await Task.sleep(for: .seconds(max(0, delay) + 0.05)) }
                catch { return }
                guard !Task.isCancelled else { return }
                withAnimation(BrinkMotion.gentle) { hasAppeared = true }
            }
    }
}
