import SwiftUI

// MARK: - Item pieces

/// The small square that says what kind of thing was found, with its priority dot.
struct ItemTile: View {
    let item: LiveItem
    var direct = false
    var size: CGFloat = 36
    /// The priority dot in the corner.
    var dot = true

    var body: some View {
        mark
            .opacity(item.done ? 0.45 : 1)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous).fill(LM.surface))
            .overlay(alignment: .topTrailing) {
                if dot, !item.done {
                    Circle()
                        .fill(LM.ink.opacity(item.priority.shade))
                        .frame(width: 8, height: 8)
                        .overlay(Circle().stroke(.white, lineWidth: 1.5))
                        .offset(x: 2, y: -2)
                }
            }
            .accessibilityHidden(true)
    }

    /// Mail and calendar items carry the app they happen in; the rest keep a plain symbol.
    @ViewBuilder private var mark: some View {
        switch item.symbol(direct: direct) {
        case "envelope.fill":
            Image("logo-gmail")
                .resizable()
                .scaledToFit()
                .frame(width: size * 0.56)
        case "calendar":
            GoogleCalendarMark(size: size * 0.62)
        case let symbol:
            Image(systemName: symbol)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(LM.ink)
        }
    }
}

/// The Google Calendar mark: the coloured frame with today's "31" set in type.
struct GoogleCalendarMark: View {
    var size: CGFloat = 22

    var body: some View {
        Image("logo-gcal")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .overlay {
                Text("31")
                    .font(.custom(Geist.family, fixedSize: size * 0.36).weight(.medium))
                    .foregroundStyle(Color(red: 0.102, green: 0.451, blue: 0.910))
            }
    }
}

/// Lets a row ask the list it sits in to scroll it into view.
private struct RevealKey: EnvironmentKey {
    static let defaultValue: (String) -> Void = { _ in }
}

extension EnvironmentValues {
    var reveal: (String) -> Void {
        get { self[RevealKey.self] }
        set { self[RevealKey.self] = newValue }
    }
}

/// How far a row sits in from the edges of the list it scrolls in,
/// so a sideways strip inside the row can run edge to edge.
private struct RowBleedKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    var rowBleed: CGFloat {
        get { self[RowBleedKey.self] }
        set { self[RowBleedKey.self] = newValue }
    }
}

/// An AI app a task can be handed to.
struct HandoffOption: Identifiable, Hashable {
    let id: String
    let name: String
    let tint: Color
    /// Asset name of its mark; nil draws a monogram.
    let logo: String?

    static let all = [
        HandoffOption(id: "chatgpt", name: "ChatGPT", tint: LM.ink, logo: "logo-chatgpt"),
        HandoffOption(id: "claude", name: "Claude", tint: Color(red: 0.851, green: 0.467, blue: 0.341), logo: "logo-claude"),
        HandoffOption(id: "gemini", name: "Gemini", tint: Color(red: 0.259, green: 0.522, blue: 0.957), logo: "logo-gemini"),
        HandoffOption(id: "muse", name: "Muse", tint: Color(red: 0.0, green: 0.39, blue: 0.88), logo: nil)
    ]
}

/// The AI apps as a row of chips you scroll sideways, right where "Do it" was tapped.
/// Tapping one hands the task over.
struct HandoffCarousel: View {
    var opening: HandoffOption?
    /// Where the first chip rests, and the gap after the last one.
    var lead: CGFloat = 0
    var trail: CGFloat = 0
    var onPick: (HandoffOption) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(HandoffOption.all) { option in
                        chip(option) {
                            withAnimation(.snappy) { proxy.scrollTo(option.id, anchor: .center) }
                            onPick(option)
                        }
                    }
                }
                // Room for the chips' shadows inside the clip.
                .padding(.top, 10)
                .padding(.bottom, 22)
                .padding(.leading, lead)
                .padding(.trailing, trail)
            }
            .scrollIndicators(.hidden)
            // Give that room back so the row sits where the chips are.
            .padding(.top, -4)
            .padding(.bottom, -18)
        }
        .accessibilityLabel("Do it with")
    }

    private func chip(_ option: HandoffOption, pick: @escaping () -> Void) -> some View {
        let busy = opening?.id == option.id
        return Button {
            guard opening == nil else { return }
            pick()
        } label: {
            HStack(spacing: 8) {
                mark(option, busy: busy)
                Text(busy ? "Opening \(option.name)" : option.name)
                    .font(.lm(.subheadline, .medium))
                    .foregroundStyle(LM.ink)
                    .contentTransition(.opacity)
            }
        }
        .buttonStyle(SoftPillStyle(height: 40, padding: 14))
        .id(option.id)
        .opacity(opening != nil && !busy ? 0.4 : 1)
    }

    @ViewBuilder private func mark(_ option: HandoffOption, busy: Bool) -> some View {
        ZStack {
            if busy {
                ProgressView().controlSize(.small).tint(LM.ink)
            } else if let logo = option.logo {
                Image(logo)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(option.tint)
                    .frame(width: 18, height: 18)
            } else {
                Text(String(option.name.prefix(1)))
                    .font(.display(11, .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 18, height: 18)
                    .background(Circle().fill(option.tint))
            }
        }
        .frame(width: 20, height: 20)
    }
}

/// One found item in a list: what it is, what was said, what LiveMind can do.
/// Finished items fold to a single line.
struct LiveItemRow: View {
    let item: LiveItem
    var onAct: (LiveItem) -> Void
    var onFile: ((LiveItem) -> Void)? = nil
    @Environment(LiveLog.self) private var log
    /// "Do it" was tapped: the AI apps are showing in the row.
    @State private var choosing = false
    @State private var showingSteps = false
    @State private var opening: HandoffOption?
    @Environment(\.reveal) private var reveal
    @Environment(\.rowBleed) private var bleed

    private var direct: Bool { log.mode == .direct }

    var body: some View {
        Group {
            if item.done { folded } else { open }
        }
        .contentShape(Rectangle())
        .contextMenu {
            Button(item.done ? "Mark as not done" : "Mark as done",
                   systemImage: item.done ? "arrow.uturn.backward" : "checkmark") {
                log.setDone(item.id, !item.done)
            }
            if item.kind == .task, !item.done, let onFile {
                Button("Add to Important", systemImage: "tray.and.arrow.down") { onFile(item) }
            }
            Button("Dismiss", systemImage: "xmark", role: .destructive) { log.dismiss(item.id) }
        }
    }

    private var open: some View {
        VStack(alignment: .leading, spacing: 0) {
        HStack(alignment: .top, spacing: 12) {
            ItemTile(item: item, direct: direct)
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top, spacing: 10) {
                    Text(item.title)
                        .font(.lm(.callout, .medium))
                        .tracking(-0.2)
                        .foregroundStyle(LM.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    button
                }
                Text("“\(item.quote)”")
                    .font(.lm(.footnote))
                    .italic()
                    .foregroundStyle(LM.ink3)
                    .lineLimit(1)
                Text(item.note)
                    .font(.lm(.subheadline))
                    .foregroundStyle(LM.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                if !item.chain.isEmpty {
                    Button("View \(item.chain.count) steps", systemImage: "list.number") {
                        showingSteps = true
                    }
                    .font(.lm(.subheadline, .medium))
                    .buttonStyle(.plain)
                    .padding(.vertical, 6)
                    .sheet(isPresented: $showingSteps) { ChainPage(item: item, log: log) }
                }
                if let source = item.source {
                    Button { onAct(item) } label: {
                        Label(source, systemImage: "link")
                            .font(.lm(.footnote, .medium))
                            .foregroundStyle(LM.ink)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
            }
        }
            if choosing {
                // 48 = the tile and its gap, so the first chip lines up with the text.
                HandoffCarousel(opening: opening, lead: bleed + 48, trail: bleed) { option in
                    Haptics.medium()
                    withAnimation(.snappy) { opening = option }
                    Task {
                        try? await Task.sleep(for: .seconds(1.4))
                        Haptics.success()
                        withAnimation(.snappy) {
                            log.setDone(item.id)
                            choosing = false
                            opening = nil
                        }
                    }
                }
                .padding(.horizontal, -bleed)
                .padding(.top, 6)
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .topLeading)))
            }
        }
        .padding(.vertical, 14)
        .id("row-\(item.id)")
        .onChange(of: choosing) { _, now in
            guard now else { return }
            let id = "row-\(item.id)"
            Task {
                try? await Task.sleep(for: .milliseconds(120))
                reveal(id)
            }
        }
    }

    @ViewBuilder private var button: some View {
        if item.kind == .task, item.newVoice == nil {
            // The AI apps open right here, under the task.
            Button(choosing ? "Cancel" : item.button) {
                guard opening == nil else { return }
                Haptics.light()
                withAnimation(.snappy) { choosing.toggle() }
            }
            .buttonStyle(InkPillStyle(height: 34, wide: false))
            .contentTransition(.opacity)
        } else {
            Button(item.button) { onAct(item) }
                .buttonStyle(SoftPillStyle(height: 34, padding: 14))
        }
    }

    private var folded: some View {
        HStack(spacing: 12) {
            ItemTile(item: item, direct: direct)
            Text(item.title)
                .font(.lm(.subheadline, .medium))
                .foregroundStyle(LM.ink3)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Label("Done", systemImage: "checkmark")
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)
        }
        .padding(.vertical, 10)
    }
}

/// Found items under High, Medium and Low priority. Within a group, work an
/// agent can do for you leads, as on the quick actions, then the newest; finished
/// ones sink to the bottom.
struct LiveItemList: View {
    let items: [LiveItem]
    var onAct: (LiveItem) -> Void
    var onFile: ((LiveItem) -> Void)? = nil

    private func group(_ p: LiveItem.Priority) -> [LiveItem] {
        let mine = items.filter { $0.priority == p }
        let open = Array(mine.filter { !$0.done }.reversed())
        let ordered = open.enumerated()
            .sorted { ($0.element.rank, $0.offset) < ($1.element.rank, $1.offset) }
            .map(\.element)
        return ordered + mine.filter(\.done)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(LiveItem.Priority.allCases, id: \.self) { p in
                let rows = group(p)
                if !rows.isEmpty {
                    header(p, count: rows.count)
                    ForEach(rows) { item in
                        LiveItemRow(item: item, onAct: onAct, onFile: onFile)
                        if item.id != rows.last?.id {
                            Rectangle().fill(LM.hairline).frame(height: 0.5).padding(.leading, 48)
                        }
                    }
                }
            }
        }
    }

    private func header(_ p: LiveItem.Priority, count: Int) -> some View {
        HStack(spacing: 8) {
            Circle().fill(LM.ink.opacity(p.shade)).frame(width: 7, height: 7)
            Text(p.label.uppercased())
                .font(.lm(.caption2, .semibold))
                .tracking(0.9)
            Spacer()
            Text("\(count)")
                .font(.lm(.caption, .medium))
        }
        .foregroundStyle(LM.ink2)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .overlay(alignment: .bottom) { Rectangle().fill(LM.hairline).frame(height: 0.5) }
    }
}

// MARK: - Another device

/// A capture running on another device signed in to the account. Its items are
/// read from the server; this phone's own controls stay as they are.
struct OtherDeviceCard: View {
    var log: LiveLog
    @State private var appeared = Date()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "laptopcomputer")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(LM.ink)
                Text("Capturing on Mac")
                    .font(.lm(.subheadline, .medium))
                    .foregroundStyle(LM.ink)
                Spacer()
                TimelineView(.periodic(from: appeared, by: 1)) { tl in
                    Ticker(LiveLog.time(31 * 60 + 2 + Int(tl.date.timeIntervalSince(appeared))))
                        .font(.lm(.subheadline))
                        .foregroundStyle(LM.ink3)
                }
            }
            .frame(height: 32)

            ForEach(log.mac) { item in
                LiveItemRow(item: item, onAct: { log.act(on: $0) })
            }

            HStack(spacing: 8) {
                Circle().fill(LM.ink).frame(width: 6, height: 6)
                Text("Listening for more · checked \(log.clock)")
                    .font(.lm(.footnote))
                    .foregroundStyle(LM.ink2)
            }
            .padding(.top, 6)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .softCard(radius: LM.heroRadius)
    }
}

// MARK: - After stop

/// A capture that just finished: when it ran, what it was, and a way to share it.
/// Without saved audio the waveform mark is left off.
struct ReadyCard: View {
    let memory: Memory
    var count: Int
    var onOpen: () -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "iphone")
                    .font(.system(size: 12, weight: .medium))
                Text(memory.start == memory.end ? memory.start : "\(memory.start) – \(memory.end)")
                    .font(.lm(.footnote, .medium))
                if memory.audio {
                    Image(systemName: "waveform")
                        .font(.system(size: 12, weight: .medium))
                        .accessibilityLabel("Audio saved")
                } else {
                    Text("· Notes only")
                        .font(.lm(.footnote))
                }
                Spacer()
                ShareLink(item: "\(memory.title)\n\(memory.summary)") {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 32, height: 32)
                        .well(in: Circle(), tone: LM.surface)
                }
                .accessibilityLabel("Share")
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(LM.ink2)
                        .frame(width: 32, height: 32)
                        .well(in: Circle(), tone: LM.surface)
                }
                .buttonStyle(BrinkPressStyle())
                .accessibilityLabel("Dismiss")
            }
            .foregroundStyle(LM.ink2)
            .frame(height: 32)

            Text(memory.title)
                .font(.display(24))
                .tracking(-0.6)
                .foregroundStyle(LM.ink)
                .padding(.top, 14)
            Text(memory.summary)
                .font(.lm(.callout))
                .foregroundStyle(LM.ink2)
                .lineLimit(2)
                .padding(.top, 4)

            Button(action: onOpen) {
                HStack(spacing: 8) {
                    Text("Open summary")
                    if count > 0 {
                        Text(count == 1 ? "1 thing found" : "\(count) things found")
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }
            }
            .buttonStyle(InkPillStyle())
            .padding(.top, 20)
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .softCard(radius: LM.heroRadius)
    }
}
