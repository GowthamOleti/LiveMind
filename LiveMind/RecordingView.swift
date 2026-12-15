import SwiftUI

/// One recording: play it back, read who said what, jump to the moments
/// that mattered, and act on what LiveMind flagged.
///
/// Playback is simulated in this prototype: the clock advances while
/// playing, and the waveform, transcript and moments all follow it. Close the
/// page mid-playback and it carries on in the strip at the bottom of the app.
struct RecordingView: View {
    let memory: Memory
    var dayLabel: String = ""
    @Environment(\.dismiss) private var dismiss
    @Environment(LiveLog.self) private var log

    enum Tab: String, CaseIterable { case summary = "Summary", transcript = "Transcript" }

    @Environment(Playback.self) private var playback

    // The player is shared with the strip at the bottom of the app, so the
    // recording carries on there once this page is closed.
    private var mine: Bool { playback.holds(memory) }
    private var time: Double {
        get { mine ? playback.time : 0 }
        nonmutating set { playback.load(memory); playback.time = newValue }
    }
    private var playing: Bool {
        get { mine && playback.playing }
        nonmutating set {
            if newValue { playback.load(memory); playback.play() } else if mine { playback.pause() }
        }
    }
    private var speed: Double {
        get { playback.speed }
        nonmutating set { playback.speed = newValue }
    }
    @State private var tab: Tab = .summary
    @State private var collapsed = false
    /// The found items, opened out under High, Medium and Low priority.
    @State private var showAll = false

    /// What LiveMind found in this capture.
    private var found: [LiveItem] { memory.captured ? log.found(in: memory.title) : [] }

    /// Who is on this memory, with anyone added since.
    private var people: [Person] { log.people(in: memory) }
    /// Who could still be added.
    private var choices: [AddPeople.Choice] {
        People.toAdd(to: memory, with: people, heard: found.map { "\($0.title) \($0.said)" })
    }
    /// Counts up each time the pill opens, to bring it up the page.
    @State private var makeRoom = 0
    /// Counts up each time the faces are tapped, to open the pill for editing.
    @State private var editPeople = 0
    /// The meeting as a document, while its export sheet is up.
    @State private var exporting: DocDraft?

    private let heroHeight: CGFloat = 300
    private let sheetRadius: CGFloat = 32

    private var duration: Double { Double(memory.seconds) }
    private var lines: [Memory.Line] { memory.lines }

    /// The line being spoken right now.
    private var activeLine: Int? {
        lines.lastIndex { Double($0.at) <= time }
    }
    private var activeMoment: Int? {
        memory.moments.lastIndex { Double($0.at) <= time }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    hero
                    content
                        .padding(.horizontal, LM.page)
                        .padding(.top, 28)
                        .padding(.bottom, 32)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.white, in: UnevenRoundedRectangle(
                            topLeadingRadius: sheetRadius, topTrailingRadius: sheetRadius, style: .continuous))
                        .padding(.top, -sheetRadius)
                }
            }
            .scrollIndicators(.hidden)
            .onScrollGeometryChange(for: Bool.self) { geo in
                geo.contentOffset.y + geo.contentInsets.top > heroHeight - 110
            } action: { _, isCollapsed in
                withAnimation(.snappy(duration: 0.25)) { collapsed = isCollapsed }
            }
            .onChange(of: activeLine) { _, i in
                // Follow along in the transcript while it plays.
                guard playing, tab == .transcript, let i else { return }
                withAnimation(.smooth(duration: 0.5)) { proxy.scrollTo("line-\(i)", anchor: .center) }
            }
            .onChange(of: makeRoom) {
                // The pill opens downwards: bring it far enough up the page that all
                // of it shows, and no further, so the title stays above it.
                withAnimation(.smooth(duration: 0.45)) {
                    proxy.scrollTo("add-people", anchor: UnitPoint(x: 0.5, y: 0.57))
                }
            }
            .onChange(of: tab) { _, t in
                // Opening the transcript mid-playback lands on the line being spoken.
                guard t == .transcript, time > 0, let i = activeLine else { return }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(120))
                    withAnimation(.smooth(duration: 0.6)) { proxy.scrollTo("line-\(i)", anchor: .center) }
                }
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(.white)
        .overlay(alignment: .top) { topBar }
        .safeAreaBar(edge: .bottom) { if memory.audio { player } }
        .sensoryFeedback(.selection, trigger: activeMoment)
        .sheet(item: $exporting) { ExportDocSheet(draft: $0) }
    }

    // MARK: Hero

    private var hero: some View {
        GeometryReader { g in
            let pull = max(0, g.frame(in: .scrollView).minY)
            SceneImage(illo: memory.art, anchor: .center)
                .frame(width: g.size.width, height: heroHeight + pull)
                .offset(y: -pull)
                .overlay(alignment: .bottomLeading) {
                    HStack(spacing: 6) {
                        Image(systemName: memory.audio ? "waveform" : "doc.text").font(.lm(.caption, .semibold))
                        Text(memory.audio ? memory.lengthLabel : "Notes only").font(.lm(.footnote, .semibold))
                    }
                    .foregroundStyle(LM.ink)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .glassEffect(.regular.tint(.white.opacity(0.7)), in: .capsule)
                    .padding(.leading, LM.page)
                    .padding(.bottom, sheetRadius + 14)
                }
        }
        .frame(height: heroHeight)
    }

    private var topBar: some View {
        ZStack(alignment: .top) {
            if collapsed {
                VStack(spacing: 0) {
                    Color.white
                    Rectangle().fill(LM.hairline).frame(height: 0.5)
                }
                .frame(height: 76)
                .overlay(alignment: .leading) {
                    Text(memory.title)
                        .font(.lm(.headline))
                        .foregroundStyle(LM.ink)
                        .lineLimit(1)
                        .padding(.leading, LM.page)
                        .padding(.trailing, 130)
                        .padding(.top, 2)
                }
                .transition(.opacity)
            }
            GlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    Spacer()
                    Menu {
                        Button("Export as doc", systemImage: "doc.text") {
                            Haptics.light()
                            exporting = .meeting(memory, day: dayLabel, people: people, found: found)
                        }
                        Button("Share audio", systemImage: "waveform") { Haptics.light() }
                        Button("Delete recording", systemImage: "trash", role: .destructive) { Haptics.light() }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(LM.ink)
                            .frame(width: 44, height: 44)
                    }
                    .glassEffect(.regular.tint(.white.opacity(0.6)).interactive(), in: .circle)
                    .accessibilityLabel("More")

                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(LM.ink)
                            .frame(width: 44, height: 44)
                    }
                    .glassEffect(.regular.tint(.white.opacity(0.6)).interactive(), in: .circle)
                    .accessibilityLabel("Close")
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
        }
    }

    // MARK: Content

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(dayLabel.isEmpty ? "" : dayLabel.uppercased() + " · ")\(memory.start) – \(memory.end)")
                .font(.lm(.caption, .semibold))
                .tracking(0.8)
                .foregroundStyle(LM.ink3)

            Text(memory.title)
                .font(.display(30))
                .tracking(-0.9)
                .foregroundStyle(LM.ink)
                .padding(.top, 8)

            if !memory.people.isEmpty {
                // The faces and the pill move as one: opening the pill brings both
                // up the page, so the faces are in view when they change.
                VStack(alignment: .leading, spacing: 0) {
                    if !people.isEmpty {
                        // Tapping the faces opens the pill on who is here, to take people off.
                        Button {
                            editPeople += 1
                        } label: {
                            HStack(spacing: 10) {
                                // Like AvatarStack, but a face arrives and leaves the kit's way.
                                HStack(spacing: -26 * 0.22) {
                                    ForEach(people) { p in
                                        Avatar(person: p, size: 26)
                                            .transition(.mfBlur(.liveMind, radius: 6, scale: 0.3))
                                    }
                                }
                                Text(withNames)
                                    .font(.lm(.subheadline))
                                    .foregroundStyle(LM.ink2)
                                    .lineLimit(1)
                                    .contentTransition(.opacity)
                            }
                            .padding(.vertical, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(BrinkPressStyle())
                        .padding(.vertical, -6)
                        .padding(.bottom, 12)
                        .transition(.mfBlur(.liveMind, radius: 6, scale: 0.9))
                        .accessibilityLabel(withNames)
                        .accessibilityHint("Edit who is on this")
                    }

                    AddPeople(choices: choices, people: people, editRequests: editPeople,
                              onOpen: { makeRoom += 1 },
                              onAdd: { new in
                                  withAnimation(MFTheme.liveMind.spring(.pop)) { log.add(new, to: memory) }
                              },
                              onRemove: { gone in
                                  withAnimation(MFTheme.liveMind.spring(.snap)) { log.remove(gone, from: memory) }
                              })
                }
                .padding(.top, 12)
                // Above what follows, so the pill's sparks and its open tray are not covered.
                .zIndex(2)
                .id("add-people")
            }

            tabPicker.padding(.top, 24)

            Group {
                switch tab {
                case .summary: summary
                case .transcript: transcript
                }
            }
            .padding(.top, 24)
            .transition(.opacity)
        }
    }

    private var withNames: String {
        let names = people.map { $0.name.components(separatedBy: " ").first ?? $0.name }
        switch names.count {
        case 1: return "With \(names[0])"
        case 2: return "With \(names[0]) and \(names[1])"
        case 3: return "With \(names[0]), \(names[1]) and \(names[2])"
        // Past three the line would not fit beside the faces.
        default: return "With \(names[0]), \(names[1]) and \(names.count - 2) more"
        }
    }

    private var tabPicker: some View {
        HStack(spacing: 4) {
            ForEach(Tab.allCases, id: \.self) { t in
                Button {
                    Haptics.selection()
                    withAnimation(.snappy) { tab = t }
                } label: {
                    Text(t.rawValue)
                        .font(.lm(.subheadline, .semibold))
                        .foregroundStyle(tab == t ? .white : LM.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(PickSurface(on: tab == t, off: .none))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == t ? .isSelected : [])
            }
        }
        .padding(4)
        .well()
    }

    // MARK: Summary

    private var summary: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(memory.summary)
                .font(.lm(.title3, .medium))
                .tracking(-0.3)
                .lineSpacing(3)
                .foregroundStyle(LM.ink)

            if !found.isEmpty { foundSection.padding(.top, 24) }

            if !memory.flags.isEmpty {
                sectionTitle("Flagged for you").padding(.top, 32)
                VStack(spacing: 12) {
                    ForEach(memory.flags, id: \.self) { flag in FlagCard(flag: flag) { ask(about: flag) } }
                }
                .padding(.top, 16)
            }

            if !memory.moments.isEmpty {
                sectionTitle("Key moments").padding(.top, 32)
                VStack(spacing: 0) {
                    ForEach(memory.moments.indices, id: \.self) { i in
                        momentRow(i)
                        if i < memory.moments.count - 1 {
                            Divider().padding(.leading, 76)
                        }
                    }
                }
                .padding(.top, 8)
            }
        }
    }

    /// What LiveMind found in the capture: the top three, then the rest by priority.
    private var foundSection: some View {
        let top = (found.filter { !$0.done }.sorted { $0.priority.rawValue < $1.priority.rawValue } + found.filter(\.done)).prefix(3)
        return VStack(alignment: .leading, spacing: 0) {
            Text("LiveMind found \(found.count == 1 ? "1 thing" : "\(found.count) things")")
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)
                .padding(.bottom, 2)

            if showAll {
                LiveItemList(items: found, onAct: act)
                    .transition(.opacity)
            } else {
                ForEach(Array(top)) { item in
                    LiveItemRow(item: item, onAct: act)
                    if item.id != top.last?.id {
                        Rectangle().fill(LM.hairline).frame(height: 0.5).padding(.leading, 48)
                    }
                }
            }

            if found.count > 3 {
                Button {
                    Haptics.light()
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) { showAll.toggle() }
                } label: {
                    HStack(spacing: 5) {
                        Spacer()
                        Text(showAll ? "Show less" : "See more")
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .bold))
                            .rotationEffect(.degrees(showAll ? 180 : 0))
                    }
                    .font(.lm(.footnote, .semibold))
                    .foregroundStyle(LM.ink)
                    .frame(height: 36)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 16)
        .padding(.bottom, found.count > 3 ? 8 : 6)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.white)
            .shadow(color: .black.opacity(0.08), radius: 20, y: 8))
    }

    /// Close the recording, then do what the item's button says.
    private func act(_ item: LiveItem) {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { log.act(on: item) }
    }

    /// Close the recording and take the flag to Ask.
    private func ask(about flag: Memory.Flag) {
        Haptics.light()
        log.ask = AskRequest(
            question: "Why was “\(flag.title)” flagged?",
            qa: AskQA(answer: "\(flag.detail) It came up in \(memory.title) at \(memory.start).",
                      steps: ["Opening \(memory.title)", "Finding where it came up", "Checking what's still open"],
                      citations: [AskCitation(art: memory.art, title: memory.title, when: "\(dayLabel.isEmpty ? "" : dayLabel + ", ")\(memory.start)")],
                      clip: memory.people.first.map { AskClip(speaker: $0, label: "\(memory.title) · \(memory.start)", seconds: 8) }))
        dismiss()
    }

    private func sectionTitle(_ s: String) -> some View {
        Text(s)
            .font(.lm(.title3, .semibold)).tracking(-0.3)
            .foregroundStyle(LM.ink)
    }

    private func momentRow(_ i: Int) -> some View {
        let m = memory.moments[i]
        let isNow = playing && activeMoment == i
        return Button { seek(to: Double(m.at)) } label: {
            HStack(spacing: 14) {
                Text(clock(Double(m.at)))
                    .font(.lm(.footnote, .semibold))
                    .foregroundStyle(isNow ? .white : LM.ink)
                    .frame(width: 62, height: 30)
                    .background(PickSurface(on: isNow, off: .well))
                Text(m.title)
                    .font(.lm(.body, isNow ? .semibold : .regular))
                    .foregroundStyle(LM.ink)
                Spacer(minLength: 0)
                Image(systemName: isNow ? "speaker.wave.2.fill" : "play.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isNow ? LM.ink : LM.ink3)
                    .symbolEffect(.variableColor.iterative, isActive: isNow)
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Play from \(clock(Double(m.at))), \(m.title)")
    }

    // MARK: Transcript

    private var transcript: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(lines.indices, id: \.self) { i in
                let line = lines[i]
                let isNow = activeLine == i && (playing || time > 0)
                let sameSpeaker = i > 0 && lines[i - 1].speaker == line.speaker
                Button { seek(to: Double(line.at)) } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Group {
                            if sameSpeaker {
                                Color.clear
                            } else if let p = line.speaker {
                                Avatar(person: p, size: 30)
                            } else {
                                Text("You")
                                    .font(.lm(.caption2, .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 30, height: 30)
                                    .lit(.ink, in: Circle(), lift: 0.6)
                            }
                        }
                        .frame(width: 30, height: 30)

                        VStack(alignment: .leading, spacing: 4) {
                            if !sameSpeaker {
                                HStack(spacing: 8) {
                                    Text(line.speaker?.name.components(separatedBy: " ").first ?? "You")
                                        .font(.lm(.subheadline, .semibold))
                                        .foregroundStyle(LM.ink)
                                    Text(clock(Double(line.at)))
                                        .font(.lm(.caption))
                                        .foregroundStyle(LM.ink3)
                                }
                            }
                            Text(line.text)
                                .font(.lm(.body))
                                .lineSpacing(2)
                                .foregroundStyle(isNow || activeLine == nil || !(playing || time > 0) ? LM.ink : LM.ink2)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(isNow ? LM.surface : .clear))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, -10)
                .padding(.top, sameSpeaker || i == 0 ? 0 : 10)
                .id("line-\(i)")
                .animation(.snappy, value: isNow)
                .accessibilityLabel("\(line.speaker?.name ?? "You"), \(clock(Double(line.at))): \(line.text)")
                .accessibilityHint("Plays from here")
            }

            Text("Voices are separated automatically. Tap any line to play from there.")
                .font(.lm(.footnote))
                .foregroundStyle(LM.ink3)
                .padding(.top, 18)
        }
    }

    // MARK: Player

    /// The player: what is playing now, the recording to scrub with its moments
    /// marked, and the controls. It floats over the page on glass.
    private var player: some View {
        VStack(spacing: 10) {
            if time > 0, let i = activeMoment {
                HStack(spacing: 6) {
                    Image(systemName: "waveform")
                        .font(.system(size: 11, weight: .semibold))
                        .symbolEffect(.variableColor.iterative, isActive: playing)
                    Text(memory.moments[i].title)
                        .font(.lm(.footnote, .medium))
                        .lineLimit(1)
                        .contentTransition(.opacity)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(LM.ink2)
                .padding(.horizontal, 4)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            HStack(spacing: 10) {
                Text(clock(time))
                    .frame(width: 44, alignment: .leading)
                    .foregroundStyle(LM.ink)
                    .contentTransition(.numericText())
                Waveform(seed: memory.title.unicodeScalars.reduce(7) { $0 &* 31 &+ Int($1.value) },
                         progress: time / duration,
                         marks: memory.moments.map { Double($0.at) / duration },
                         count: 44) { p in
                    time = p * duration
                }
                .frame(height: 34)
                .accessibilityElement()
                .accessibilityLabel("Playback position")
                .accessibilityValue("\(clock(time)) of \(clock(duration))")
                .accessibilityAdjustableAction { dir in
                    time = dir == .increment ? min(duration, time + 15) : max(0, time - 15)
                }
                Text("-" + clock(duration - time))
                    .frame(width: 50, alignment: .trailing)
                    .foregroundStyle(LM.ink3)
                    .contentTransition(.numericText(countsDown: true))
            }
            .font(.lm(.caption, .medium))
            .padding(.horizontal, 4)

            HStack(spacing: 0) {
                Button {
                    Haptics.selection()
                    speed = speed == 1 ? 1.5 : speed == 1.5 ? 2 : 1
                } label: {
                    Text(speed == 1 ? "1×" : speed == 1.5 ? "1.5×" : "2×")
                        .font(.lm(.footnote, .semibold))
                        .contentTransition(.numericText())
                        .frame(width: 50, height: 34)
                        .background(Capsule().fill(LM.ink.opacity(0.06)))
                }
                .frame(width: 64, alignment: .leading)
                .accessibilityLabel("Playback speed")
                .accessibilityValue(speed == 1 ? "normal" : "\(speed) times")

                Spacer(minLength: 0)

                Button { skip(-15) } label: {
                    Image(systemName: "gobackward.15")
                        .font(.system(size: 20, weight: .medium))
                        .frame(width: 48, height: 48)
                }
                .accessibilityLabel("Back 15 seconds")

                Button {
                    if time >= duration { time = 0 }
                    playing ? Haptics.light() : Haptics.medium()
                    playing.toggle()
                } label: {
                    Image(systemName: playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 54, height: 54)
                        .lit(.ink, in: Circle(), lift: 0.6)
                }
                .buttonStyle(DetailPressStyle())
                .padding(.horizontal, 12)
                .accessibilityLabel(playing ? "Pause" : "Play")

                Button { skip(15) } label: {
                    Image(systemName: "goforward.15")
                        .font(.system(size: 20, weight: .medium))
                        .frame(width: 48, height: 48)
                }
                .accessibilityLabel("Forward 15 seconds")

                Spacer(minLength: 0)

                // Read along: the transcript, at the line being spoken.
                Button {
                    Haptics.selection()
                    withAnimation(.snappy) { tab = tab == .transcript ? .summary : .transcript }
                } label: {
                    Image(systemName: "text.quote")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(tab == .transcript ? .white : LM.ink)
                        .frame(width: 50, height: 34)
                        .background(Capsule().fill(tab == .transcript ? LM.ink : LM.ink.opacity(0.06)))
                }
                .frame(width: 64, alignment: .trailing)
                .accessibilityLabel("Read along")
                .accessibilityAddTraits(tab == .transcript ? .isSelected : [])
            }
            .foregroundStyle(LM.ink)
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .glassEffect(.regular.tint(.white.opacity(0.78)), in: RoundedRectangle(cornerRadius: 34, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
        .animation(.snappy(duration: 0.3), value: activeMoment)
        .animation(.snappy(duration: 0.3), value: time > 0)
    }

    // MARK: Playback

    private func seek(to t: Double) {
        Haptics.soft()
        withAnimation(.snappy) { time = min(duration, max(0, t)) }
        playing = true
    }

    private func skip(_ by: Double) {
        Haptics.light()
        time = min(duration, max(0, time + by))
    }

    private func clock(_ t: Double) -> String {
        let s = Int(t.rounded(.down))
        if s >= 3600 { return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60) }
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

// MARK: - Pieces

/// A recording's shape as bars. Played bars are ink; drag anywhere to scrub.
/// Small ticks under the bars mark the key moments.
struct Waveform: View {
    let seed: Int
    let progress: Double
    var marks: [Double] = []
    /// How many bars. Fewer where there is less room.
    var count = 60
    var onScrub: (Double) -> Void

    /// Speech-like bar heights, stable for a given seed.
    private var heights: [Double] {
        var x = UInt64(truncatingIfNeeded: seed) | 1
        return (0..<count).map { i in
            x = x &* 6364136223846793005 &+ 1442695040888963407
            let r = Double((x >> 33) % 1000) / 1000
            let phrase = 0.55 + 0.45 * sin(Double(i) * 0.37 + Double(seed % 7))
            return 0.14 + 0.86 * r * phrase
        }
    }

    var body: some View {
        GeometryReader { g in
            let gap: CGFloat = 2.5
            let w = max(1, (g.size.width - gap * CGFloat(count - 1)) / CGFloat(count))
            let barArea = max(4, g.size.height - 10)
            let hs = heights
            ZStack(alignment: .topLeading) {
                HStack(alignment: .center, spacing: gap) {
                    ForEach(0..<count, id: \.self) { i in
                        Capsule()
                            .fill(Double(i) / Double(count) < progress ? LM.ink : LM.ink.opacity(0.16))
                            .frame(width: w, height: max(3, barArea * hs[i]))
                    }
                }
                .frame(height: barArea)

                ForEach(marks.indices, id: \.self) { k in
                    Circle()
                        .fill(LM.ink3)
                        .frame(width: 4, height: 4)
                        .position(x: g.size.width * marks[k], y: g.size.height - 2)
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                onScrub(min(1, max(0, v.location.x / g.size.width)))
            })
        }
    }
}

extension Memory {
    /// The transcript, or for memories without one, the notes read as lines.
    var lines: [Line] {
        if !transcript.isEmpty { return transcript }
        let sentences = summary.split(separator: ".").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let voices: [Person?] = people.isEmpty ? [nil] : people.map { Optional($0) } + [nil]
        let step = max(10, seconds / max(1, sentences.count + 1))
        return sentences.enumerated().map { i, s in
            Line(speaker: voices[i % voices.count], at: 4 + i * step, text: s + ".")
        }
    }
}
