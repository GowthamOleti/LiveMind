import SwiftUI

// MARK: - Pages

enum AppTab: Hashable {
    case today, memories, people, projects, ask
}

/// What the strip is showing when a capture and a recording are both going.
enum StripMode: String, CaseIterable {
    case capture = "Capture", player = "Player"
}

// MARK: - Dock

/// What sits at the bottom of the screen instead of a tab bar: a plain black
/// strip under the page.
///
/// On one side, a small waveform and two lines of text: what is going on, and
/// the words being heard or where the recording is. On the other, one button:
/// capture, pause or play. Tapping the text opens the card under it, which holds
/// everything else.
struct CaptureDock: View {
    var log: LiveLog
    var playback: Playback
    var showing: StripMode
    /// Open or close the card under the strip.
    var onPanel: () -> Void

    /// Something just found, said in the strip for a moment.
    @State private var announce: String?

    static let controls: CGFloat = 50
    /// The band below the top safe area.
    static let height: CGFloat = 66
    /// Room pages leave at the bottom so content clears the Ask pill.
    static let clearance: CGFloat = AskPill.height + 26
    /// The corners of the page where it meets the band.
    static let cardRadius: CGFloat = 38
    static let chrome = Color.black

    private enum Mode { case idle, capture, player }

    private var mode: Mode {
        if playback.memory != nil, showing == .player || !log.active { return .player }
        return log.active ? .capture : .idle
    }

    private let primary = Color.white
    private let quiet = Color.white.opacity(0.56)
    private let onPrimary = Color.black.opacity(0.92)

    var body: some View {
        HStack(spacing: 14) {
            Button {
                guard mode != .idle else { return }
                Haptics.light()
                onPanel()
            } label: {
                HStack(spacing: 12) {
                    LevelBars(active: moving, bars: 4)
                        .foregroundStyle(moving ? primary : quiet)
                        .frame(width: 18, height: 16)
                    // The state is the small line; what is being said is the one to read.
                    VStack(alignment: .leading, spacing: 2) {
                        title
                            .font(.lm(.footnote, .medium))
                            .foregroundStyle(primary.opacity(0.8))
                            .lineLimit(1)
                        Text(detail)
                            .font(.lm(.callout, noticed ? .medium : .regular))
                            .foregroundStyle(noticed ? primary : quiet)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(mode == .player ? "Player: transcript and controls"
                                : mode == .capture ? "Capture: transcript, found items and controls" : "Nothing capturing")

            main
        }
        .frame(height: Self.controls)
        .padding(.top, 4)
        .padding(.bottom, 12)
        .padding(.leading, 30)
        .padding(.trailing, 26)
        .frame(height: Self.height)
        .contentShape(Rectangle())
        .onChange(of: log.current.count) { old, new in
            guard new > old, let item = log.current.last else { return }
            announce = "Found: \(item.title)"
            Task {
                try? await Task.sleep(for: .seconds(2.8))
                announce = nil
            }
        }
    }

    /// The waveform moves while something is being heard or played.
    private var moving: Bool {
        switch mode {
        case .idle: false
        case .capture: log.capture == .capturing
        case .player: playback.playing
        }
    }

    // The two lines

    @ViewBuilder private var title: some View {
        switch mode {
        case .idle:
            Text("Capture")
        case .capture:
            switch log.capture {
            case .summarizing: Text("Summarizing")
            case .paused: Text("Paused")
            case .interrupted: Text("Interrupted")
            default:
                TimelineView(.periodic(from: .now, by: 1)) { tl in
                    let time = LiveLog.time(log.seconds(at: tl.date))
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("Capturing ·")
                        // Only the figures that roll are held to one width.
                        Rolling(time, size: 13).monospacedDigit()
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Capturing, \(time)")
                }
            }
        case .player:
            Text(playback.memory?.title ?? "")
        }
    }

    private var detail: String {
        switch mode {
        case .idle:
            return "Tap the mic to start"
        case .player:
            return "\(Playback.clock(playback.time)) · \(Playback.clock(playback.duration))"
        case .capture:
            switch log.capture {
            case .paused: return "Tap the mic to carry on"
            case .interrupted: return "Mic is in use elsewhere"
            case .summarizing: return "Almost there"
            default: return notice ?? heard
            }
        }
    }

    /// What LiveMind is doing takes the place of the words for a moment.
    private var notice: String? {
        guard log.capture == .capturing else { return nil }
        return announce ?? log.working.map { "Working on: \($0)" }
    }

    private var noticed: Bool { mode == .capture && notice != nil }

    /// The words being heard, as a caption: a line fills from the left and,
    /// when it is full, the next one starts. Words already shown never move.
    private var heard: String {
        guard !log.heard.isEmpty else { return "Listening…" }
        var line = ""
        for word in log.heard.split(separator: " ") {
            if line.isEmpty {
                line = String(word)
            } else if line.count + 1 + word.count <= 34 {
                line += " " + word
            } else {
                line = String(word)
            }
        }
        return line
    }

    // The one button

    private var main: some View {
        Button {
            switch mode {
            case .idle:
                log.start()
            case .capture:
                switch log.capture {
                case .capturing: Haptics.light(); log.pause()
                case .paused, .interrupted: Haptics.medium(); log.resume()
                default: break
                }
            case .player:
                playback.playing ? Haptics.light() : Haptics.medium()
                playback.toggle()
            }
        } label: {
            ZStack {
                Circle()
                    .stroke(primary.opacity(0.18), lineWidth: 2.5)
                    .padding(1.25)
                if mode == .player {
                    Circle()
                        .trim(from: 0, to: max(0, min(1, playback.progress)))
                        .stroke(primary, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(1.25)
                }
                Group {
                    if mode == .capture, log.capture == .summarizing {
                        ProgressView().controlSize(.small).tint(.black)
                    } else {
                        Image(systemName: symbol)
                            .font(.system(size: 17, weight: .bold))
                    }
                }
                .foregroundStyle(onPrimary)
                .frame(width: 42, height: 42)
                .lit(in: Circle(), lift: 0.6)
            }
            .frame(width: Self.controls, height: Self.controls)
        }
        .buttonStyle(BrinkPressStyle())
        .disabled(mode == .capture && log.capture == .summarizing)
        .accessibilityLabel(label)
    }

    private var symbol: String {
        switch mode {
        case .idle: "mic.fill"
        case .capture: log.capture == .capturing ? "pause.fill" : "mic.fill"
        case .player: playback.playing ? "pause.fill" : "play.fill"
        }
    }

    private var label: String {
        switch mode {
        case .idle: "Capture"
        case .capture: log.capture == .capturing ? "Pause" : "Resume"
        case .player: playback.playing ? "Pause" : "Play"
        }
    }
}

// MARK: - Quick actions

/// The tasks the capture has found, as small cards under the strip: what each
/// is, and one button that does it. They sit in the black band, so the strip
/// and what it just heard read as one object.
///
/// One task fills the width. With more, the newest leads and the next one peeks
/// in from the side, so it is plain there is more to swipe to.
///
/// A task that is several things to do has one more line: its next three steps,
/// in the order they have to happen. Tap it and its page opens, with all of them.
struct QuickActions: View {
    let items: [LiveItem]
    var log: LiveLog
    /// The card in view. The band is as tall as it is.
    @Binding var at: LiveItem.ID?
    var onAct: (LiveItem) -> Void
    /// Tapping the rest of a plain card opens the capture card.
    var onOpen: () -> Void
    /// Tapping a card with steps opens their page.
    var onSteps: (LiveItem) -> Void

    static let height: CGFloat = 70
    /// The gap between the cards and the page.
    static let gap: CGFloat = 12
    private static let side: CGFloat = 12
    /// How much narrower a card is when another follows it.
    private static let peek: CGFloat = 26
    /// A card with steps: one more line of text than a plain one.
    private static let tall: CGFloat = 94
    /// How many steps the line shows.
    static let shown = 3

    static func height(of item: LiveItem) -> CGFloat {
        item.chain.isEmpty ? height : tall
    }

    /// The card the row is showing.
    static func lead(_ items: [LiveItem], at: LiveItem.ID?) -> LiveItem? {
        items.first { $0.id == at } ?? items.first
    }

    /// What the band keeps under the strip for the cards.
    static func room(_ items: [LiveItem], at: LiveItem.ID?) -> CGFloat {
        guard let lead = lead(items, at: at) else { return 0 }
        return height(of: lead) + gap
    }

    var body: some View {
        let tall = Self.room(items, at: at) - Self.gap
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 8) {
                ForEach(items) { item in
                    card(item)
                        // The row's own margins are already out of this width. A card
                        // fills it; with more to swipe to, the next one shows its edge.
                        .containerRelativeFrame(.horizontal) { width, _ in
                            width - (items.count > 1 ? Self.peek : 0)
                        }
                        .transition(.opacity.combined(with: .scale(scale: 0.94)))
                }
            }
            .scrollTargetLayout()
        }
        .scrollPosition(id: $at)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, Self.side, for: .scrollContent)
        .frame(height: tall, alignment: .top)
        .frame(height: tall + Self.gap, alignment: .top)
        .animation(.spring(response: 0.45, dampingFraction: 0.86), value: items.map(\.id))
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: at)
        // The newest still leads: a card that arrives at the front comes into view.
        .onChange(of: items.first?.id) { _, first in at = first }
    }

    @ViewBuilder private func card(_ item: LiveItem) -> some View {
        if item.chain.isEmpty { plain(item) } else { chained(item) }
    }

    // One thing to do

    private func plain(_ item: LiveItem) -> some View {
        HStack(spacing: 10) {
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    ItemTile(item: item, size: 38, dot: false)
                    VStack(alignment: .leading, spacing: 2) {
                        tagLine(item, text: item.tag)
                        title(item, lines: 2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Just heard, \(item.tag.lowercased()): \(item.title)")
            .accessibilityHint("Opens the capture")

            Button { onAct(item) } label: { pill(item.button) }
                .buttonStyle(BrinkPressStyle())
        }
        .padding(.horizontal, 11)
        .frame(height: Self.height)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white.opacity(0.13)))
    }

    // Several, in order

    /// The same card with one more line under the title: the next three steps,
    /// as words, each leading to the next. Everything stays centred on the row.
    private func chained(_ item: LiveItem) -> some View {
        let count = item.chain.count
        let ticks = log.stepsDone[item.id] ?? []
        let done = min(ticks.count, count)
        let running = log.chainRunning == item.id
        let now = running ? log.stepNow[item.id] : nil
        let finished = done >= count
        let state = finished ? "Done" : running ? "Step \(now ?? done + 1) of \(count)"
            : done > 0 ? "\(done) of \(count) done" : "\(item.tag) · \(count) steps"

        return HStack(spacing: 10) {
            Button { Haptics.light(); onSteps(item) } label: {
                HStack(spacing: 12) {
                    ItemTile(item: item, size: 38, dot: false)
                    VStack(alignment: .leading, spacing: 2) {
                        tagLine(item, text: state)
                        title(item, lines: 2)
                        stepLine(item, ticks: ticks, now: now)
                            .padding(.top, 2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Just heard, \(state.lowercased()): \(item.title). "
                                + item.chain.map(\.title).joined(separator: ", then "))
            .accessibilityHint("Opens every step")

            Button {
                // Its page comes up, so every step is in view as it is done.
                onSteps(item)
                log.runChain(item)
            } label: {
                pill(finished ? "Done" : running ? "Doing" : item.button)
                    .opacity(running && !finished ? 0.55 : 1)
            }
            .buttonStyle(BrinkPressStyle())
            .disabled(running || finished)
        }
        .padding(.horizontal, 11)
        .frame(height: Self.tall)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white.opacity(0.13)))
    }

    /// Do this, then this, then this: three steps on one quiet line. It moves on
    /// with the work, so the step being done is always on it.
    private func stepLine(_ item: LiveItem, ticks: Set<Int>, now: Int?) -> some View {
        let count = item.chain.count
        // The first one still to do stays on the line, with the one before it.
        let lead = item.chain.firstIndex { !ticks.contains($0.id) } ?? count
        let first = max(0, min(lead - 1, count - Self.shown))
        let steps = Array(item.chain[first..<min(first + Self.shown, count)])
        let more = count - (first + steps.count)

        return HStack(spacing: 5) {
            ForEach(steps) { step in
                if step.id != steps.first?.id {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(.white.opacity(0.32))
                }
                Text(step.short)
                    .foregroundStyle(.white.opacity(ticks.contains(step.id) ? 0.36 : now == step.id ? 1 : 0.62))
            }
            if more > 0 {
                Text("+\(more)")
                    .foregroundStyle(.white.opacity(0.36))
                    .padding(.leading, 2)
            }
        }
        .font(.lm(.caption, .medium))
        .lineLimit(1)
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: first)
        .animation(.easeOut(duration: 0.25), value: ticks)
    }

    // Shared

    private func tagLine(_ item: LiveItem, text: String) -> some View {
        // Priority the way the rest of the app shows it: a dot whose
        // weight is the priority, here with the word beside it.
        HStack(spacing: 5) {
            if item.newVoice != nil {
                // Not a priority: someone new in the room.
                Image(systemName: "waveform")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
            } else {
                // A word of yours is always wanted, so its dot is full.
                Circle()
                    .fill(.white.opacity(item.trigger != nil ? 1 : max(0.3, item.priority.shade)))
                    .frame(width: 6, height: 6)
            }
            Text(text)
                .font(.lm(.caption, .medium))
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(1)
                .contentTransition(.numericText())
        }
    }

    private func title(_ item: LiveItem, lines: Int) -> some View {
        Text(item.title)
            .font(.lm(.subheadline, .medium))
            .tracking(-0.2)
            .foregroundStyle(.white)
            .lineLimit(lines)
            .multilineTextAlignment(.leading)
    }

    private func pill(_ text: String) -> some View {
        Text(text)
            .font(.lm(.subheadline, .semibold))
            .foregroundStyle(.white)
            .contentTransition(.opacity)
            .padding(.horizontal, 16)
            .frame(height: 38)
            // Gray, so the pause button stays the only white thing in the band.
            .background(Capsule().fill(Color(white: 0.26)))
    }
}

/// The mark on a step: its number, a turning arc while it is being done, a tick
/// after. White on the black band, ink on a page.
struct ChainMarker: View {
    let number: Int
    let finished: Bool
    let current: Bool
    var size: CGFloat = 16
    var ink: Color = .white
    var onInk: Color = .black
    @State private var turn = false

    var body: some View {
        ZStack {
            if finished {
                Circle().fill(ink)
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.5, weight: .heavy))
                    .foregroundStyle(onInk)
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
            } else if current {
                Circle().stroke(ink.opacity(0.2), lineWidth: 1.5)
                Circle()
                    .trim(from: 0.08, to: 0.62)
                    .stroke(ink, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    .rotationEffect(.degrees(turn ? 360 : 0))
                    .animation(.linear(duration: 0.8).repeatForever(autoreverses: false), value: turn)
                    .onAppear { turn = true }
                    .onDisappear { turn = false }
            } else {
                Circle().stroke(ink.opacity(0.3), lineWidth: 1.5)
                Text("\(number)")
                    .font(.display(size * 0.6, .semibold))
                    .foregroundStyle(ink.opacity(0.75))
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Ask

/// Ask, floating at the bottom: tap it, or pull it up.
struct AskPill: View {
    var action: () -> Void

    static let height: CGFloat = 52
    /// How far its centre sits above the bottom safe area.
    static let centre: CGFloat = 6 + height / 2

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "sparkle")
                    .font(.system(size: 15, weight: .semibold))
                Text("Ask")
                    .font(.lm(.callout, .medium))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 26)
            .frame(height: Self.height)
            // The one black thing in the bar: lit from inside its edge, so it
            // reads as a solid button between the two glass ones.
            .background(
                Capsule()
                    .fill(Color.black
                        .shadow(.inner(color: .white.opacity(0.55), radius: 5, x: 0, y: 2))
                        .shadow(.inner(color: .white.opacity(0.22), radius: 1.5, x: 0, y: -1)))
                    .shadow(color: .black.opacity(0.22), radius: 14, y: 8)
            )
            .contentShape(Capsule())
        }
        .buttonStyle(BrinkPressStyle())
        .accessibilityLabel("Ask anything")
        .accessibilityHint("Or pull it up")
    }
}

/// One or two icon buttons in a glass shape the height of the Ask pill, for the
/// bar at the bottom.
struct BarButtons: View {
    let items: [(symbol: String, label: String, action: () -> Void)]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.label) { item in
                Button(action: item.action) {
                    Image(systemName: item.symbol)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(LM.ink)
                        .frame(width: items.count == 1 ? AskPill.height : 48, height: AskPill.height)
                        .contentShape(Rectangle())
                }
                .buttonStyle(BrinkPressStyle())
                .accessibilityLabel(item.label)
            }
        }
        .padding(.horizontal, items.count == 1 ? 0 : 4)
        .glassEffect(.regular.tint(.white.opacity(0.7)).interactive(), in: .capsule)
    }
}

// MARK: - Strip panel

/// What opens above the strip when it is tapped.
///
/// For a capture: the transcript as it is heard, what has been found, and the
/// controls. For a recording: its transcript following along, and the player.
struct StripPanel: View {
    var log: LiveLog
    var playback: Playback
    @Binding var showing: StripMode
    var onFile: (LiveItem) -> Void
    var onClose: () -> Void

    enum Pane: String, CaseIterable { case transcript = "Transcript", found = "Found" }
    @State private var pane: Pane = .transcript

    private var both: Bool { log.active && playback.memory != nil }
    private var player: Bool { playback.memory != nil && (showing == .player || !log.active) }
    private var open: Int { log.current.filter { !$0.done }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if both {
                // The quieter of the two switches: which thing the strip is, not what it shows.
                Segments(options: StripMode.allCases.map(\.rawValue), selected: showing.rawValue, quiet: true) { name in
                    if let m = StripMode(rawValue: name) { showing = m }
                }
                .frame(width: 190)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 14)
            }
            if player { playerBody } else { captureBody }
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(.white)
                .shadow(color: .black.opacity(0.16), radius: 34, y: 14)
        )
    }

    private func header(_ title: String, end: (symbol: String, label: String) = ("xmark", "Close the player"),
                        onEnd: (() -> Void)? = nil, @ViewBuilder sub: () -> some View) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.display(22))
                    .tracking(-0.5)
                    .foregroundStyle(LM.ink)
                    .lineLimit(1)
                sub()
                    .font(.lm(.footnote))
                    .foregroundStyle(LM.ink2)
            }
            Spacer(minLength: 0)
            if let onEnd {
                Button {
                    Haptics.light()
                    onEnd()
                } label: {
                    Image(systemName: end.symbol)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 36, height: 36)
                        .well(in: Circle(), tone: LM.surface)
                }
                .buttonStyle(BrinkPressStyle())
                .accessibilityLabel(end.label)
            }
            Button {
                Haptics.light()
                onClose()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(LM.ink)
                    .frame(width: 36, height: 36)
                    .well(in: Circle(), tone: LM.surface)
            }
            .buttonStyle(BrinkPressStyle())
            .accessibilityLabel("Close")
        }
    }

    // Capture

    private var captureBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Pause is on the strip; ending the capture is the one thing kept here.
            header(log.session?.title ?? "Capture", end: ("stop.fill", "Stop capturing"),
                   onEnd: { onClose(); withAnimation(.snappy) { log.stop() } }) {
                TimelineView(.periodic(from: .now, by: 1)) { tl in
                    let time = LiveLog.time(log.seconds(at: tl.date))
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("\(state) ·")
                        Rolling(time, size: 13).monospacedDigit()
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(state), \(time)")
                }
            }

            Segments(options: Pane.allCases.map(\.rawValue), selected: pane.rawValue,
                     badge: [Pane.found.rawValue: open]) { name in
                if let p = Pane(rawValue: name) { pane = p }
            }
            .padding(.top, 16)

            Group {
                switch pane {
                case .transcript: liveTranscript
                case .found: found
                }
            }
            .frame(height: 248)
            .padding(.top, 6)

        }
    }

    private var state: String {
        switch log.capture {
        case .paused: "Paused"
        case .interrupted: "Mic is in use elsewhere"
        case .summarizing: "Summarizing"
        default: "Capturing"
        }
    }

    /// Every line so far, then the one being spoken. It stays pinned to the newest words.
    private var liveTranscript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(Array(log.transcript.enumerated()), id: \.offset) { _, line in
                        TranscriptLine(speaker: line.speaker, time: LiveLog.time(line.at), text: line.text)
                    }
                    if log.capture == .capturing {
                        if let topic = log.working {
                            HStack(spacing: 8) {
                                ProgressView().controlSize(.mini).tint(LM.ink2)
                                Text("Working on: \(topic)")
                            }
                            .font(.lm(.footnote, .medium))
                            .foregroundStyle(LM.ink2)
                        } else if spoken.isEmpty {
                            Label("Listening…", systemImage: "waveform")
                                .font(.lm(.footnote, .medium))
                                .foregroundStyle(LM.ink3)
                        } else {
                            TranscriptLine(speaker: log.speaker, time: "Now", text: spoken, live: true)
                        }
                    }
                    Color.clear.frame(height: 1).id("end")
                }
                .padding(.top, 14)
                .padding(.bottom, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            .softTop()
            .defaultScrollAnchor(.bottom)
            .onChange(of: log.heard) { proxy.scrollTo("end", anchor: .bottom) }
            .onChange(of: log.transcript.count) {
                withAnimation(.smooth(duration: 0.35)) { proxy.scrollTo("end", anchor: .bottom) }
            }
        }
    }

    /// The words being heard, until they have landed in the transcript as a line of their own.
    private var spoken: String {
        let heard = log.heard
        guard !heard.isEmpty else { return "" }
        return log.transcript.contains { heard.contains($0.text) } ? "" : heard
    }

    private var found: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if log.current.isEmpty {
                    Text("Nothing found yet. Tasks, flags and insights land here as they come up.")
                        .font(.lm(.subheadline))
                        .foregroundStyle(LM.ink2)
                        .padding(.top, 18)
                } else {
                    LiveItemList(items: log.current,
                                 onAct: { item in onClose(); log.act(on: item) },
                                 onFile: onFile)
                }
            }
            .padding(.bottom, 10)
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollIndicators(.hidden)
        .softTop(12)
        // Out to the card's edges, so a strip in a row can scroll edge to edge.
        .padding(.horizontal, -18)
        .environment(\.rowBleed, 18)
        .environment(\.reveal) { id in
            withAnimation(.snappy) { proxy.scrollTo(id, anchor: .center) }
        }
        }
    }

    // Player

    @ViewBuilder private var playerBody: some View {
        if let memory = playback.memory {
            VStack(alignment: .leading, spacing: 0) {
                header(memory.title, onEnd: {
                    onClose()
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.84)) { playback.close() }
                }) {
                    Text(memory.start == memory.end ? "Recording · \(memory.start)" : "Recording · \(memory.start) – \(memory.end)")
                }

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            ForEach(Array(playback.lines.enumerated()), id: \.offset) { i, line in
                                Button {
                                    Haptics.soft()
                                    playback.seek(to: Double(line.at))
                                    playback.play()
                                } label: {
                                    TranscriptLine(speaker: line.speaker, time: LiveLog.time(line.at), text: line.text)
                                        .opacity(playback.activeLine == i ? 1 : 0.4)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .id(i)
                                .accessibilityHint("Plays from here")
                            }
                        }
                        .padding(.top, 14)
                        .padding(.bottom, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .animation(.easeInOut(duration: 0.25), value: playback.activeLine)
                    }
                    .scrollIndicators(.hidden)
                    .softTop()
                    .onChange(of: playback.activeLine) { _, i in
                        guard let i else { return }
                        withAnimation(.smooth(duration: 0.5)) { proxy.scrollTo(i, anchor: .center) }
                    }
                    .onAppear {
                        if let i = playback.activeLine { proxy.scrollTo(i, anchor: .center) }
                    }
                }
                .frame(height: 230)
                .padding(.top, 6)

                Rectangle().fill(LM.hairline).frame(height: 0.5)

                scrubber.padding(.top, 18)

                HStack(spacing: 0) {
                    Button { Haptics.light(); playback.skip(-15) } label: {
                        Image(systemName: "gobackward.15").font(.system(size: 22, weight: .medium))
                            .foregroundStyle(LM.ink).frame(width: 52, height: 52)
                    }
                    .accessibilityLabel("Back 15 seconds")
                    Spacer()
                    Button {
                        playback.playing ? Haptics.light() : Haptics.medium()
                        playback.toggle()
                    } label: {
                        Image(systemName: playback.playing ? "pause.fill" : "play.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 58, height: 58)
                            .lit(.ink, in: Circle(), lift: 0.6)
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(BrinkPressStyle())
                    .accessibilityLabel(playback.playing ? "Pause" : "Play")
                    Spacer()
                    Button { Haptics.light(); playback.skip(15) } label: {
                        Image(systemName: "goforward.15").font(.system(size: 22, weight: .medium))
                            .foregroundStyle(LM.ink).frame(width: 52, height: 52)
                    }
                    .accessibilityLabel("Forward 15 seconds")
                }
                .padding(.horizontal, 44)
                .padding(.top, 10)
                .overlay(alignment: .trailing) {
                    Button { Haptics.selection(); playback.nextSpeed() } label: {
                        Text(playback.speedLabel)
                            .font(.lm(.footnote, .semibold))
                            .foregroundStyle(LM.ink)
                            .frame(width: 46, height: 32)
                            .well(tone: LM.surface)
                    }
                    .buttonStyle(BrinkPressStyle())
                    .padding(.top, 10)
                    .accessibilityLabel("Playback speed")
                    .accessibilityValue(playback.speedLabel)
                }
            }
        }
    }

    private var scrubber: some View {
        VStack(spacing: 8) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(LM.fill)
                    Capsule().fill(LM.ink).frame(width: max(6, g.size.width * playback.progress))
                }
                .contentShape(Rectangle().inset(by: -14))
                .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                    playback.seek(to: Double(max(0, min(1, v.location.x / max(g.size.width, 1)))) * playback.duration)
                })
            }
            .frame(height: 6)
            .accessibilityElement()
            .accessibilityLabel("Position")
            .accessibilityValue("\(Playback.clock(playback.time)) of \(Playback.clock(playback.duration))")
            .accessibilityAdjustableAction { dir in playback.skip(dir == .increment ? 15 : -15) }

            HStack {
                Text(Playback.clock(playback.time))
                Spacer()
                Text("-" + Playback.clock(playback.duration - playback.time))
            }
            .font(.lm(.caption, .medium))
            .foregroundStyle(LM.ink2)
        }
    }
}

/// A soft track with one black pill on the chosen option.
struct Segments: View {
    let options: [String]
    let selected: String
    var badge: [String: Int] = [:]
    /// A smaller track with a white pill, for a switch that should not compete with the main one.
    var quiet = false
    var onPick: (String) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { name in
                let on = name == selected
                Button {
                    Haptics.selection()
                    withAnimation(.snappy) { onPick(name) }
                } label: {
                    HStack(spacing: 6) {
                        Text(name)
                        if let n = badge[name], n > 0 {
                            Text("\(n)")
                                .foregroundStyle(on ? .white.opacity(0.6) : LM.ink3)
                                .contentTransition(.numericText())
                        }
                    }
                    .font(.lm(quiet ? .footnote : .subheadline, .medium))
                    .foregroundStyle(quiet ? (on ? LM.ink : LM.ink2) : (on ? .white : LM.ink))
                    .frame(maxWidth: .infinity)
                    .frame(height: quiet ? 28 : 38)
                    .background {
                        if quiet {
                            Capsule().fill(on ? .white : .clear)
                                .shadow(color: .black.opacity(on ? 0.10 : 0), radius: 4, y: 1)
                        } else {
                            PickSurface(on: on, off: .none)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(quiet ? 3 : 4)
        .background(Capsule().fill(quiet ? LM.fill : LM.surface))
    }
}

extension View {
    /// Lines scrolling up dissolve under what sits above them, not cut off.
    func softTop(_ height: CGFloat = 18) -> some View {
        mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: height)
                Color.black
            }
        }
    }
}

/// One line of a transcript: who, when, what.
struct TranscriptLine: View {
    let speaker: Person?
    let time: String
    let text: String
    /// Still being spoken.
    var live = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let speaker {
                Avatar(person: speaker, size: 30)
            } else {
                Text("G")
                    .font(.lm(.footnote, .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .lit(.ink, in: Circle(), lift: 0.6)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(speaker?.name.components(separatedBy: " ").first ?? "You")
                        .font(.lm(.footnote, .semibold))
                        .foregroundStyle(LM.ink)
                    if live {
                        LevelBars(active: true, bars: 3)
                            .foregroundStyle(LM.ink2)
                            .frame(width: 12, height: 10)
                    }
                    Text(time)
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink3)
                }
                Text(text)
                    .font(.lm(.callout))
                    .foregroundStyle(live ? LM.ink2 : LM.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Add text

/// Type a thought into the capture. It lands in the transcript as your note.
struct AddTextSheet: View {
    var log: LiveLog
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            TextField("", text: $text, prompt: Text("Write your thoughts here").foregroundStyle(LM.ink3), axis: .vertical)
                .font(.lm(.title3, .regular))
                .foregroundStyle(LM.ink)
                .focused($focused)
                .padding(.horizontal, LM.page)
                .padding(.top, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(.white)
                .navigationTitle("Add text")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cancel") { dismiss() }.font(.lm(.subheadline))
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Save") {
                            let note = text.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !note.isEmpty {
                                log.addNote(note)
                                Haptics.success()
                            }
                            dismiss()
                        }
                        .font(.lm(.subheadline, .semibold))
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .onAppear { focused = true }
        }
        .tint(LM.ink)
        .presentationDetents([.medium])
    }
}

// MARK: - Do it with

/// Deep link mode: pick the AI app that gets the task. It opens with the
/// prompt already written, and the item is marked done.
struct DoItWithSheet: View {
    let item: LiveItem
    var log: LiveLog
    @Environment(\.dismiss) private var dismiss
    @State private var opening: Agent?
    @State private var copied = false

    /// The AI apps a task can be opened in. LiveMind itself is not one: this is
    /// the mode that sends the task out.
    private let agents = Agents.all.filter { $0.id != "livemind" }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 36, height: 36)
                        .well(in: Circle(), tone: LM.surface)
                }
                .buttonStyle(BrinkPressStyle())
                .accessibilityLabel("Close")
                Spacer()
                Text("Do it with")
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink2)
                Spacer()
                Color.clear.frame(width: 36, height: 36)
            }

            Text(item.title)
                .font(.display(24))
                .tracking(-0.6)
                .foregroundStyle(LM.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 18)

            AgentRow(agents: agents, busy: opening?.id) { agent in open(agent) }
                .padding(.top, 20)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("The prompt it opens with")
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink2)
                    Spacer()
                    Button {
                        UIPasteboard.general.string = item.prompt
                        Haptics.light()
                        withAnimation(.snappy) { copied = true }
                    } label: {
                        Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                            .font(.lm(.footnote, .medium))
                            .foregroundStyle(LM.ink)
                            .contentTransition(.opacity)
                    }
                    .buttonStyle(.plain)
                }
                Text(item.prompt)
                    .font(.lm(.subheadline))
                    .foregroundStyle(LM.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LM.surface))
            .padding(.top, 14)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 20)
        .background(.white)
        .presentationDetents([.height(470)])
        .presentationCornerRadius(40)
        .interactiveDismissDisabled(opening != nil)
    }

    private func open(_ agent: Agent) {
        guard opening == nil else { return }
        Haptics.medium()
        withAnimation(.snappy) { opening = agent }
        Task {
            try? await Task.sleep(for: .seconds(1.4))
            log.setDone(item.id)
            Haptics.success()
            dismiss()
        }
    }
}
