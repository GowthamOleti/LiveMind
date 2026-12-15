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

/// Starts a capture or opens the controls for a running session.
struct CaptureDock: View {
    var log: LiveLog
    var playback: Playback
    var showing: StripMode
    var onPanel: () -> Void

    static let diameter = AskPill.height
    static let gap: CGFloat = 12
    static let clearance: CGFloat = AskPill.height + 26
    static let cardRadius: CGFloat = 38

    private var player: Bool { playback.memory != nil && (showing == .player || !log.active) }
    private var busy: Bool { !player && log.capture == .summarizing }
    private var label: String {
        if player { return "Playback controls" }
        if busy { return "Summarizing capture" }
        if !log.active { return "Start capture" }
        return log.capture == .capturing ? "Recording, open capture controls" : "Paused, open capture controls"
    }

    var body: some View {
        Button {
            if player || log.active {
                Haptics.light()
                onPanel()
            } else {
                log.start()
            }
        } label: {
            Group {
                if busy {
                    ProgressView().tint(LM.ink)
                } else if player {
                    Image(systemName: playback.playing ? "speaker.wave.2.fill" : "play.fill")
                } else if log.capture == .capturing {
                    LevelBars(active: true, bars: 5)
                        .frame(width: 22, height: 20)
                        .foregroundStyle(Color.red)
                } else {
                    Image(systemName: log.active ? "pause.fill" : "mic.fill")
                }
            }
            .font(.system(size: 21, weight: .semibold))
            .foregroundStyle(LM.ink)
            .frame(width: Self.diameter, height: Self.diameter)
            .background(.white, in: Circle())
            .shadow(color: .black.opacity(0.10), radius: 9, y: 3)
            .contentShape(Circle())
        }
        .buttonStyle(BrinkPressStyle())
        .disabled(busy)
        .accessibilityLabel(label)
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

    static let height: CGFloat = 56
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
            .frame(maxWidth: .infinity)
            .frame(height: Self.height)
            .background {
                Capsule().fill(Color.black
                    .shadow(.inner(color: .white.opacity(0.5), radius: 6, x: 0, y: 2))
                    .shadow(.inner(color: .white.opacity(0.2), radius: 1.5, x: 0, y: -1)))
            }
            .shadow(color: .black.opacity(0.14), radius: 9, y: 4)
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
            if !player {
                let recording = log.capture == .capturing
                Button {
                    Haptics.light()
                    if recording { log.pause() } else { log.resume() }
                } label: {
                    Image(systemName: recording ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 40, height: 40)
                        .well(in: Circle(), tone: LM.surface)
                }
                .buttonStyle(BrinkPressStyle())
                .accessibilityLabel(recording ? "Pause capture" : "Resume capture")
            }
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
        .presentationBackground(Color.white)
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
        .presentationBackground(Color.white)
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
