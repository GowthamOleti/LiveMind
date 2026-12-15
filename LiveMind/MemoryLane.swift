import SwiftUI

// MARK: - Days in view

/// Which day Memory Lane is on as the page scrolls. The days down the page
/// write to it; the week strip and the day bar that floats over them read it.
@Observable final class LaneScroll {
    /// The day at the top of the page.
    var current: DayDigest.ID?
    /// The week strip has scrolled away, so the floating bar stands in for it.
    var stuck = false

    /// A picked day is being scrolled to: the days passing by do not count.
    @ObservationIgnored var jumping = false
    /// Where each day starts on screen.
    @ObservationIgnored var tops: [DayDigest.ID: CGFloat] = [:]
    /// Where the week strip ends, and where Memory Lane starts.
    @ObservationIgnored var stripBottom: CGFloat = .infinity
    @ObservationIgnored var sectionTop: CGFloat = 0
    /// Where the page's content starts on screen, before the page has risen.
    @ObservationIgnored var edge: CGFloat = 0

    /// Read the page again. `line` is where its content starts right now, and a
    /// day counts once its start is within `lead` of that.
    func read(days: [DayDigest], line: CGFloat, lead: CGFloat = LaneBar.lift + LaneBar.height + 96) {
        // The bar comes in as the strip's days pass under where it sits.
        let away = days.count > 1 && stripBottom < line + 40 + LaneBar.lift
        if stuck != away { stuck = away }
        guard !jumping else { return }
        // Newest first down the page: the furthest day whose start has come up.
        let day = days.reversed().last { (tops[$0.id] ?? .infinity) <= line + lead } ?? days.last
        if current != day?.id { current = day?.id }
    }

    /// The day to show as picked: the one in view, or today.
    func picked(in days: [DayDigest]) -> DayDigest.ID? {
        days.contains { $0.id == current } ? current : days.last?.id
    }
}

// MARK: - Home section

/// The Home's Memory Lane: the week, then every day down the page, newest
/// first, each with its own digest and what was captured. Scroll past today
/// and yesterday comes next. The week follows the day you are reading, and a
/// tap on a day goes to it.
struct MemoryLaneSection: View {
    let days: [DayDigest]
    var lane: LaneScroll
    var onSeeAll: () -> Void
    var onPick: (DayDigest) -> Void
    /// The week as a row of dates above the days. Glance leaves it out.
    var week = true
    @State private var open: Opened?

    struct Opened: Identifiable {
        let memory: Memory
        let day: String
        var id: Memory.ID { memory.id }
    }

    private func read() { lane.read(days: days, line: lane.edge) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // The title is the way in to every day, like Important above it.
            Button(action: onSeeAll) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("Memories")
                        .font(.lm(.title3, .semibold))
                        .foregroundStyle(LM.ink)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(LM.ink3)
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Memories. View all")

            if week, days.count > 1, let picked = lane.picked(in: days) {
                WeekStrip(days: days, selected: picked) { id in
                    if let day = days.first(where: { $0.id == id }) { onPick(day) }
                }
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY.rounded() } action: { y in
                    lane.stripBottom = y
                    read()
                }
            }

            VStack(alignment: .leading, spacing: 16) {
                ForEach(days.reversed()) { day in
                    LaneDay(day: day) { m in
                        Haptics.soft()
                        open = Opened(memory: m, day: day.date)
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY.rounded() } action: { y in
                        lane.tops[day.id] = y
                        read()
                    }
                }
            }
            // Room for the last day to come all the way up.
            .padding(.bottom, 40)
        }
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY.rounded() } action: { y in
            lane.sectionTop = y
        }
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

/// The week, small. It floats under the page's edge once the week strip has
/// scrolled away, and follows the day you are reading.
struct LaneBar: View {
    static let height: CGFloat = 54
    /// The room kept between the page's edge and the bar.
    static let lift: CGFloat = 10

    let days: [DayDigest]
    let selected: DayDigest.ID?
    var onSelect: (DayDigest) -> Void
    @Namespace private var mark

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days) { d in
                let isOn = d.id == selected
                Button { onSelect(d) } label: {
                    HStack(spacing: 5) {
                        Text(d.weekday)
                            .font(.lm(.footnote, .medium))
                            .foregroundStyle(isOn ? .white.opacity(0.72) : LM.ink3)
                        Text("\(d.dayNumber)")
                            .font(.lm(.subheadline, .semibold))
                            .foregroundStyle(isOn ? .white : LM.ink)
                    }
                    .fixedSize()
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .background {
                        if isOn {
                            LitSurface(kind: .ink, shape: Capsule(), lift: 0.45)
                                .matchedGeometryEffect(id: "day", in: mark)
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(d.date)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(.horizontal, 8)
        .frame(height: Self.height)
        .glassEffect(.regular.tint(.white.opacity(0.72)), in: .capsule)
        .animation(.spring(response: 0.34, dampingFraction: 0.84), value: selected)
    }
}

struct WeekStrip: View {
    let days: [DayDigest]
    let selected: DayDigest.ID
    var onSelect: (DayDigest.ID) -> Void

    private static let page = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days) { d in
                let isOn = d.id == selected
                Button { onSelect(d.id) } label: {
                    VStack(spacing: 6) {
                        // The weekday over the date, the way a calendar page is cut.
                        // The picked day is that page: an ink header, white under it.
                        VStack(spacing: 0) {
                            Text(d.weekday.uppercased())
                                .font(.lm(.caption2, .bold))
                                .tracking(0.5)
                                .foregroundStyle(isOn ? .white : LM.ink3)
                                .frame(maxWidth: .infinity)
                                .frame(height: 21)
                                .background {
                                    if isOn {
                                        Color(white: 0.085)
                                            .overlay(LinearGradient(colors: [.white.opacity(0.18), .clear],
                                                                    startPoint: .top, endPoint: .bottom))
                                    }
                                }
                            Text("\(d.dayNumber)")
                                .font(.lm(.title3, .semibold))
                                .foregroundStyle(LM.ink)
                                .frame(maxWidth: .infinity)
                                .frame(height: 35)
                        }
                        .frame(width: 48)
                        .background(isOn ? Color.white : .clear)
                        .clipShape(Self.page)
                        .overlay(Self.page.strokeBorder(LinearGradient(colors: [.white.opacity(0.32), .black.opacity(0.11)],
                                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1)
                            .opacity(isOn ? 1 : 0))
                        .shadow(color: .black.opacity(isOn ? 0.13 : 0), radius: 8, y: 5)
                        .shadow(color: .black.opacity(isOn ? 0.08 : 0), radius: 1, y: 1)
                        Circle()
                            .fill(isOn ? .clear : LM.ink3)
                            .frame(width: 4, height: 4)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(d.date)
                .accessibilityAddTraits(isOn ? .isSelected : [])
                // The first and last days sit on the page's margins, in line
                // with the cards below; the rest share the room between.
                if d.id != days.last?.id { Spacer(minLength: 0) }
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

struct MemoryRow: View {
    let memory: Memory
    var onOpen: () -> Void
    @Environment(LiveLog.self) private var log

    /// What still needs you from this memory: its flags and what was found in it.
    private var openCount: Int {
        let flags = memory.flags.filter { !log.settled($0) }.count
        let found = memory.captured ? log.found(in: memory.title).filter { !$0.done }.count : 0
        return flags + found
    }

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 12) {
                SceneImage(illo: memory.art)
                    .frame(width: 52, height: 52)
                    .tile(radius: 16)

                VStack(alignment: .leading, spacing: 3) {
                    Text(memory.title)
                        .font(.lm(.headline, .medium))
                        .foregroundStyle(LM.ink)
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        Text(memory.start)
                        Text("·")
                        Text(memory.live ? "Recording" : memory.audio ? memory.lengthLabel : "Notes")
                        if openCount > 0 {
                            Text("·")
                            Text("\(openCount) open").foregroundStyle(LM.ink)
                        }
                    }
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink3)
                    .lineLimit(1)
                }
                Spacer(minLength: 8)
                if !memory.people.isEmpty { AvatarStack(people: log.people(in: memory), size: 24, limit: 3) }
            }
            // The same box a project sits in.
            .padding(12)
            .softCard(radius: 24)
        }
        .buttonStyle(BrinkPressStyle())
        .accessibilityHint("Opens the recording")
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
    @State private var lane = LaneScroll()

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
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
                                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY.rounded() } action: { y in
                                    lane.tops[day.id] = y
                                    lane.read(days: days, line: lane.edge, lead: 120)
                                }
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
                // The week stays put above the days: it follows the day in view,
                // and a tap on a day goes to it.
                .safeAreaInset(edge: .top, spacing: 0) {
                    if days.count > 1, let picked = lane.picked(in: days) {
                        WeekStrip(days: days, selected: picked) { id in
                            Haptics.selection()
                            lane.jumping = true
                            lane.current = id
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.92)) {
                                proxy.scrollTo(id, anchor: .top)
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { lane.jumping = false }
                        }
                        .padding(.horizontal, LM.page)
                        .padding(.top, 4)
                        .padding(.bottom, 8)
                        .background(.white)
                        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY.rounded() } action: { y in
                            lane.edge = y
                        }
                    }
                }
            }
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
