import SwiftUI

/// One person, with everything LiveMind has on them: what is open between you,
/// every conversation they were in, and what they said.
struct PersonPage: View {
    let person: Person

    @State private var talk: Talk?
    @State private var action: Actionable?
    @State private var owed: Waiting?
    @State private var settled: Set<String> = []
    @State private var nudged: Set<Waiting.ID> = []
    @State private var allSaid = false

    private var first: String { person.name.components(separatedBy: " ").first ?? person.name }
    private var talks: [Talk] { Talk.with(person) }

    private var todos: [Todo] {
        let actions = Mock.actionables.filter { $0.people.contains(person) }.map(Todo.action)
        let owed = Mock.waiting.filter { $0.person == person }.map(Todo.owed)
        let flags = talks.flatMap { t in t.memory.flags.filter { !$0.done }.map { Todo.flag($0, t) } }
        return (actions + flags + owed).filter { !settled.contains($0.id) }
    }

    /// What they said, in the order they said it.
    private var said: [Said] {
        talks.reversed().flatMap { t in
            t.memory.transcript.filter { $0.speaker == person }.map { Said(line: $0, talk: t) }
        }
    }

    private var together: String {
        let m = talks.reduce(0) { $0 + $1.memory.seconds / 60 }
        return m >= 60 ? (m % 60 == 0 ? "\(m / 60)h" : "\(m / 60)h \(m % 60)m") : "\(m)m"
    }

    var body: some View {
        let talks = talks
        let todos = todos
        let said = said
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Avatar(person: person, size: 84)
                Text(person.name)
                    .font(.display(30))
                    .tracking(-0.9)
                    .foregroundStyle(LM.ink)
                    .padding(.top, 16)
                    .accessibilityAddTraits(.isHeader)
                Text(person.relation)
                    .font(.lm(.callout))
                    .foregroundStyle(LM.ink2)
                    .padding(.top, 4)

                HStack(spacing: 0) {
                    fact("\(talks.count)", "conversations")
                    Rectangle().fill(LM.hairline).frame(width: 0.5, height: 30)
                    fact(together, "together")
                    Rectangle().fill(LM.hairline).frame(width: 0.5, height: 30)
                    fact(talks.first?.day.title ?? "Never", "last spoke")
                }
                .padding(.vertical, 16)
                .softCard(radius: 24)
                .padding(.top, 20)

                if !todos.isEmpty {
                    PageSection("Open with \(first)") {
                        TodoList(todos: todos, onOpen: open)
                    }
                    .transition(.opacity)
                }

                if !talks.isEmpty {
                    PageSection("Conversations") {
                        TalkRows(talks: talks, raised: true) { talk = $0 }
                    }
                }

                if !said.isEmpty {
                    PageSection("What \(first) said") {
                        SaidList(said: said, all: $allSaid) { talk = $0 }
                    }
                }
            }
            .padding(.horizontal, LM.page)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(LM.paper.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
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

    private func fact(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.lm(.headline, .medium))
                .foregroundStyle(LM.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .font(.lm(.footnote))
                .foregroundStyle(LM.ink3)
        }
        .frame(maxWidth: .infinity)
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

// MARK: - People

/// Everyone LiveMind has heard you with. A person opens their page.
struct PeopleView: View {
    var onBack: () -> Void
    @State private var open: Person?
    @Environment(LiveLog.self) private var log

    var body: some View {
        NavigationStack {
            ScrollView {
                // Anyone added from a "new voice" prompt comes first: they are the newest.
                let people = log.joined.reversed() + People.all
                // One card of rows, the same row every other list in the app uses.
                VStack(spacing: 0) {
                    ForEach(people) { p in
                        Button {
                            Haptics.soft()
                            open = p
                        } label: {
                            HStack(spacing: 12) {
                                Avatar(person: p, size: 44)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(p.name)
                                        .font(.lm(.callout, .medium))
                                        .foregroundStyle(LM.ink)
                                        .lineLimit(1)
                                    Text(p.relation)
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
                        .buttonStyle(.plain)
                        if p.id != people.last?.id {
                            Rectangle().fill(LM.hairline).frame(height: 0.5)
                                .padding(.leading, LM.page + 44 + 12).padding(.trailing, LM.page)
                        }
                    }
                }
                .softCard(radius: 24)
                .padding(.horizontal, LM.page)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .background(LM.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { BackItem(title: "People", action: onBack) }
            .navigationDestination(item: $open) { PersonPage(person: $0) }
        }
    }
}

// MARK: - Digests

/// Every day's digest, newest first. A day opens its write-up.
struct DigestsView: View {
    let days: [DayDigest]
    var onBack: () -> Void
    /// Hand a day to Ask, once its page has closed.
    var onAsk: (DayDigest) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(days.reversed()) { day in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(day.title)
                                .font(.lm(.title3, .semibold))
                                .foregroundStyle(LM.ink)
                            // "Wednesday · Dec 9", not "Wednesday · Wednesday, Dec 9".
                            Text(day.date.hasPrefix(day.title + ", ")
                                 ? String(day.date.dropFirst(day.title.count + 2))
                                 : day.date)
                                .font(.lm(.subheadline))
                                .foregroundStyle(LM.ink3)
                        }
                        .padding(.top, 32)
                        .padding(.bottom, 16)
                        DigestRow(day: day, onAsk: { onAsk(day) }, labelled: false)
                    }
                }
                .padding(.horizontal, LM.page)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .background(LM.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { BackItem(title: "Digest", action: onBack) }
        }
    }
}
