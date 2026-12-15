import SwiftUI
import UIKit

// MARK: - Model

/// Where Ask is allowed to look. Chosen from the composer's Sources chip.
enum AskSourceKind: String, CaseIterable, Identifiable {
    case conversations = "Conversations"
    case meetings = "Meetings"
    case mail = "Mail"
    case calendar = "Calendar"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .conversations: "waveform"
        case .meetings: "person.2"
        case .mail: "envelope"
        case .calendar: "calendar"
        }
    }
}

/// A memory an answer was drawn from.
struct AskCitation: Identifiable {
    let id = UUID()
    let art: Illo
    let title: String
    let when: String
}

/// The saved audio of the moment an answer came from.
struct AskClip {
    let speaker: Person
    let label: String
    let seconds: Int
}

struct AskQA {
    let answer: String
    var steps: [String] = ["Searching this week's memories", "Reading the closest matches", "Checking what's still open"]
    var citations: [AskCitation] = []
    var clip: AskClip?
    var followUps: [String] = []
}

struct AskTurn: Identifiable {
    enum Phase: Equatable { case thinking(Int), answering, done }

    let id = UUID()
    let question: String
    let qa: AskQA
    let think: Bool
    /// Answered with the plan card (AskPlan), not with a paragraph.
    var plan = false
    var phase: Phase = .thinking(0)
    var shown = ""

    var complete: Bool { phase == .done && shown == qa.answer }
}

enum AskBook {
    static let starters = [
        AskPlan.starter,
        "What did Daniel ask me for?",
        "When should I leave for my flight?",
        "Where should I take Meera tomorrow?",
        "What did I promise Kunal?"
    ]

    static func answer(for question: String) -> AskQA {
        book[question] ?? AskQA(
            answer: "I found 3 memories that mention this. The most recent was in today's design sync with Daniel and Anmol.",
            citations: [AskCitation(art: .meeting, title: "Design sync", when: "Today, 11:00 AM")]
        )
    }

    private static let book: [String: AskQA] = [
        "What did Daniel ask me for?": AskQA(
            answer: "A one-page PRD on the new home, ready for Monday's leadership review. Smart Stack and Memory Lane are the two pillars he wants covered.",
            steps: ["Searching 14 conversations from this week", "Found Daniel in 3 of them", "Reading today's design sync", "Checking what's still open"],
            citations: [AskCitation(art: .meeting, title: "Design sync", when: "Today, 11:00 AM"),
                        AskCitation(art: .coffee, title: "Standup and coffee", when: "Today, 9:10 AM")],
            clip: AskClip(speaker: People.daniel, label: "Design sync · 11:24 AM", seconds: 14),
            followUps: ["Draft the PRD outline", "When is the leadership review?"]),

        "When should I leave for my flight?": AskQA(
            answer: "Leave by 11:45 AM on Sunday. Boarding for 6E 6331 to Kochi starts at 1:35 PM from Terminal 1, and the drive is about an hour.",
            steps: ["Finding your next flight", "Reading the IndiGo itinerary", "Checking Sunday traffic to Terminal 1"],
            citations: [AskCitation(art: .mail, title: "IndiGo itinerary", when: "Mail · Wed"),
                        AskCitation(art: .flight, title: "Flight to Kochi", when: "Calendar · Sun")],
            followUps: ["Book a cab for 11:45 AM", "What should I pack?"]),

        "Where should I take Meera tomorrow?": AskQA(
            answer: "The rooftop at Toit. She brought it up at dinner on Tuesday and again on today's call. A table for 2 at 8 PM is open.",
            steps: ["Searching conversations with Meera", "Found 2 mentions of places she likes", "Checking tables for tomorrow at 8 PM"],
            citations: [AskCitation(art: .call, title: "Call with Meera", when: "Today, 1:15 PM"),
                        AskCitation(art: .date, title: "Dinner with Meera", when: "Tue, 8:40 PM")],
            clip: AskClip(speaker: People.meera, label: "Call with Meera · 1:19 PM", seconds: 9),
            followUps: ["Hold the table at Toit", "What did she say about Kochi?"]),

        "What did I promise Kunal?": AskQA(
            answer: "Notes on his onboarding copy by today. You offered in Thursday's review, and he's blocked until he hears back.",
            steps: ["Searching conversations with Kunal", "Reading Thursday's onboarding review", "Checking this morning's standup"],
            citations: [AskCitation(art: .focus, title: "Onboarding review", when: "Thu, 4:30 PM"),
                        AskCitation(art: .coffee, title: "Standup and coffee", when: "Today, 9:10 AM")],
            clip: AskClip(speaker: People.kunal, label: "Standup · 9:14 AM", seconds: 11),
            followUps: ["Draft my notes for Kunal", "What else is due today?"]),

        "Draft the PRD outline": AskQA(
            answer: "Here's a one-page outline from what Daniel asked for:\n\n1. Why the home needs to change\n2. Smart Stack: what it shows and when\n3. Memory Lane: how past days resurface\n4. What we're leaving out\n5. Open questions for leadership\n\nCheck the order, then I can turn it into a doc.",
            steps: ["Reading today's design sync", "Pulling out what Daniel wants covered", "Ordering it for a one-pager"],
            citations: [AskCitation(art: .meeting, title: "Design sync", when: "Today, 11:00 AM")]),

        "When is the leadership review?": AskQA(
            answer: "Monday at 10:00 AM. Daniel wants the PRD in his inbox by Sunday night so he can read it first.",
            citations: [AskCitation(art: .meeting, title: "Design sync", when: "Today, 11:00 AM")]),

        "Book a cab for 11:45 AM": AskQA(
            answer: "I can't book from Ask yet. Open the flight card in Important and tap Do it, and a cab gets lined up for 11:45 AM on Sunday.",
            steps: ["Checking what Ask can do", "Finding the flight in Important"]),

        "What should I pack?": AskQA(
            answer: "Light clothes, since Meera said Kochi will be humid, and one smart outfit for her cousin's dinner on Monday. Rahul is picking you up, so you can skip the cab booking there.",
            citations: [AskCitation(art: .call, title: "Call with Meera", when: "Today, 1:15 PM"),
                        AskCitation(art: .kochi, title: "Call with Rahul", when: "Wed, 7:05 PM")]),

        "Hold the table at Toit": AskQA(
            answer: "Open the date card in Important and tap Do it. A table for 2 at 8 PM tomorrow is still open on the rooftop.",
            steps: ["Checking what Ask can do", "Finding the date in Important"]),

        "What did she say about Kochi?": AskQA(
            answer: "She's looking forward to it, and asked you to keep Monday evening free for her cousin's dinner.",
            citations: [AskCitation(art: .call, title: "Call with Meera", when: "Today, 1:15 PM")],
            clip: AskClip(speaker: People.meera, label: "Call with Meera · 1:22 PM", seconds: 7)),

        "Draft my notes for Kunal": AskQA(
            answer: "Here's a start, based on Thursday's review:\n\n• The first screen asks for too much before it shows any value\n• \"Allow always-on listening\" needs a plainer explanation\n• The last step should land on the inbox, not on settings\n\nEdit anything that's off before you send it.",
            steps: ["Reading Thursday's onboarding review", "Collecting the points you raised", "Writing them as notes"],
            citations: [AskCitation(art: .focus, title: "Onboarding review", when: "Thu, 4:30 PM")]),

        "What else is due today?": AskQA(
            answer: "Two things: your notes for Kunal, and packing for Kochi tonight. The PRD for Daniel isn't due until Monday.",
            citations: [AskCitation(art: .coffee, title: "Standup and coffee", when: "Today, 9:10 AM"),
                        AskCitation(art: .meeting, title: "Design sync", when: "Today, 11:00 AM")])
    ]
}

// MARK: - Ask

struct AskView: View {
    var log: LiveLog
    /// Opened with a tap on Ask: the keyboard comes up with it.
    var typeOnOpen = false
    var onBack: () -> Void = {}
    /// Set when Ask is opened from a task or a project: it is about that alone.
    var scope: AskScope? = nil
    @State private var query = ""

    /// What to suggest. Anything caught live today goes first.
    private var starters: [String] {
        if let scope { return scope.starters }
        return (log.stage == .none ? [] : [LiveLog.question]) + AskBook.starters
    }

    @State private var turns: [AskTurn] = []
    @State private var think = false
    @State private var sources: Set<AskSourceKind> = [.conversations, .meetings]
    @State private var dictating = false
    @State private var run: Task<Void, Never>?
    @State private var dictation: Task<Void, Never>?
    /// Counts up as the plan card at the end of the thread grows, so the scroll view can follow it.
    @State private var grown = 0
    @FocusState private var focused: Bool

    private var busy: Bool { turns.last.map { $0.phase != .done } ?? false }

    /// Changes whenever the thread grows, so the scroll view can follow it.
    private var scrollTick: Int {
        var tick = turns.count * 100_000 + (turns.last?.shown.count ?? 0)
        if case .thinking(let i) = turns.last?.phase { tick += i * 1_000 }
        if turns.last?.phase == .done { tick += 50_000 }
        return tick
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if let scope { about(scope) }
                        if turns.isEmpty {
                            empty.transition(.opacity)
                        } else {
                            ForEach(turns) { turn in
                                AskTurnView(turn: turn,
                                            isLast: turn.id == turns.last?.id,
                                            onFollowUp: { ask($0) },
                                            onGrow: { if turn.id == turns.last?.id { grown += 1 } })
                                    .padding(.bottom, 32)
                                    .transition(.opacity.combined(with: .offset(y: 12)))
                            }
                        }
                        Color.clear.frame(height: 1).id("end")
                    }
                    .padding(.horizontal, LM.page)
                    .padding(.top, 8)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: requestID) { takeRequest() }
                .task(id: typeOnOpen) {
                    guard typeOnOpen else { return }
                    // After a lift RootView sets this only once the page is back on
                    // screen, so this is a beat, not a wait.
                    try? await Task.sleep(for: .milliseconds(160))
                    focused = true
                }
                .onChange(of: typeOnOpen) { _, typing in
                    if !typing { focused = false }
                }
                .onChange(of: scrollTick) {
                    proxy.scrollTo("end", anchor: .bottom)
                }
                .onChange(of: grown) {
                    proxy.scrollTo("end", anchor: .bottom)
                }
                .onChange(of: focused) { _, isFocused in
                    guard isFocused, !turns.isEmpty else { return }
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(320))
                        withAnimation(.snappy) { proxy.scrollTo("end", anchor: .bottom) }
                    }
                }
            }
            .background(.white)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // The field lets go of the keyboard on the way out. Left holding it,
                // the next tap on Ask brings the keyboard straight back, over the lift.
                if scope == nil {
                    BackItem(title: "Ask", action: { focused = false; onBack() })
                } else {
                    ToolbarItem(placement: .topBarLeading) {
                        Text("Ask")
                            .font(.display(24))
                            .tracking(-0.6)
                            .foregroundStyle(LM.ink)
                            .fixedSize()
                            .padding(.leading, 4)
                            .accessibilityAddTraits(.isHeader)
                    }
                    .sharedBackgroundVisibility(.hidden)
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { focused = false; onBack() } label: { Image(systemName: "xmark") }
                            .tint(LM.ink)
                            .accessibilityLabel("Close")
                    }
                }
                if !turns.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Haptics.light()
                            run?.cancel()
                            withAnimation(.snappy) { turns = [] }
                        } label: {
                            Image(systemName: "square.and.pencil")
                        }
                        .accessibilityLabel("New chat")
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { composer }
        }
    }

    // Empty state

    /// What this Ask is about: the task or project it was opened from.
    private func about(_ scope: AskScope) -> some View {
        HStack(spacing: 12) {
            SceneImage(illo: scope.art)
                .frame(width: 40, height: 40)
                .tile(radius: 12)
            VStack(alignment: .leading, spacing: 1) {
                Text("About this \(scope.noun)")
                    .font(.lm(.caption, .medium))
                    .foregroundStyle(LM.ink2)
                Text(scope.title)
                    .font(.lm(.subheadline, .medium))
                    .foregroundStyle(LM.ink)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(LM.ink.opacity(0.05)))
        .padding(.bottom, 24)
        .accessibilityElement(children: .combine)
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(scope == nil ? "Everything LiveMind has heard, in plain words."
                              : "Answers come from what LiveMind has heard about it.")
                .font(.lm(.body))
                .foregroundStyle(LM.ink2)
                .padding(.bottom, 28)

            Text("Try asking")
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)
                .padding(.bottom, 4)

            ForEach(starters, id: \.self) { q in
                Button { ask(q) } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "sparkle")
                            .foregroundStyle(LM.ink2)
                        Text(q)
                            .font(.lm(.body))
                            .foregroundStyle(LM.ink)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        Image(systemName: "arrow.up.left")
                            .font(.lm(.footnote))
                            .foregroundStyle(LM.ink3)
                    }
                    .padding(.vertical, 14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider().padding(.leading, 32)
            }
        }
    }

    // Composer

    private var composer: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("", text: $query,
                      prompt: Text(dictating ? "Listening…" : scope.map { "Ask about this \($0.noun)" } ?? "Ask anything")
                          .foregroundStyle(LM.ink3),
                      axis: .vertical)
                .font(.lm(.body))
                .foregroundStyle(LM.ink)
                .lineLimit(1...5)
                .focused($focused)
                .submitLabel(.send)
                .onSubmit { ask(query) }
                .padding(.horizontal, 6)
                .padding(.top, 6)
                .frame(minHeight: 34, alignment: .topLeading)

            HStack(spacing: 8) {
                sourcesChip
                thinkChip
                Spacer(minLength: 0)
                micButton
                sendButton
            }
        }
        .padding(12)
        .contentShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .onTapGesture { focused = true }
        .glassEffect(.regular, in: .rect(cornerRadius: 30, style: .continuous))
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 14)
    }

    private var sourcesChip: some View {
        Menu {
            Section("Search in") {
                ForEach(AskSourceKind.allCases) { kind in
                    Toggle(isOn: Binding(
                        get: { sources.contains(kind) },
                        set: { on in
                            if on { sources.insert(kind) }
                            else if sources.count > 1 { sources.remove(kind) }
                            Haptics.selection()
                        })) {
                        Label(kind.rawValue, systemImage: kind.symbol)
                    }
                }
            }
            .menuActionDismissBehavior(.disabled)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .semibold))
                Text("Sources")
                    .font(.lm(.subheadline, .medium))
                Text("\(sources.count)")
                    .font(.lm(.caption, .semibold))
                    .contentTransition(.numericText())
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(LM.ink.opacity(0.08)))
            }
            .foregroundStyle(LM.ink)
            .padding(.leading, 12)
            .padding(.trailing, 8)
            .frame(height: 38)
            .background(Capsule().fill(LM.ink.opacity(0.05)))
            .animation(.snappy, value: sources.count)
        }
        .accessibilityLabel("Sources, \(sources.count) selected")
    }

    private var thinkChip: some View {
        Button {
            Haptics.selection()
            withAnimation(.snappy(duration: 0.22)) { think.toggle() }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "cpu")
                    .font(.system(size: 14, weight: .medium))
                Text("Think")
                    .font(.lm(.subheadline, .medium))
            }
            .foregroundStyle(think ? .white : LM.ink)
            .padding(.horizontal, 13)
            .frame(height: 38)
            .background(Capsule().fill(think ? LM.ink : LM.ink.opacity(0.05)))
        }
        .buttonStyle(BrinkPressStyle())
        .accessibilityLabel("Think")
        .accessibilityAddTraits(think ? .isSelected : [])
    }

    private var micButton: some View {
        Button {
            dictating ? stopDictation() : startDictation()
        } label: {
            ZStack {
                if dictating {
                    LevelBars(active: true, bars: 4)
                        .frame(width: 16, height: 14)
                        .foregroundStyle(.white)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Image(systemName: "mic")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(LM.ink)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: 38, height: 38)
            .background(Circle().fill(dictating ? LM.ink : LM.ink.opacity(0.05)))
        }
        .buttonStyle(BrinkPressStyle())
        .accessibilityLabel(dictating ? "Stop dictating" : "Dictate")
    }

    private var sendButton: some View {
        let ready = busy || !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return Button {
            busy ? stop() : ask(query)
        } label: {
            Image(systemName: busy ? "stop.fill" : "arrow.up")
                .font(.system(size: busy ? 12 : 16, weight: .semibold))
                .foregroundStyle(ready ? .white : LM.ink3)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 38, height: 38)
                .background(Circle().fill(ready ? LM.ink : LM.ink.opacity(0.05)))
        }
        .buttonStyle(BrinkPressStyle())
        .disabled(!ready)
        .animation(.snappy(duration: 0.2), value: ready)
        .accessibilityLabel(busy ? "Stop" : "Ask")
    }

    // Actions

    /// Questions other screens hand over go to Ask itself, not to one kept to a page.
    private var requestID: UUID? { scope == nil ? log.ask?.id : nil }

    /// Another screen asked something: answer it here.
    private func takeRequest() {
        guard let request = log.ask else { return }
        log.ask = nil
        if busy { stop() }
        ask(request.question, qa: request.qa)
    }

    private func ask(_ raw: String, qa given: AskQA? = nil) {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        // Kept to a task or project, what it knows about that comes first.
        let qa = given ?? scope?.answers[text]
        guard !text.isEmpty, !busy else { return }
        Haptics.light()
        stopDictation()
        query = ""

        // A question that wants a list gets the plan card. It answers itself,
        // so the turn is done as soon as it is asked, and the keyboard steps
        // out of its way.
        if qa == nil, AskPlan.wants(text) {
            var turn = AskTurn(question: text, qa: AskQA(answer: ""), think: false)
            turn.plan = true
            turn.phase = .done
            focused = false
            withAnimation(.snappy) { turns.append(turn) }
            return
        }

        let turn = AskTurn(question: text, qa: qa ?? (text == LiveLog.question ? log.answer : nil) ?? AskBook.answer(for: text), think: think)
        let id = turn.id
        withAnimation(.snappy) { turns.append(turn) }

        run = Task { @MainActor in
            if turn.think {
                for i in turn.qa.steps.indices {
                    update(id) { $0.phase = .thinking(i) }
                    try? await Task.sleep(for: .milliseconds(800))
                    if Task.isCancelled { return }
                }
            } else {
                try? await Task.sleep(for: .milliseconds(900))
                if Task.isCancelled { return }
            }
            update(id) { $0.phase = .answering }
            var rest = Substring(turn.qa.answer)
            while !rest.isEmpty {
                let chunk = rest.prefix(3)
                rest = rest.dropFirst(3)
                update(id, animated: false) { $0.shown.append(contentsOf: chunk) }
                try? await Task.sleep(for: .milliseconds(18))
                if Task.isCancelled { return }
            }
            update(id) { $0.phase = .done }
            Haptics.light()
        }
    }

    private func stop() {
        Haptics.light()
        run?.cancel()
        if let id = turns.last?.id { update(id) { $0.phase = .done } }
    }

    private func update(_ id: UUID, animated: Bool = true, _ change: (inout AskTurn) -> Void) {
        guard let i = turns.firstIndex(where: { $0.id == id }) else { return }
        if animated {
            withAnimation(.snappy(duration: 0.3)) { change(&turns[i]) }
        } else {
            change(&turns[i])
        }
    }

    /// Prototype dictation: transcribes the next question you haven't asked yet.
    private func startDictation() {
        guard !busy else { return }
        Haptics.medium()
        focused = false
        query = ""
        withAnimation(.snappy) { dictating = true }
        let asked = Set(turns.map(\.question))
        let phrase = starters.first { !asked.contains($0) && $0 != AskPlan.starter } ?? "What else is due today?"
        dictation = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            for word in phrase.split(separator: " ") {
                if Task.isCancelled { return }
                query += (query.isEmpty ? "" : " ") + word
                try? await Task.sleep(for: .milliseconds(170))
            }
            if Task.isCancelled { return }
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation(.snappy) { dictating = false }
            Haptics.light()
        }
    }

    private func stopDictation() {
        dictation?.cancel()
        if dictating { withAnimation(.snappy) { dictating = false } }
    }
}

// MARK: - Turn

private struct AskTurnView: View {
    let turn: AskTurn
    let isLast: Bool
    let onFollowUp: (String) -> Void
    var onGrow: () -> Void = {}

    @State private var showSteps = false
    @State private var copied = false

    private var stepIndex: Int? {
        if case .thinking(let i) = turn.phase { return i }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(turn.question)
                .font(.lm(.body))
                .foregroundStyle(LM.ink)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LM.surface))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.leading, 44)

            if turn.plan {
                AskPlanCard(question: turn.question, onGrow: onGrow)
            }

            if turn.think {
                thinking
            } else if stepIndex != nil {
                status("Searching your memories…")
            }

            if !turn.shown.isEmpty {
                Text(turn.shown)
                    .font(.lm(.body))
                    .lineSpacing(5)
                    .foregroundStyle(LM.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            } else if turn.phase == .done, !turn.plan {
                Text("Stopped")
                    .font(.lm(.subheadline))
                    .foregroundStyle(LM.ink3)
            }

            if turn.complete, !turn.plan {
                Group {
                    if let clip = turn.qa.clip { AskClipView(clip: clip) }
                    if !turn.qa.citations.isEmpty { citations }
                    actions
                    if isLast, !turn.qa.followUps.isEmpty { followUps }
                }
                .transition(.opacity.combined(with: .offset(y: 8)))
            }
        }
    }

    // Thinking

    private func status(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkle")
                .symbolEffect(.pulse, options: .repeating)
            Text(text)
        }
        .font(.lm(.subheadline))
        .foregroundStyle(LM.ink2)
    }

    @ViewBuilder
    private var thinking: some View {
        if let stepIndex {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(turn.qa.steps.prefix(stepIndex + 1).enumerated()), id: \.offset) { i, step in
                    stepRow(step, done: i < stepIndex)
                        .transition(.opacity.combined(with: .offset(y: 6)))
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Button {
                    Haptics.selection()
                    withAnimation(.snappy) { showSteps.toggle() }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "cpu")
                        Text("Thought through \(turn.qa.steps.count) steps")
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .rotationEffect(.degrees(showSteps ? 90 : 0))
                    }
                    .font(.lm(.subheadline))
                    .foregroundStyle(LM.ink2)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if showSteps {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(turn.qa.steps, id: \.self) { stepRow($0, done: true) }
                    }
                    .padding(.leading, 2)
                    .transition(.opacity)
                }
            }
        }
    }

    private func stepRow(_ text: String, done: Bool) -> some View {
        HStack(spacing: 10) {
            ZStack {
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(LM.ink3)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Circle()
                        .fill(LM.ink)
                        .frame(width: 7, height: 7)
                        .phaseAnimator([0.3, 1.0]) { dot, value in
                            dot.opacity(value)
                        } animation: { _ in .easeInOut(duration: 0.55) }
                }
            }
            .frame(width: 14, height: 14)
            Text(text)
                .font(.lm(.subheadline))
                .foregroundStyle(done ? LM.ink2 : LM.ink)
        }
    }

    // Sources

    private var citations: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(turn.qa.citations) { c in
                    HStack(spacing: 10) {
                        SceneImage(illo: c.art)
                            .frame(width: 36, height: 36)
                            .tile(radius: 10)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(c.title)
                                .font(.lm(.footnote, .semibold))
                                .foregroundStyle(LM.ink)
                            Text(c.when)
                                .font(.lm(.caption))
                                .foregroundStyle(LM.ink2)
                        }
                        .lineLimit(1)
                    }
                    .padding(.leading, 6)
                    .padding(.trailing, 14)
                    .frame(height: 48)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LM.surface))
                }
            }
        }
        .contentMargins(.horizontal, LM.page, for: .scrollContent)
        .scrollIndicators(.hidden)
        .padding(.horizontal, -LM.page)
    }

    private var actions: some View {
        HStack(spacing: 6) {
            Button {
                UIPasteboard.general.string = turn.qa.answer
                Haptics.light()
                withAnimation(.snappy) { copied = true }
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.4))
                    withAnimation(.snappy) { copied = false }
                }
            } label: {
                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Copy answer")

            if !turn.qa.citations.isEmpty {
                Text("From \(turn.qa.citations.count) \(turn.qa.citations.count == 1 ? "memory" : "memories")")
            }
        }
        .font(.lm(.footnote))
        .foregroundStyle(LM.ink3)
        .padding(.top, -6)
    }

    private var followUps: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(turn.qa.followUps, id: \.self) { q in
                Divider()
                Button { onFollowUp(q) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "arrow.turn.down.right")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(LM.ink3)
                        Text(q)
                            .font(.lm(.subheadline, .medium))
                            .foregroundStyle(LM.ink)
                        Spacer()
                    }
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Audio clip

/// Plays the saved moment an answer came from (prototype: progress only).
private struct AskClipView: View {
    let clip: AskClip

    @State private var playing = false
    @State private var startedAt: Date?
    @State private var finish: Task<Void, Never>?

    private let bars = 44

    var body: some View {
        HStack(spacing: 12) {
            Button(action: toggle) {
                Image(systemName: playing ? "pause.fill" : "play.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 36, height: 36)
                    .lit(.ink, in: Circle(), lift: 0.6)
            }
            .buttonStyle(BrinkPressStyle())
            .accessibilityLabel(playing ? "Pause" : "Play this moment")

            VStack(alignment: .leading, spacing: 6) {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: !playing)) { tl in
                    let progress = progress(at: tl.date)
                    HStack(spacing: 0) {
                        ForEach(0..<bars, id: \.self) { i in
                            Capsule()
                                .fill(Double(i) / Double(bars) < progress ? LM.ink : LM.ink.opacity(0.18))
                                .frame(width: 2.5, height: 4 + 16 * abs(sin(Double(i) * 1.7 + Double(clip.seconds))))
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(height: 20)
                }
                HStack(spacing: 6) {
                    Avatar(person: clip.speaker, size: 16)
                    Text("\(clip.speaker.name.split(separator: " ").first.map(String.init) ?? clip.speaker.name) · \(clip.label)")
                        .lineLimit(1)
                }
                .font(.lm(.caption))
                .foregroundStyle(LM.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text("0:\(String(format: "%02d", clip.seconds))")
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)
        }
        .padding(.leading, 10)
        .padding(.trailing, 16)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LM.surface))
    }

    private func progress(at date: Date) -> Double {
        guard playing, let startedAt else { return 0 }
        return min(date.timeIntervalSince(startedAt) / Double(clip.seconds), 1)
    }

    private func toggle() {
        Haptics.light()
        finish?.cancel()
        if playing {
            withAnimation(.snappy) { playing = false }
            startedAt = nil
        } else {
            startedAt = .now
            withAnimation(.snappy) { playing = true }
            finish = Task { @MainActor in
                try? await Task.sleep(for: .seconds(clip.seconds))
                if Task.isCancelled { return }
                withAnimation(.snappy) { playing = false }
                startedAt = nil
            }
        }
    }
}
