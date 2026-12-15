import SwiftUI

// MARK: - Listen

/// "Listen", and the player it turns into. Tapped, the pill grows across the
/// row and plays a snippet of the recording: a waveform to scrub, the time
/// left, and a way to put it away. Playback is the app's one player, so only
/// one of these is ever open.
struct ListenPill: View {
    let memory: Memory
    /// Where in the recording the snippet starts.
    var from: Double = 0
    /// The pill is open as a player. Its row gives it the room.
    @Binding var open: Bool

    @Environment(Playback.self) private var playback

    private static let length: Double = 30

    private var live: Bool { open && playback.holds(memory) }
    private var playing: Bool { live && playback.playing }
    private var start: Double { min(from, max(0, Double(memory.seconds) - Self.length)) }
    private var end: Double { min(Double(memory.seconds), start + Self.length) }
    private var progress: Double { live ? min(1, max(0, (playback.time - start) / max(1, end - start))) : 0 }
    private var left: Double { max(0, end - (live ? max(start, playback.time) : start)) }

    private var seed: Int { memory.title.unicodeScalars.reduce(7) { $0 &* 31 &+ Int($1.value) } }

    var body: some View {
        HStack(spacing: live ? 10 : 6) {
            Button(action: toggle) {
                Image(systemName: playing ? "pause.fill" : "play.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(live ? .white : LM.ink)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: live ? 30 : 14, height: live ? 30 : 20)
                    .background(Circle().fill(LM.ink).opacity(live ? 1 : 0))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(playing ? "Pause" : "Play")

            if live {
                MiniWave(seed: seed, progress: progress) { p in
                    playback.seek(to: start + p * (end - start))
                }
                .frame(height: 22)
                .transition(.opacity.combined(with: .scale(scale: 0.6, anchor: .leading)))

                Text(Playback.clock(left))
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink2)
                    .contentTransition(.numericText(countsDown: true))
                    .transition(.opacity)

                Button(action: shut) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(LM.ink2)
                        .frame(width: 26, height: 26)
                        .well(in: Circle(), tone: LM.surface)
                }
                .buttonStyle(.plain)
                .transition(.opacity.combined(with: .scale(scale: 0.5)))
                .accessibilityLabel("Close the player")
            } else {
                Text("Listen")
                    .font(.lm(.subheadline, .medium))
                    .foregroundStyle(LM.ink)
                    .fixedSize()
                    .transition(.opacity)
            }
        }
        .padding(.leading, live ? 5 : 16)
        .padding(.trailing, live ? 7 : 16)
        .frame(height: 40)
        .frame(maxWidth: live ? .infinity : nil)
        .background(
            Capsule().fill(.white)
                .shadow(color: .black.opacity(0.10), radius: 10, y: 5)
                .shadow(color: .black.opacity(0.04), radius: 1, y: 1)
        )
        .contentShape(Capsule())
        .onTapGesture { if !live { toggle() } }
        .onChange(of: playback.time) { _, time in
            // The snippet ends: stop, and wind back to where it began.
            guard live, time >= end else { return }
            playback.pause()
            playback.seek(to: start)
        }
        .onChange(of: playback.holds(memory)) { _, mine in
            // Another recording took the player.
            if !mine, open { withAnimation(Self.spring) { open = false } }
        }
        .sensoryFeedback(.selection, trigger: playing)
        .accessibilityElement(children: .contain)
    }

    private static let spring = Animation.spring(response: 0.42, dampingFraction: 0.82)

    private func toggle() {
        if live {
            playback.toggle()
            return
        }
        Haptics.medium()
        playback.load(memory)
        playback.seek(to: start)
        playback.play()
        withAnimation(Self.spring) { open = true }
    }

    private func shut() {
        Haptics.soft()
        if playback.holds(memory) { playback.close() }
        withAnimation(Self.spring) { open = false }
    }
}

/// A short stretch of a recording as bars. Played bars are ink; drag to scrub.
struct MiniWave: View {
    let seed: Int
    let progress: Double
    var onScrub: (Double) -> Void

    private static let count = 30

    private var heights: [Double] {
        var x = UInt64(truncatingIfNeeded: seed) | 1
        return (0..<Self.count).map { i in
            x = x &* 6364136223846793005 &+ 1442695040888963407
            let r = Double((x >> 33) % 1000) / 1000
            let phrase = 0.5 + 0.5 * sin(Double(i) * 0.55 + Double(seed % 5))
            return 0.26 + 0.74 * (0.3 + 0.7 * r) * phrase
        }
    }

    var body: some View {
        GeometryReader { g in
            let gap: CGFloat = 2.5
            let w = max(1.5, (g.size.width - gap * CGFloat(Self.count - 1)) / CGFloat(Self.count))
            let hs = heights
            HStack(alignment: .center, spacing: gap) {
                ForEach(0..<Self.count, id: \.self) { i in
                    Capsule()
                        .fill(LM.ink.opacity(Double(i) / Double(Self.count) < progress ? 1 : 0.18))
                        .frame(width: w, height: max(3, g.size.height * hs[i]))
                }
            }
            .frame(width: g.size.width, height: g.size.height)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                onScrub(min(1, max(0, v.location.x / max(1, g.size.width))))
            })
            .animation(.linear(duration: 0.1), value: progress)
        }
        .accessibilityLabel("Playback position")
    }
}

// MARK: - What a conversation left to do

/// Something a conversation left to do, small enough to act on where it is read.
struct ChapterAction: Identifiable {
    let title: String
    let note: String
    /// What the button says: "Add to calendar", "Prepare for it", "Do it".
    let button: String
    /// What it says once pressed.
    var done = "Done"
    /// The Important item this is. Its button opens that item's page.
    var item: Actionable? = nil

    var id: String { title }
}

extension Memory {
    /// Up to two things this conversation left to do.
    var chapterActions: [ChapterAction] {
        func item(_ title: String) -> Actionable? { Mock.task(title) }
        switch title {
        case "Design sync":
            return [ChapterAction(title: "Write the home PRD", note: "Due Monday morning", button: "Do it", item: item("Write the home PRD")),
                    ChapterAction(title: "PRD time on Sunday", note: "4 to 6 PM is open", button: "Add to calendar", done: "Added")]
        case "Call with Meera":
            return [ChapterAction(title: "Date night at Toit", note: "Tomorrow, 8 PM", button: "Add to calendar", done: "Added"),
                    ChapterAction(title: "A table and lilies", note: "Nothing is booked yet", button: "Do it", item: item("Take Meera out on a date"))]
        case "Standup and coffee":
            return [ChapterAction(title: "Unblock Kunal", note: "He needs your copy notes", button: "Do it", item: item("Send Kunal your copy notes"))]
        case "Onboarding review":
            return [ChapterAction(title: "Send Kunal your notes", note: "He is holding the build", button: "Do it", item: item("Send Kunal your copy notes"))]
        case "Call with Rahul":
            return [ChapterAction(title: "A stay in Fort Kochi", note: "Sunday to Tuesday", button: "Do it", item: item("Book a stay in Fort Kochi")),
                    ChapterAction(title: "Dinner at Kashi", note: "Monday, with Rahul", button: "Add to calendar", done: "Added")]
        case "Standup":
            return [ChapterAction(title: "Anmol is out", note: "Friday afternoon", button: "Add to calendar", done: "Added")]
        case "Partner call with Apple":
            return [ChapterAction(title: "Demo build for Apple", note: "They want it by January", button: "Prepare for it", done: "Brief ready")]
        case "Lunch with Aradhana":
            return [ChapterAction(title: "Liquid Glass feature", note: "Apple is choosing apps", button: "Prepare for it", done: "Brief ready")]
        case "Hiring debrief":
            return [ChapterAction(title: "Offer notes from Anmol", note: "For the product designer", button: "Remind me", done: "Reminder set")]
        case "Dinner with Meera":
            return [ChapterAction(title: "A real date night", note: "She asked for an evening", button: "Add to calendar", done: "Added")]
        case "Q1 roadmap review":
            return [ChapterAction(title: "Leadership review", note: "Monday, with the Q1 bets", button: "Prepare for it", done: "Brief ready")]
        case "Home redesign kickoff":
            return [ChapterAction(title: "Seven-day redesign", note: "Ends next Monday", button: "Add to calendar", done: "Added")]
        case "Booked the Kochi flight":
            return [ChapterAction(title: "Flight to Kochi", note: "Sunday, 2:15 PM", button: "Do it", item: item("Flight to Kochi"))]
        default:
            return flags.filter { !$0.done }.prefix(2).map {
                ChapterAction(title: $0.title, note: "Flagged for you", button: $0.action)
            }
        }
    }
}

/// A conversation's actions as one quiet card: what it is, and the one button for it.
struct ChapterActions: View {
    let actions: [ChapterAction]
    var onOpen: (Actionable) -> Void
    @State private var done: Set<String> = []
    @State private var burst = MFBurst()

    var body: some View {
        VStack(spacing: 0) {
            ForEach(actions) { action in
                let isDone = done.contains(action.id)
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(action.title)
                            .font(.lm(.callout, .medium))
                            .foregroundStyle(LM.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text(action.note)
                            .font(.lm(.footnote))
                            .foregroundStyle(LM.ink2)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 6)
                    Button { press(action) } label: {
                        HStack(spacing: 5) {
                            if isDone || action.item != nil {
                                Image(systemName: isDone ? "checkmark" : "sparkle")
                                    .font(.system(size: 11, weight: .bold))
                                    .contentTransition(.symbolEffect(.replace))
                            }
                            Text(isDone ? action.done : action.button)
                                .contentTransition(.opacity)
                        }
                        .font(.lm(.footnote, .semibold))
                        .foregroundStyle(isDone ? LM.ink2 : action.item != nil ? .white : LM.ink)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .background {
                            if isDone {
                                Capsule().fill(LM.fill)
                            } else if action.item != nil {
                                Capsule().fill(LM.ink)
                            } else {
                                Capsule().fill(.white)
                                    .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                            }
                        }
                    }
                    .buttonStyle(BrinkPressStyle())
                    .disabled(isDone)
                    .fixedSize()
                }
                .frame(height: 64)
                if action.id != actions.last?.id {
                    Rectangle().fill(LM.hairline).frame(height: 0.5)
                }
            }
        }
        .padding(.horizontal, LM.page)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
    }

    private func press(_ action: ChapterAction) {
        if let item = action.item {
            Haptics.soft()
            onOpen(item)
            return
        }
        Haptics.success()
        withAnimation(.snappy) { _ = done.insert(action.id) }
    }
}

// MARK: - One conversation in the digest

/// One conversation: when, who, what it was, what came of it, what it left to
/// do, and a snippet to listen to. Its title opens the whole recording.
struct DigestChapter: View {
    let memory: Memory
    /// Leads with the conversation's picture.
    var picture: Bool
    var onOpen: (Memory) -> Void
    var onAction: (Actionable) -> Void
    /// The people tray is opening: bring it into view.
    var onRoom: () -> Void

    @Environment(LiveLog.self) private var log
    @State private var listening = false
    @State private var adding = false
    @State private var editPeople = 0

    private var people: [Person] { log.people(in: memory) }
    private var choices: [AddPeople.Choice] { People.toAdd(to: memory, with: people, heard: []) }

    /// The line worth quoting: something someone else said, long enough to mean something.
    private var quote: Memory.Line? {
        memory.transcript.first { $0.speaker != nil && (36...130).contains($0.text.count) }
            ?? memory.transcript.first { (36...130).contains($0.text.count) }
    }

    var body: some View {
        let actions = memory.live ? [] : memory.chapterActions
        VStack(alignment: .leading, spacing: 0) {
            Button {
                Haptics.soft()
                onOpen(memory)
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    if picture {
                        SceneImage(illo: memory.art)
                            .frame(height: 196)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .padding(.bottom, 16)
                    }
                    Text(memory.live ? "\(memory.start) · Still going" : "\(memory.start) · \(memory.lengthLabel)")
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink3)
                    Text(memory.title)
                        .font(.display(22))
                        .tracking(-0.5)
                        .foregroundStyle(LM.ink)
                        .padding(.top, 4)
                    Text(memory.summary)
                        .font(.lm(.body))
                        .foregroundStyle(LM.ink2)
                        .lineSpacing(4)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(BrinkPressStyle())
            .accessibilityHint("Opens the recording")

            if let line = quote {
                VStack(alignment: .leading, spacing: 8) {
                    Text("“\(line.text)”")
                        .font(.lm(.body, .medium))
                        .foregroundStyle(LM.ink)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(line.speaker?.name ?? "You")
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink3)
                }
                .padding(.leading, 16)
                .overlay(alignment: .leading) {
                    Capsule().fill(LM.ink.opacity(0.18)).frame(width: 3)
                }
                .padding(.top, 16)
            }

            if !actions.isEmpty {
                ChapterActions(actions: actions, onOpen: onAction)
                    .padding(.top, 16)
            }

            footer
                .padding(.top, 16)
                // Above what follows, so the tray and its sparks are not covered.
                .zIndex(2)
        }
    }

    /// Who was there, a way to add someone, and the snippet. The people pill and
    /// the player each take the whole row while they are open.
    private var footer: some View {
        ZStack(alignment: .topLeading) {
            HStack(alignment: .top, spacing: 10) {
                if !people.isEmpty {
                    Button { editPeople += 1 } label: {
                        HStack(spacing: -24 * 0.22) {
                            ForEach(people) { p in
                                Avatar(person: p, size: 24)
                                    .transition(.mfBlur(.liveMind, radius: 6, scale: 0.3))
                            }
                        }
                        .frame(height: 40)
                        .contentShape(.rect)
                    }
                    .buttonStyle(BrinkPressStyle())
                    .accessibilityLabel("Edit who was there")
                }
                AddPeople(choices: choices, people: people, editRequests: editPeople,
                          onOpen: {
                              withAnimation(.snappy) { adding = true }
                              onRoom()
                          },
                          onAdd: { new in
                              withAnimation(MFTheme.liveMind.spring(.pop)) { log.add(new, to: memory) }
                          },
                          onRemove: { gone in
                              withAnimation(MFTheme.liveMind.spring(.snap)) { log.remove(gone, from: memory) }
                          },
                          onShut: { withAnimation(.snappy) { adding = false } })
            }
            .opacity(listening ? 0 : 1)
            .allowsHitTesting(!listening)

            if memory.audio, !memory.live {
                ListenPill(memory: memory, from: Double(quote?.at ?? 0), open: $listening)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .opacity(adding ? 0 : 1)
                    .allowsHitTesting(!adding)
            } else {
                Button {
                    Haptics.soft()
                    onOpen(memory)
                } label: {
                    Label(memory.live ? "Open" : "Read notes", systemImage: memory.live ? "waveform" : "doc.text")
                }
                .buttonStyle(SoftPillStyle(height: 40, padding: 16))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .opacity(adding ? 0 : 1)
                .allowsHitTesting(!adding)
            }
        }
    }
}
