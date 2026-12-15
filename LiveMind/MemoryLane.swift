import SwiftUI

struct MemoryLaneSection: View {
    let days: [DayDigest]
    @State private var open: Opened?

    struct Opened: Identifiable {
        let memory: Memory
        let day: String
        var id: Memory.ID { memory.id }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(days.reversed()) { day in
                LaneDay(day: day) { m in
                    Haptics.soft()
                    open = Opened(memory: m, day: day.date)
                }
            }
        }
        .padding(.bottom, 40)
        .sheet(item: $open) { o in RecordingView(memory: o.memory, dayLabel: o.day) }
    }
}

/// One day in Memory Lane: its name, its digest when there was enough said to
/// make one of, and what was captured.
struct LaneDay: View {
    let day: DayDigest
    var onOpen: (Memory) -> Void

    /// A day gets a digest once it has this many conversations.
    static let enough = 2

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(day.title)
                    .font(.lm(.headline, .semibold))
                    .foregroundStyle(LM.ink)
                Text(day.date.components(separatedBy: ", ").last ?? day.date)
                    .font(.lm(.subheadline))
                    .foregroundStyle(LM.ink3)
                Spacer(minLength: 0)
            }
            .padding(.bottom, 12)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            if day.memories.count >= Self.enough {
                DigestRow(day: day)
                    .padding(.bottom, 12)
            } else if day.memories.isEmpty {
                Text("Nothing captured.")
                    .font(.lm(.subheadline))
                    .foregroundStyle(LM.ink3)
                    .padding(.bottom, 12)
            }
            ForEach(day.memories) { m in
                MemoryRow(memory: m) { onOpen(m) }
                    .padding(.bottom, 12)
            }
        }
    }
}

/// Full-image card shared by Memory Lane: the scene fills the card and the
/// copy sits on a frosted glass panel, matching the inbox cards. The card
/// grows with its panel, so expanded text never clips.
struct GlassSceneCard<Panel: View>: View {
    let illo: Illo
    var chipSymbol: String
    /// Left out where a heading above the card already says it.
    var chip: String?
    /// Image left clear above the panel.
    var imageSpace: CGFloat
    @ViewBuilder var panel: Panel

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: InboxCard.radius, style: .continuous) }

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: imageSpace)
            panel
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassEffect(.regular.tint(.white.opacity(0.72)),
                             in: RoundedRectangle(cornerRadius: InboxCard.radius - 8, style: .continuous))
                .padding(8)
        }
        .background { SceneImage(illo: illo, anchor: .top) }
        .overlay(alignment: .topLeading) {
            if let chip {
                HStack(spacing: 5) {
                    Image(systemName: chipSymbol).font(.lm(.caption2, .semibold))
                    Text(chip).font(.lm(.caption, .semibold))
                }
                .foregroundStyle(LM.ink)
                .padding(.horizontal, 10)
                .frame(height: 28)
                .glassEffect(.regular.tint(.white.opacity(0.7)), in: .capsule)
                .padding(14)
            }
        }
        .clipShape(shape)
        .overlay(InnerGlow(radius: InboxCard.radius))
        .shadow(color: .black.opacity(0.10), radius: 16, y: 8)
        .contentShape(shape)
        .accessibilityElement(children: .contain)
    }
}

struct DigestRow: View {
    let day: DayDigest
    /// Where the day's Ask goes, when the row is somewhere Ask cannot open over.
    /// Set, the card has no Recap of its own.
    var onAsk: (() -> Void)? = nil
    /// Under a heading that names the day, the card does not say it again.
    var labelled = true
    @Environment(LiveLog.self) private var log
    /// The day's write-up is open.
    @State private var reading = false
    @Namespace private var zoom

    /// Hand the day to Ask, with its answer drawn from the day's memories.
    private func askAboutDay() {
        Haptics.light()
        let when = day.title == "Today" ? "today" : day.title == "Yesterday" ? "yesterday" : "on \(day.title)"
        let summaries = day.memories.reversed().map { $0.live ? "\($0.title) is still going." : "\($0.title): \($0.summary)" }
        log.ask = AskRequest(
            question: "What happened \(when)?",
            qa: AskQA(answer: ([day.headline] + summaries).joined(separator: "\n\n"),
                      steps: ["Reading \(day.memories.count) memories from \(day.date)", "Pulling out what mattered", "Checking what's still open"],
                      citations: day.memories.prefix(3).map {
                          AskCitation(art: $0.art, title: $0.title, when: "\(day.title == "Today" ? "Today" : day.weekday), \($0.start)")
                      }))
    }

    private var people: [Person] {
        var seen = Set<Person.ID>()
        return day.memories.flatMap(\.people).filter { seen.insert($0.id).inserted }
    }

    var body: some View {
        GlassSceneCard(illo: day.art, chipSymbol: "sparkles",
                       chip: labelled ? "\(day.title)'s digest" : nil, imageSpace: 132) {
            VStack(alignment: .leading, spacing: 0) {
                Text(day.headline)
                    .font(.lm(.headline))
                    .foregroundStyle(LM.ink)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    if onAsk == nil {
                        Button { askAboutDay() } label: {
                            Label("Recap", systemImage: "sparkle")
                        }
                        .buttonStyle(PillButtonStyle(prominent: true))
                        .accessibilityLabel("Ask about \(day.title)")
                    } else {
                        Text("\(day.memories.count) conversations · \(day.talkLabel)")
                            .font(.lm(.footnote, .medium))
                            .foregroundStyle(LM.ink2)
                    }
                    Spacer(minLength: 0)
                    if !people.isEmpty { AvatarStack(people: people, size: 28) }
                }
                .padding(.top, 12)
            }
        }
        .matchedTransitionSource(id: day.id, in: zoom)
        .onTapGesture {
            Haptics.soft()
            reading = true
        }
        .accessibilityHint("Opens the day's digest")
        .fullScreenCover(isPresented: $reading) {
            DigestPage(day: day) {
                reading = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { onAsk?() ?? askAboutDay() }
            }
            .navigationTransition(.zoom(sourceID: day.id, in: zoom))
        }
    }
}

extension Memory {
    func timing(at date: Date, log: LiveLog) -> String {
        if live {
            let elapsed = LiveLog.time(log.seconds(at: date))
            let state = log.capture == .capturing ? "Now" : log.capture == .summarizing ? "Ending" : "Paused"
            return "\(start) – \(state)  ·  \(elapsed)"
        }
        if start == end {
            return "\(start) – \(end)  ·  Under 1 min"
        }
        return "\(start) – \(end)  ·  \(lengthLabel)"
    }
}

struct MemoryRow: View {
    let memory: Memory
    var onOpen: () -> Void
    @Environment(LiveLog.self) private var log

    private var description: String {
        guard memory.live else { return memory.summary }
        if log.capture == .summarizing { return "Preparing your recap…" }
        if let discussion = log.discussion {
            let speaker = discussion.speaker.map { " with \($0)" } ?? ""
            return "Discussing \(discussion.topic)\(speaker)."
        }
        return memory.summary
    }

    var body: some View {
        if memory.live && log.capture == .capturing {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                card(time: memory.timing(at: context.date, log: log))
            }
        } else {
            card(time: memory.timing(at: .now, log: log))
        }
    }

    private func card(time: String) -> some View {
        ZStack(alignment: .topTrailing) {
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(time)
                        .font(.lm(.footnote, .medium))
                        .monospacedDigit()
                        .foregroundStyle(LM.ink2)
                        .padding(.trailing, 38)
                    Text(memory.title)
                        .font(.lm(.headline, .semibold))
                        .tracking(-0.25)
                        .foregroundStyle(LM.ink)
                        .padding(.top, 8)
                        .padding(.trailing, 34)
                    Text(description)
                        .font(.lm(.subheadline))
                        .foregroundStyle(LM.ink2)
                        .lineLimit(2)
                        .lineSpacing(2)
                        .padding(.top, 4)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18)
                .padding(.vertical, 17)
                .contentShape(Rectangle())
            }
            .buttonStyle(BrinkPressStyle())
            .accessibilityHint("Opens the recording")
            ShareLink(item: "\(memory.title)\n\(time)\n\n\(description)") {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(LM.ink)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Share \(memory.title)")
            .padding(.trailing, 8)
            .padding(.top, 3)
        }
        .softCard(radius: 24)
    }
}

private struct TightLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
    }
}

// MARK: - Memories tab

struct MemoriesView: View {
    let days: [DayDigest]
    var onBack: () -> Void = {}
    @State private var open: (memory: Memory, day: String)?

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                    ForEach(days.reversed()) { day in
                        Section {
                            VStack(alignment: .leading, spacing: 0) {
                                // A digest only when the day had enough said in it.
                                if day.memories.count >= LaneDay.enough {
                                    DigestRow(day: day).padding(.bottom, 12)
                                }
                                ForEach(day.memories) { m in
                                    MemoryRow(memory: m) {
                                        Haptics.soft()
                                        open = (m, day.date)
                                    }
                                    .padding(.bottom, 12)
                                }
                                Color.clear.frame(height: 12)
                            }
                            .padding(.horizontal, LM.page)
                        } header: {
                            // Full width and opaque, so cards scrolling under it never show at the edges.
                            HStack(alignment: .firstTextBaseline) {
                                Text(day.title)
                                    .font(.lm(.title3, .semibold))
                                    .foregroundStyle(LM.ink)
                                Text(day.date)
                                    .font(.lm(.subheadline))
                                    .foregroundStyle(LM.ink3)
                                Spacer()
                            }
                            .padding(.horizontal, LM.page)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background(.white)
                            .zIndex(1)
                            .id(day.id)
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .background(.white)
            .safeAreaPadding(.bottom, CaptureDock.clearance)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { BackItem(title: "Memory Lane", action: onBack) }
            // A solid bar: the art scrolling under it was tinting the title white.
            .toolbarBackground(.white, for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .sheet(isPresented: Binding(get: { open != nil }, set: { if !$0 { open = nil } })) {
                if let open { RecordingView(memory: open.memory, dayLabel: open.day) }
            }
        }
    }
}
