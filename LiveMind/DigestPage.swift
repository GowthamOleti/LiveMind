import SwiftUI

/// A day's digest, written up as an article: the picture, the headline, then
/// the day told in order, one conversation at a time.
struct DigestPage: View {
    let day: DayDigest
    /// Hand the day to Ask. Without it the page has no way in to Ask.
    var onAsk: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(LiveLog.self) private var log
    @State private var open: Memory?
    /// An Important item opened from inside a conversation.
    @State private var action: Actionable?
    /// The conversation whose people tray is opening.
    @State private var room: Memory.ID?

    private static let hero: CGFloat = 360

    /// The day in the order it happened.
    private var story: [Memory] { day.memories.reversed() }

    private var people: [Person] {
        var seen = Set<Person.ID>()
        return day.memories.flatMap { log.people(in: $0) }.filter { seen.insert($0.id).inserted }
    }

    private var stillOpen: [(memory: Memory, flag: Memory.Flag)] {
        story.flatMap { m in m.flags.filter { !$0.done }.map { (m, $0) } }
    }

    private var lede: String {
        day.lede.isEmpty ? story.map(\.summary).prefix(2).joined(separator: " ") : day.lede
    }

    var body: some View {
        ScrollViewReader { proxy in
            page
                .onChange(of: room) { _, id in
                    // The people tray opens downwards: bring it up the page so all of it shows.
                    guard let id else { return }
                    withAnimation(.smooth(duration: 0.45)) {
                        proxy.scrollTo("people-\(id)", anchor: UnitPoint(x: 0.5, y: 0.45))
                    }
                    room = nil
                }
        }
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SceneImage(illo: day.art)
                    .frame(height: Self.hero)
                    // Pulling down stretches the picture; scrolling up, it lags behind the page.
                    .visualEffect { view, proxy in
                        let y = proxy.frame(in: .scrollView).minY
                        return view
                            .scaleEffect(y > 0 ? 1 + y / 360 : 1, anchor: .bottom)
                            .offset(y: y < 0 ? -y * 0.4 : 0)
                    }

                article
                    .padding(.horizontal, LM.page)
                    .padding(.top, 28)
                    .padding(.bottom, 48)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32, style: .continuous)
                            .fill(.white))
                    .padding(.top, -32)
            }
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(edges: .top)
        .background(.white)
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(LM.ink)
                    .frame(width: 44, height: 44)
                    // The whole disc takes the tap, not only the glyph.
                    .contentShape(.circle)
                    .glassEffect(.regular.interactive(), in: .circle)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 16)
            .padding(.top, 6)
            .accessibilityLabel("Close")
        }
        .sheet(item: $open) { m in RecordingView(memory: m, dayLabel: day.date) }
        .sheet(item: $action) { item in ActionDetail(item: item, onComplete: {}) }
        .tint(LM.ink)
    }

    private var article: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(day.date)
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)
            Text(day.headline)
                .font(.display(30))
                .tracking(-0.9)
                .foregroundStyle(LM.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: 10) {
                if !people.isEmpty { AvatarStack(people: people, size: 26) }
                Text("\(day.memories.count) conversations · \(day.talkLabel)")
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink2)
            }
            .padding(.top, 16)

            Text(lede)
                .font(.lm(.title3, .regular))
                .foregroundStyle(LM.ink)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 24)

            ForEach(Array(story.enumerated()), id: \.element.id) { index, memory in
                DigestChapter(memory: memory, picture: index % 2 == 0,
                              onOpen: { open = $0 },
                              onAction: { action = $0 },
                              onRoom: { room = memory.id })
                    .padding(.top, 32)
                    .id("people-\(memory.id)")
            }

            if !stillOpen.isEmpty {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Still open")
                        .font(.display(22))
                        .tracking(-0.5)
                        .foregroundStyle(LM.ink)
                    ForEach(Array(stillOpen.enumerated()), id: \.offset) { _, entry in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Circle().fill(LM.ink).frame(width: 6, height: 6)
                                .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 3 }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.flag.title)
                                    .font(.lm(.callout, .medium))
                                    .foregroundStyle(LM.ink)
                                Text(entry.memory.title)
                                    .font(.lm(.footnote))
                                    .foregroundStyle(LM.ink3)
                            }
                        }
                    }
                }
                .padding(.top, 32)
            }

            if let onAsk {
                Button(action: onAsk) {
                    Label("Ask about this day", systemImage: "sparkle")
                }
                .buttonStyle(InkPillStyle())
                .padding(.top, 32)
            }
        }
    }
}
