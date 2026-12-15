import SwiftUI

/// The whole inbox on a page of its own: the same cards, one under another,
/// tall and nearly edge to edge.
///
/// The list moves like the edge list it is modelled on: cards stretch a little
/// with the speed of the scroll and settle when it stops, they dissolve softly
/// under the top of the screen, and holding one lifts it with its actions.
struct InboxAllView: View {
    var items: [Actionable]
    var onOpen: (Actionable) -> Void
    var onTriage: (Actionable, Triage) -> Void
    var onDoIt: (Actionable) -> Void
    var onBack: () -> Void

    /// 0 at rest, 1 at a fast flick.
    @State private var speed: CGFloat = 0
    @State private var stamp = Date.now
    /// The card being held, which lifts toward you.
    @State private var held: Actionable.ID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let side: CGFloat = 14
    private let gap: CGFloat = 12
    /// Height over width. Taller than the cards on Home.
    private let shape: CGFloat = 1.24

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: gap) {
                header
                    .padding(.horizontal, LM.page - side)
                    .padding(.top, 2)
                    .padding(.bottom, 6)

                if items.isEmpty {
                    empty
                } else {
                    ForEach(items) { item in
                        InboxCard(item: item, focused: false)
                            .aspectRatio(1 / shape, contentMode: .fit)
                            .contentShape(RoundedRectangle(cornerRadius: InboxCard.radius, style: .continuous))
                            .onTapGesture {
                                Haptics.soft()
                                onOpen(item)
                            }
                            // Hold a card and it lifts; let go and it settles back.
                            .onLongPressGesture(minimumDuration: 0.25, maximumDistance: 12, perform: {}) { pressing in
                                if pressing { Haptics.soft() }
                                withAnimation(.easeOut(duration: 0.18)) { held = pressing ? item.id : nil }
                            }
                            // Cards stretch with the speed of the scroll, taller more than wider.
                            .scaleEffect(x: 1 + 0.03 * speed + (held == item.id ? 0.04 : 0),
                                         y: 1 + 0.06 * speed + (held == item.id ? 0.04 : 0))
                            .shadow(color: .black.opacity(held == item.id ? 0.22 : 0), radius: 28, y: 16)
                            .zIndex(held == item.id ? 1 : 0)
                            .transition(.scale(scale: 0.92).combined(with: .opacity))
                    }
                }
            }
            .padding(.horizontal, side)
            .padding(.bottom, 8)
        }
        .scrollIndicators(.hidden)
        .scrollEdgeEffectHidden(true, for: .all)
        .safeAreaPadding(.bottom, CaptureDock.clearance)
        // Room for the way back, where a navigation bar would be.
        .safeAreaPadding(.top, 54)
        .background(LM.paper.ignoresSafeArea())
        // The edges: quiet at rest, and cards blur and glow as they pass,
        // more the faster the list moves.
        .overlay {
            VStack(spacing: 0) {
                EdgeGlow(top: true, speed: speed, depth: 58)
                Spacer(minLength: 0)
                EdgeGlow(top: false, speed: speed, depth: 62)
            }
            .ignoresSafeArea()
        }
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { old, new in
            let now = Date.now
            let dt = now.timeIntervalSince(stamp)
            stamp = now
            guard !reduceMotion, dt > 0.001, dt < 0.1 else { return }
            // Points a second, eased so one fast frame does not jolt the cards.
            let target = min(1, abs(new - old) / dt / 1300)
            speed += (target - speed) * 0.3
        }
        .onScrollPhaseChange { _, phase in
            guard phase == .idle, speed != 0 else { return }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) { speed = 0 }
        }
        // The way back. A navigation bar would start at the status bar, and on
        // Home that is under the capture band, so the page carries its own.
        .overlay(alignment: .topLeading) {
            Button { Haptics.light(); onBack() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(LM.ink)
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .glassEffect(.regular.tint(.white.opacity(0.7)).interactive(), in: .circle)
            .accessibilityLabel("Back")
            .padding(.leading, 15)
            .padding(.top, 10)
        }
        .toolbar(.hidden, for: .navigationBar)
        .animation(.spring(response: 0.5, dampingFraction: 0.86), value: items.map(\.id))
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("Important")
                .font(.display(30))
                .tracking(-0.9)
                .foregroundStyle(LM.ink)
            Text("\(items.count)")
                .font(.display(30))
                .tracking(-0.9)
                .foregroundStyle(LM.ink3)
                .contentTransition(.numericText())
        }
    }

    private var empty: some View {
        VStack(spacing: 6) {
            Image(systemName: "tray")
                .font(.system(size: 30, weight: .regular))
                .foregroundStyle(LM.ink)
                .padding(.bottom, 6)
            Text("All clear")
                .font(.lm(.headline))
                .foregroundStyle(LM.ink)
            Text("Everything that needed you is handled.")
                .font(.lm(.subheadline))
                .foregroundStyle(LM.ink2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 80)
    }
}

/// One edge of the list. Cards passing through it blur, deeper toward the edge,
/// and a glow of light comes up with the speed of the scroll.
private struct EdgeGlow: View {
    var top: Bool
    var speed: CGFloat
    /// How far the edge reaches into the list at rest.
    var depth: CGFloat

    var body: some View {
        let from: UnitPoint = top ? .top : .bottom
        let to: UnitPoint = top ? .bottom : .top
        ZStack {
            // Three sheets of blur, each reaching less far, so it deepens toward the edge.
            // Only the lightest one is there at rest; the others come in with speed.
            ForEach(0..<3, id: \.self) { i in
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .mask {
                        LinearGradient(stops: [.init(color: .black, location: 0),
                                               .init(color: .black, location: 0.12 * CGFloat(2 - i)),
                                               .init(color: .clear, location: 1 - 0.28 * CGFloat(i))],
                                       startPoint: from, endPoint: to)
                    }
                    .opacity(i == 0 ? 0.7 + 0.3 * speed : speed)
            }
            // The page colour, so the card melts into the page.
            LinearGradient(stops: [.init(color: LM.paper.opacity(0.7), location: 0),
                                   .init(color: LM.paper.opacity(0.28), location: 0.45),
                                   .init(color: LM.paper.opacity(0), location: 1)],
                           startPoint: from, endPoint: to)
            // The glow that comes up with speed.
            LinearGradient(stops: [.init(color: .white.opacity(0.95 * speed), location: 0),
                                   .init(color: .white.opacity(0.45 * speed), location: 0.45),
                                   .init(color: .white.opacity(0), location: 1)],
                           startPoint: from, endPoint: to)
                .blendMode(.plusLighter)
        }
        .frame(height: depth * (1 + 1.5 * speed))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
