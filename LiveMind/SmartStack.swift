import SwiftUI

enum Triage { case done, archived }

/// How Important is drawn on Home. Picture cards are the design; the others are
/// there to compare against, from the prototype menu behind the greeting.
enum ImportantStyle: String, CaseIterable {
    /// One full picture card at a time, with a frosted caption.
    case cards = "Picture cards"
    /// When, what and why on white, with the scene dissolving in from the right.
    /// Tried on Home and turned down.
    case lead = "Words first"
    /// Smaller cards, picture on top and words on white, with the next one showing.
    case small = "Small cards"
    /// Plain rows in one white card, with a tick.
    case list = "List"
}

/// The life inbox on Home, most urgent first. Tap a card for the rest, hold it
/// for done, archive and remind.
struct SmartStack: View {
    var items: [Actionable]
    var style: ImportantStyle = .cards
    var namespace: Namespace.ID
    var onOpen: (Actionable) -> Void
    var onTriage: (Actionable, Triage) -> Void
    var onDoIt: (Actionable) -> Void
    var onViewAll: () -> Void = {}

    @State private var current: Actionable.ID?
    /// Rows that have just been ticked and are about to leave.
    @State private var ticked: Set<Actionable.ID> = []

    private let cardHeight: CGFloat = 264
    /// The carousel starts on the page margin, in line with the text above it.
    private let margin: CGFloat = LM.page
    /// How many rows the list shows on Home. The rest are behind the heading.
    private let shown = 3

    var body: some View {
        VStack(alignment: .leading, spacing: LM.gap) {
            header
            if items.isEmpty {
                inboxZero
            } else {
                switch style {
                case .lead:
                    leadCards
                    pager
                case .cards:
                    carousel
                    pager
                case .small:
                    smallCards
                case .list:
                    list
                }
            }
        }
    }

    /// The title is the way in to the whole list.
    private var header: some View {
        Button(action: onViewAll) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Important")
                    .font(.lm(.title3, .semibold))
                    .foregroundStyle(LM.ink)
                Rolling("\(items.count)", size: 20)
                    .font(.lm(.title3, .semibold))
                    .foregroundStyle(LM.ink3)
                if !items.isEmpty {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(LM.ink3)
                }
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(items.isEmpty)
        .accessibilityLabel("Important, \(items.count). View all")
        .animation(.snappy, value: items.count)
    }

    private var carousel: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 10) {
                ForEach(items) { item in
                    InboxCard(item: item,
                              focused: item.id == (current ?? items.first?.id),
                              parallax: margin)
                        .containerRelativeFrame(.horizontal) { width, _ in width - margin * 2 - 16 }
                        .frame(height: cardHeight)
                        .matchedTransitionSource(id: item.id, in: namespace)
                        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: InboxCard.radius, style: .continuous))
                        .onTapGesture {
                            Haptics.soft()
                            onOpen(item)
                        }
                        .contextMenu { actions(item) }
                        .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                            content.scaleEffect(1 - abs(phase.value) * 0.035)
                        }
                        .transition(.scale(scale: 0.92).combined(with: .opacity))
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $current)
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .contentMargins(.horizontal, margin, for: .scrollContent)
        .padding(.horizontal, -LM.page)
        .frame(height: cardHeight)
        .sensoryFeedback(.selection, trigger: current)
    }

    /// The words-first cards: nearly the full width, and short, so the rest of
    /// Home shows under them.
    private var leadCards: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 10) {
                ForEach(items) { item in
                    LeadCard(item: item, parallax: margin)
                        .containerRelativeFrame(.horizontal) { width, _ in width - margin * 2 + 16 }
                        .matchedTransitionSource(id: item.id, in: namespace)
                        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: LeadCard.radius, style: .continuous))
                        .onTapGesture {
                            Haptics.soft()
                            onOpen(item)
                        }
                        .contextMenu { actions(item) }
                        .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                            content.scaleEffect(1 - abs(phase.value) * 0.03)
                        }
                        .transition(.scale(scale: 0.92).combined(with: .opacity))
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $current)
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .contentMargins(.horizontal, margin, for: .scrollContent)
        .padding(.horizontal, -LM.page)
        .frame(height: LeadCard.height)
        .sensoryFeedback(.selection, trigger: current)
    }

    /// Small page dots; the current card's dot stretches into a bar.
    private var pager: some View {
        let active = current ?? items.first?.id
        return HStack(spacing: 6) {
            ForEach(items) { item in
                Capsule()
                    .fill(item.id == active ? LM.ink : LM.ink.opacity(0.16))
                    .frame(width: item.id == active ? 18 : 6, height: 6)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: active)
        .animation(.snappy, value: items.count)
        .accessibilityHidden(true)
    }

    /// The quieter cards: narrower, so the next one always shows, and no dots.
    private var smallCards: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 12) {
                ForEach(items) { item in
                    SmallCard(item: item)
                        .frame(width: SmallCard.width)
                        .matchedTransitionSource(id: item.id, in: namespace)
                        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: SmallCard.radius, style: .continuous))
                        .onTapGesture {
                            Haptics.soft()
                            onOpen(item)
                        }
                        .contextMenu { actions(item) }
                        .transition(.scale(scale: 0.92).combined(with: .opacity))
                }
            }
            .scrollTargetLayout()
            // Room for the cards' shadow inside the scroll view.
            .padding(.vertical, 18)
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, margin, for: .scrollContent)
        .padding(.horizontal, -LM.page)
        .padding(.vertical, -18)
    }

    @ViewBuilder private func actions(_ item: Actionable) -> some View {
        Button("Mark done", systemImage: "checkmark") { onTriage(item, .done) }
        Button("Archive", systemImage: "archivebox") { onTriage(item, .archived) }
        Button("Remind me tonight", systemImage: "moon") { Haptics.light() }
    }

    private var list: some View {
        let top = Array(items.prefix(shown))
        return VStack(spacing: 0) {
            ForEach(top) { item in
                ImportantRow(item: item, ticked: ticked.contains(item.id), onTick: { tick(item) })
                    .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .matchedTransitionSource(id: item.id, in: namespace)
                    .onTapGesture {
                        Haptics.soft()
                        onOpen(item)
                    }
                    .contextMenu { actions(item) }
                    .overlay(alignment: .bottom) {
                        if item.id != top.last?.id {
                            Rectangle()
                                .fill(LM.hairline)
                                .frame(height: 1)
                                .padding(.leading, ImportantRow.inset)
                        }
                    }
                    .transition(.opacity)
            }
        }
        .softCard(radius: 26)
    }

    /// The tick fills, then the row leaves and the Done bar comes up.
    private func tick(_ item: Actionable) {
        guard !ticked.contains(item.id) else { return }
        Haptics.success()
        ticked.insert(item.id)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            onTriage(item, .done)
            ticked.remove(item.id)
        }
    }

    private var inboxZero: some View {
        VStack(spacing: 6) {
            Image(systemName: "tray")
                .font(.system(size: 30, weight: .regular))
                .foregroundStyle(LM.ink)
                .padding(.bottom, 6)
            Text("All clear")
                .font(.lm(.headline))
                .foregroundStyle(LM.ink)
            Text("Nothing needs you right now.")
                .font(.lm(.subheadline))
                .foregroundStyle(LM.ink2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .background(RoundedRectangle(cornerRadius: LM.cardRadius, style: .continuous).fill(LM.surface))
        .transition(.opacity)
    }
}

// MARK: - Lead card

/// Words first: when, what and why on white, and the scene dissolving in from
/// the right instead of filling the card.
struct LeadCard: View {
    static let radius: CGFloat = 32
    static let height: CGFloat = 156

    let item: Actionable
    /// Where the card rests in a carousel. Set, the picture drifts a little as the card is swiped.
    var parallax: CGFloat? = nil

    /// How much of the card the picture reaches across, and how much the words get.
    private static let pictureShare: CGFloat = 0.6
    private static let wordsShare: CGFloat = 0.6

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Self.radius, style: .continuous) }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            ZStack(alignment: .leading) {
                picture(rest: parallax.map { $0 + width * (1 - Self.pictureShare) })
                    .frame(width: width * Self.pictureShare, height: Self.height)
                    .clipped()
                    // Nothing of it under the words, all of it by the far edge.
                    .mask {
                        LinearGradient(stops: [.init(color: .clear, location: 0),
                                               .init(color: .black.opacity(0.2), location: 0.3),
                                               .init(color: .black, location: 0.68)],
                                       startPoint: .leading, endPoint: .trailing)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)

                words
                    .frame(width: width * Self.wordsShare, alignment: .leading)
            }
        }
        .frame(height: Self.height)
        .overlay(alignment: .topTrailing) {
            if !item.people.isEmpty { AvatarStack(people: item.people, size: 28).padding(12) }
        }
        .clipShape(shape)
        .background(
            shape.fill(.white)
                .shadow(color: .black.opacity(0.07), radius: 22, y: 10)
                .shadow(color: .black.opacity(0.03), radius: 1, y: 1)
        )
        .contentShape(shape)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func picture(rest: CGFloat?) -> some View {
        let scene = SceneImage(illo: item.art, set: "card", anchor: .top)
        if let rest {
            scene
                .scaleEffect(1.16, anchor: .top)
                .visualEffect { view, proxy in
                    let x = proxy.frame(in: .scrollView(axis: .horizontal)).minX - rest
                    return view.offset(x: max(-24, min(24, -x * 0.07)))
                }
        } else {
            scene
        }
    }

    /// When at the top; what and why sit together at the bottom.
    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: item.source.symbol)
                    .font(.lm(.caption2, .semibold))
                Text(item.when)
                    .font(.lm(.footnote, .medium))
            }
            .foregroundStyle(LM.ink2)
            .lineLimit(1)

            Spacer(minLength: 6)

            Text(item.title)
                .font(.display(20))
                .tracking(-0.5)
                .foregroundStyle(LM.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.9)
                .fixedSize(horizontal: false, vertical: true)
            Text(item.brief.isEmpty ? item.detail : item.brief)
                .font(.lm(.subheadline))
                .foregroundStyle(LM.ink2)
                .lineLimit(2)
                .padding(.top, 3)
        }
        .padding(.leading, 18)
        .padding(.vertical, 16)
    }
}

// MARK: - Small card

/// The quieter picture card: the scene on top, the words on plain white under it.
struct SmallCard: View {
    static let width: CGFloat = 258
    static let radius: CGFloat = 26

    let item: Actionable

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SceneImage(illo: item.art, set: "card", anchor: .top)
                .frame(height: 124)
                .clipShape(RoundedRectangle(cornerRadius: Self.radius - 6, style: .continuous))
                .padding(6)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.lm(.callout, .medium))
                    .tracking(-0.3)
                    .foregroundStyle(LM.ink)
                    .lineLimit(1)
                Text(item.brief.isEmpty ? item.detail : item.brief)
                    .font(.lm(.footnote))
                    .tracking(-0.2)
                    .foregroundStyle(LM.ink2)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Image(systemName: item.source.symbol)
                        .font(.lm(.caption2, .semibold))
                    Text(item.when)
                        .font(.lm(.caption, .medium))
                    Spacer(minLength: 0)
                    if !item.people.isEmpty { AvatarStack(people: item.people, size: 22) }
                }
                .foregroundStyle(LM.ink3)
                .frame(height: 22)
                .padding(.top, 8)
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 14)
        }
        .softCard(radius: Self.radius)
        .contentShape(RoundedRectangle(cornerRadius: Self.radius, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Row

/// One thing that needs you: a tick, what it is and when, and one line of why.
struct ImportantRow: View {
    let item: Actionable
    var ticked: Bool
    var onTick: () -> Void

    private static let tick: CGFloat = 22
    private static let side: CGFloat = 16
    private static let gap: CGFloat = 11
    /// Where the text starts, which is where the rule between rows starts too.
    static let inset = side + tick + gap

    var body: some View {
        HStack(alignment: .top, spacing: Self.gap) {
            Button(action: onTick) {
                MFCheck(on: ticked, t: .liveMind, fill: LM.ink, ink: .white, size: Self.tick)
                    // A full-size place to tap around a small circle.
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .frame(width: Self.tick, height: Self.tick)
            .accessibilityLabel("Mark done")

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(item.title)
                        .font(.lm(.callout, .medium))
                        .tracking(-0.3)
                        .foregroundStyle(LM.ink)
                        .strikethrough(ticked, color: LM.ink3)
                        // A long title wraps; it is never cut short.
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Text(item.when)
                        .font(.lm(.caption))
                        .foregroundStyle(LM.ink3)
                        .lineLimit(1)
                        .layoutPriority(1)
                }
                HStack(spacing: 8) {
                    Text(item.brief.isEmpty ? item.detail : item.brief)
                        .font(.lm(.subheadline))
                        .foregroundStyle(LM.ink2)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if !item.people.isEmpty { AvatarStack(people: item.people, size: 22) }
                }
                .frame(minHeight: 22)
            }
        }
        .padding(.horizontal, Self.side)
        .padding(.vertical, 14)
        .opacity(ticked ? 0.5 : 1)
        .animation(.easeOut(duration: 0.2), value: ticked)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(item.title), \(item.when). \(item.brief.isEmpty ? item.detail : item.brief)")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Card

/// Full-image inbox card. The scene fills the card; the copy sits on a frosted
/// glass panel at the bottom. The focused card gets a glow that slides around its edge.
struct InboxCard: View {
    static let radius: CGFloat = 30

    let item: Actionable
    var focused: Bool
    /// Where the card rests in a carousel. Set, the picture drifts behind the card as it is swiped.
    var parallax: CGFloat? = nil

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Self.radius, style: .continuous) }

    var body: some View {
        ZStack(alignment: .bottom) {
            picture

            panel.padding(8)
        }
        .overlay(alignment: .topLeading) { whenChip.padding(14) }
        .overlay(alignment: .topTrailing) {
            if !item.people.isEmpty { AvatarStack(people: item.people, size: 30).padding(13) }
        }
        .clipShape(shape)
        .overlay(InnerGlow(radius: Self.radius))
        .overlay(GlowRing(radius: Self.radius, active: focused))
        .shadow(color: .black.opacity(0.10), radius: 16, y: 8)
        .contentShape(shape)
        .accessibilityElement(children: .contain)
    }

    /// The scene. In a carousel it is a little wider than the card and moves
    /// slower than it, so the picture seems to sit behind the glass.
    @ViewBuilder private var picture: some View {
        let scene = SceneImage(illo: item.art, set: "card", anchor: .top)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        if let rest = parallax {
            scene
                .scaleEffect(1.18, anchor: .top)
                .visualEffect { view, proxy in
                    let x = proxy.frame(in: .scrollView(axis: .horizontal)).minX - rest
                    return view.offset(x: max(-30, min(30, -x * 0.085)))
                }
        } else {
            scene
        }
    }

    /// What it is and why. Tapping the card opens the rest.
    private var panel: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.title)
                .font(.lm(.headline))
                .foregroundStyle(LM.ink)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Text(item.brief.isEmpty ? item.detail : item.brief)
                .font(.lm(.subheadline))
                .foregroundStyle(LM.ink2)
                .lineLimit(1)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular.tint(.white.opacity(0.72)),
                     in: RoundedRectangle(cornerRadius: Self.radius - 8, style: .continuous))
    }

    private var whenChip: some View {
        HStack(spacing: 6) {
            Image(systemName: item.source.symbol)
                .font(.lm(.caption2, .semibold))
            Text(item.when)
                .font(.lm(.caption, .semibold))
        }
        .foregroundStyle(LM.ink)
        .padding(.horizontal, 10)
        .frame(height: 28)
        .glassEffect(.regular.tint(.white.opacity(0.7)), in: .capsule)
    }
}

/// A soft white inner shadow plus a crisp light rim, so the card reads as a
/// lit glass object rather than a flat picture.
struct InnerGlow: View {
    var radius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            // Inner shadow: a wide white stroke blurred inward, clipped to the card.
            shape.strokeBorder(.white.opacity(0.85), lineWidth: 18)
                .blur(radius: 14)
            // Brighter top edge, as if lit from above.
            shape.strokeBorder(
                LinearGradient(colors: [.white.opacity(0.9), .white.opacity(0.35)],
                               startPoint: .top, endPoint: .bottom),
                lineWidth: 1.5)
        }
        .clipShape(shape)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A white shimmer that travels around the inside of the card's edge.
struct GlowRing: View {
    var radius: CGFloat
    var active: Bool

    var body: some View {
        TimelineView(.animation(paused: !active)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let angle = Angle.degrees((t * 80).truncatingRemainder(dividingBy: 360))
            let band = AngularGradient(
                stops: [
                    .init(color: .white.opacity(0), location: 0.00),
                    .init(color: .white.opacity(0), location: 0.55),
                    .init(color: .white.opacity(0.55), location: 0.70),
                    .init(color: .white, location: 0.80),
                    .init(color: .white.opacity(0.55), location: 0.88),
                    .init(color: .white.opacity(0), location: 1.00)
                ],
                center: .center, angle: angle)
            let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
            ZStack {
                // Soft bloom bleeding inward over the image.
                shape.strokeBorder(band, lineWidth: 14).blur(radius: 10).opacity(0.7)
                // Crisp bright edge.
                shape.strokeBorder(band, lineWidth: 2)
            }
            .clipShape(shape)
            .blendMode(.plusLighter)
        }
        .opacity(active ? 1 : 0)
        .animation(.easeInOut(duration: 0.4), value: active)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Compact capsule used on cards. Black when prominent, grey otherwise.
struct PillButtonStyle: ButtonStyle {
    var prominent: Bool
    var square = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.lm(.subheadline, .semibold))
            .foregroundStyle(prominent ? .white : LM.ink)
            .lineLimit(1)
            .padding(.horizontal, square ? 0 : 16)
            .frame(minWidth: 38)
            .frame(height: 38)
            .background(PickSurface(on: prominent, off: .well))
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(BrinkMotion.pop, value: configuration.isPressed)
    }
}
