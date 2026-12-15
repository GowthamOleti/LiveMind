import SwiftUI

// MARK: - What belongs together

/// A memory with the day it happened on.
struct Talk: Identifiable, Hashable {
    let memory: Memory
    let day: DayDigest
    var id: Memory.ID { memory.id }
    /// "Today · 11:00 AM"
    var when: String { "\(day.title) · \(memory.start)" }

    /// The whole week, newest first.
    static let all: [Talk] = Mock.days.reversed().flatMap { d in d.memories.map { Talk(memory: $0, day: d) } }
    static func named(_ titles: [String]) -> [Talk] { titles.compactMap { t in all.first { $0.memory.title == t } } }
    static func with(_ person: Person) -> [Talk] { all.filter { $0.memory.people.contains(person) } }
}

/// Something that was said, with where it was said.
struct Said: Identifiable {
    let id = UUID()
    let line: Memory.Line
    let talk: Talk
}

/// Something still to be done: yours to do, flagged in a conversation, or owed to you.
enum Todo: Identifiable {
    case action(Actionable)
    case flag(Memory.Flag, Talk)
    case owed(Waiting)

    var id: String {
        switch self {
        case .action(let a): "a-" + a.title
        case .flag(let f, _): "f-" + f.title
        case .owed(let w): "w-" + w.title
        }
    }
}

extension Project: Hashable {
    static func == (a: Project, b: Project) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension Project {
    /// What a project is made of, found by name in the week LiveMind heard.
    private struct Parts {
        var actions: [String] = []
        var talks: [String]
        var owed: [String] = []
        /// Words that mark a line as being about this project.
        var words: [String]
        var notes: [String]
    }

    private var parts: Parts {
        switch title {
        case "Home PRD":
            Parts(actions: ["Write the home PRD"],
                  talks: ["Design sync", "Partner call with Apple", "Design critique", "Home redesign kickoff", "Weekly planning with Daniel"],
                  owed: ["Visuals for the one-pager"],
                  words: ["one-pager", "one page", "pillars", "leadership", "inbox", "new home", "card", "written down", "monday"],
                  notes: ["One page for Daniel, by Monday morning.",
                          "Two pillars: the Smart Stack and Memory Lane.",
                          "Every card has one main action.",
                          "It covers the problem, the pillars and the Q1 bets."])
        case "Memory Lane launch":
            Parts(talks: ["Design sync", "Standup and coffee", "Partner call with Apple", "Lunch with Aradhana", "Q1 roadmap review", "Design critique"],
                  owed: ["Review guidelines"],
                  words: ["memory lane", "search", "recording", "transcript", "tap a line", "language"],
                  notes: ["Ships in January, with a demo build for Apple.",
                          "Search across the week is a Q1 bet.",
                          "Every recording gets a page you can play back.",
                          "The transcript is split by who is talking."])
        case "Onboarding copy":
            Parts(actions: ["Send Kunal your copy notes"],
                  talks: ["Standup and coffee", "Onboarding review", "Standup"],
                  words: ["screen", "words", "headline", "microphone", "promise", "notes", "build"],
                  notes: ["Six screens. Kunal wants a pass on the words.",
                          "Screen two's headline is doing too much.",
                          "The microphone ask should read as a promise.",
                          "Kunal is holding the build for your notes."])
        case "Kochi trip":
            Parts(actions: ["Flight to Kochi", "Book a stay in Fort Kochi"],
                  talks: ["Call with Meera", "Call with Rahul", "Booked the Kochi flight"],
                  owed: ["Airport pickup in Kochi"],
                  words: ["land", "pick you up", "kochi", "homestay", "princess street", "sunday", "kashi", "board", "indigo"],
                  notes: ["IndiGo 6E 6331, Sunday at 2:15 PM.",
                          "Rahul picks you up at arrivals.",
                          "Stay in Fort Kochi: Princess Street or Rose Street.",
                          "Dinner at Kashi on Monday."])
        case LiveLog.actionTitle:
            // Saved from the capture: the steps, in order, are what it knows so far.
            Parts(talks: ["Design sync", "Lunch with Aradhana"],
                  words: ["aradhana", "leadership", "review"],
                  notes: (LiveSession.roadmap.item("aradhana")?.chain ?? []).map { "\($0.title). \($0.place): \($0.detail)." })
        default:
            Parts(talks: [], words: [], notes: [note])
        }
    }

    var talks: [Talk] { Talk.named(parts.talks) }
    var notes: [String] { parts.notes }

    var todos: [Todo] {
        let actions = parts.actions.compactMap { t in Mock.actionables.first { $0.title == t } }.map(Todo.action)
        let owed = parts.owed.compactMap { t in Mock.owed.first { $0.title == t } }.map(Todo.owed)
        // A flag belongs here when it names something this project is about.
        let flags = talks.flatMap { talk in
            talk.memory.flags.filter { f in
                let text = (f.title + " " + f.detail).lowercased()
                return !f.done && parts.words.contains { text.contains($0) }
            }.map { Todo.flag($0, talk) }
        }
        return actions + flags + owed
    }

    /// The lines that were about this project, in the order they were said.
    var said: [Said] {
        talks.reversed().flatMap { talk in
            talk.memory.transcript
                .filter { line in parts.words.contains { line.text.lowercased().contains($0) } }
                .map { Said(line: $0, talk: talk) }
        }
    }
}

// MARK: - The page

/// One project, with everything LiveMind has on it: what is still to do, the
/// notes it has kept, every conversation it came up in, and what was said.
struct ProjectPage: View {
    let project: Project

    @Environment(LiveLog.self) private var log
    @State private var talk: Talk?
    @State private var action: Actionable?
    @State private var owed: Waiting?
    @State private var settled: Set<String> = []
    @State private var nudged: Set<Waiting.ID> = []
    @State private var allSaid = false
    /// The project as a document, while its export sheet is up.
    @State private var exporting: DocDraft?
    /// Ask, about this project alone.
    @State private var asking: AskScope?

    private var todos: [Todo] { project.todos.filter { !settled.contains($0.id) } }

    var body: some View {
        let talks = project.talks
        let said = project.said
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SceneImage(illo: project.art)
                    .frame(height: 188)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))

                Text(project.title)
                    .font(.display(30))
                    .tracking(-0.9)
                    .foregroundStyle(LM.ink)
                    .padding(.top, 20)
                    .accessibilityAddTraits(.isHeader)
                Text(project.note)
                    .font(.lm(.callout))
                    .foregroundStyle(LM.ink2)
                    .padding(.top, 4)
                HStack(spacing: 10) {
                    AvatarStack(people: log.rule(for: project).people, size: 26)
                    Text("\(talks.count) conversations · \(todos.count) to do")
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink2)
                        .contentTransition(.numericText())
                }
                .padding(.top, 14)

                if !todos.isEmpty {
                    PageSection("To do") {
                        TodoList(todos: todos, onOpen: open)
                    }
                    .transition(.opacity)
                }

                PageSection("Notes") {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(project.notes, id: \.self) { note in
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Circle().fill(LM.ink).frame(width: 5, height: 5)
                                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 3 }
                                Text(note)
                                    .font(.lm(.callout))
                                    .foregroundStyle(LM.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(LM.page)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .softCard(radius: 24)
                }

                // What decides that a conversation belongs here. Above what
                // follows, so the people tray opens over it.
                PageSection("What lands here") {
                    ProjectRuleCard(project: project)
                }
                .zIndex(2)

                if !talks.isEmpty {
                PageSection("Conversations") {
                    TalkRows(talks: talks, raised: true) { talk = $0 }
                }
                }

                if !said.isEmpty {
                    PageSection("What was said") {
                        SaidList(said: said, all: $allSaid) { talk = $0 }
                    }
                }
            }
            .padding(.horizontal, LM.page)
            .padding(.top, 8)
            .padding(.bottom, 40 + CaptureDock.clearance)
        }
        .scrollIndicators(.hidden)
        .background(LM.paper.ignoresSafeArea())
        // Ask, where it is on Home: here it is about this project.
        .overlay(alignment: .bottom) {
            AskPill {
                Haptics.light()
                asking = .project(project, todos: todos.map(\.docTitle), people: log.rule(for: project).people)
            }
            .padding(.bottom, 6)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Haptics.light()
                    exporting = .project(project, people: log.rule(for: project).people, todos: todos)
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .tint(LM.ink)
                .accessibilityLabel("Export as doc")
            }
        }
        .sheet(item: $exporting) { ExportDocSheet(draft: $0) }
        .sheet(item: $asking) { scope in AskView(log: log, onBack: { asking = nil }, scope: scope) }
        .sheet(item: $talk) { t in RecordingView(memory: t.memory, dayLabel: t.day.date) }
        .sheet(item: $action) { item in
            ActionDetail(item: item, onComplete: { settle("a-" + item.title) })
        }
        .sheet(item: $owed) { item in
            WaitingSheet(item: item, nudged: nudged.contains(item.id),
                         onNudge: { _ = nudged.insert(item.id) },
                         onGotIt: { settle("w-" + item.title) })
        }
    }

    private func open(_ todo: Todo) {
        Haptics.soft()
        switch todo {
        case .action(let a): action = a
        case .flag(_, let t): talk = t
        case .owed(let w): owed = w
        }
    }

    private func settle(_ id: String) {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) { _ = settled.insert(id) }
    }
}

// MARK: - Pieces a page is made of

/// A small heading with what belongs under it.
struct PageSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.lm(.title3, .semibold)).tracking(-0.3)
                .foregroundStyle(LM.ink)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .padding(.top, 32)
    }
}

/// What is still to do, as one card of rows.
struct TodoList: View {
    let todos: [Todo]
    var onOpen: (Todo) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(todos) { todo in
                Button { onOpen(todo) } label: { row(todo) }
                    .buttonStyle(.plain)
                if todo.id != todos.last?.id {
                    Rectangle().fill(LM.hairline).frame(height: 0.5)
                        .padding(.leading, LM.page + 44 + 12).padding(.trailing, LM.page)
                }
            }
        }
        .softCard(radius: 24)
    }

    private func row(_ todo: Todo) -> some View {
        HStack(spacing: 12) {
            Group {
                switch todo {
                case .action(let a):
                    SceneImage(illo: a.art, set: "card", anchor: .top)
                        .frame(width: 44, height: 44)
                        .tile(radius: 13)
                case .flag:
                    Image(systemName: "flag")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(LM.ink)
                        .frame(width: 44, height: 44)
                        .background(LM.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                case .owed(let w):
                    Avatar(person: w.person, size: 44)
                }
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(title(todo))
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(note(todo))
                    .font(.lm(.footnote))
                    .foregroundStyle(LM.ink3)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(LM.ink3)
        }
        .padding(.horizontal, LM.page)
        .padding(.vertical, 12)
        .frame(minHeight: 68)
        .contentShape(.rect)
    }

    private func title(_ todo: Todo) -> String {
        switch todo {
        case .action(let a): a.title
        case .flag(let f, _): f.title
        case .owed(let w): w.title
        }
    }

    private func note(_ todo: Todo) -> String {
        switch todo {
        case .action(let a): a.when
        case .flag(let f, let t): "\(f.action) · \(t.memory.title)"
        case .owed(let w): "\(w.name) owes you · \(w.due)"
        }
    }
}

/// What was said, a few lines at first. A line opens the conversation it is from.
struct SaidList: View {
    let said: [Said]
    @Binding var all: Bool
    var onOpen: (Talk) -> Void

    private var shown: [Said] { all ? said : Array(said.prefix(4)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(shown) { s in
                Button {
                    Haptics.soft()
                    onOpen(s.talk)
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Group {
                            if let p = s.line.speaker {
                                Avatar(person: p, size: 30)
                            } else {
                                Text("You")
                                    .font(.lm(.caption2, .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 30, height: 30)
                                    .lit(.ink, in: Circle(), lift: 0.6)
                            }
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(s.line.speaker?.name.components(separatedBy: " ").first ?? "You")
                                    .font(.lm(.subheadline, .semibold))
                                    .foregroundStyle(LM.ink)
                                Text("\(s.talk.memory.title) · \(Playback.clock(Double(s.line.at)))")
                                    .font(.lm(.caption))
                                    .foregroundStyle(LM.ink3)
                                    .lineLimit(1)
                            }
                            Text(s.line.text)
                                .font(.lm(.callout))
                                .lineSpacing(2)
                                .foregroundStyle(LM.ink)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 12)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .transition(.opacity)
            }

            if said.count > 4 {
                Button {
                    Haptics.light()
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) { all.toggle() }
                } label: {
                    HStack(spacing: 5) {
                        Text(all ? "Show less" : "Show all \(said.count)")
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .bold))
                            .rotationEffect(.degrees(all ? 180 : 0))
                    }
                    .font(.lm(.footnote, .semibold))
                    .foregroundStyle(LM.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, LM.page)
        .padding(.vertical, 4)
        .softCard(radius: 24)
    }
}
