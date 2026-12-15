import SwiftUI

/// The page behind a card with steps: everything it takes, in the order it was
/// meant. Each step is already prepared and can be done by itself: the email is
/// written, the event is filled in. It is laid out like a project, because that
/// is what it can become: "Save as project" keeps it, with its people and steps.
struct ChainPage: View {
    let item: LiveItem
    var log: LiveLog

    @Environment(\.dismiss) private var dismiss
    /// Who is on it. People can be added and taken off, as on a task.
    @State private var people: [Person]
    @State private var editPeople = 0
    /// Counts up as the people pill opens, so the page can bring it into view.
    @State private var makeRoom = 0
    /// The step that is open, ready to be done.
    @State private var opened: ChainStep?

    init(item: LiveItem, log: LiveLog) {
        self.item = item
        self.log = log
        _people = State(initialValue: item.filed.people)
    }

    private var filed: Actionable { item.filed }
    private var count: Int { item.chain.count }
    private var ticks: Set<Int> { log.stepsDone[item.id] ?? [] }
    private var done: Int { min(ticks.count, count) }
    private var running: Bool { log.chainRunning == item.id }
    private var now: Int? { running ? log.stepNow[item.id] : nil }
    private var finished: Bool { done >= count }
    private var saved: Bool { log.madeProjects.contains { $0.title == item.title } }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(item.title)
                        .font(.display(30))
                        .tracking(-0.9)
                        .foregroundStyle(LM.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(filed.detail)
                        .font(.lm(.callout))
                        .foregroundStyle(LM.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)
                    HStack(spacing: 10) {
                        // The faces open the same tray, to take someone off.
                        Button { Haptics.light(); editPeople += 1 } label: {
                            AvatarStack(people: people, size: 26)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("People on this: \(people.map(\.name).joined(separator: ", "))")
                        .accessibilityHint("Edits who is on it")
                        Text(finished ? "All \(count) steps done" : running ? "Step \(now ?? done + 1) of \(count)"
                             : done > 0 ? "\(done) of \(count) done" : "\(count) steps, all ready")
                            .font(.lm(.footnote, .medium))
                            .foregroundStyle(LM.ink2)
                            .contentTransition(.numericText())
                    }
                    .padding(.top, 14)

                    PageSection("Steps") { steps }

                    // Above what follows, so the people tray opens over it.
                    PageSection("People") { peopleSection }
                        .id("people")
                        .zIndex(2)

                    PageSection("Heard in") { heard }
                }
                .padding(.horizontal, LM.page)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .onChange(of: makeRoom) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) {
                    proxy.scrollTo("people", anchor: UnitPoint(x: 0.5, y: 0.12))
                }
            }
            }
            .scrollIndicators(.hidden)
            .background(LM.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .tint(LM.ink)
                        .accessibilityLabel("Close")
                }
            }
            .safeAreaBar(edge: .bottom) { bar }
        }
        .tint(LM.ink)
        .sheet(item: $opened) { step in
            ReadySheet(step: step, count: count, done: ticks.contains(step.id)) {
                log.tick(step, key: item.id, of: item.chain) { log.setDone(item.id) }
            }
        }
    }

    // MARK: Steps

    /// One card, one row a step. Each is ready, with its own button.
    private var steps: some View {
        ReadyList(steps: item.chain, done: ticks, now: now) { opened = $0 }
            .padding(.vertical, 8)
            .padding(.horizontal, LM.page)
            .frame(maxWidth: .infinity, alignment: .leading)
            .softCard(radius: 24)
    }

    // MARK: People

    /// Who is on it, and the pill that opens into people to add: the same one
    /// as on a task.
    private var peopleSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(people) { p in
                HStack(spacing: 14) {
                    Avatar(person: p, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.name)
                            .font(.lm(.headline))
                            .foregroundStyle(LM.ink)
                        Text(p.relation)
                            .font(.lm(.footnote))
                            .foregroundStyle(LM.ink2)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 8)
                }
                .transition(.mfBlur(.liveMind, radius: 6, scale: 0.9))
            }
            AddPeople(choices: People.all.filter { !people.contains($0) }.prefix(4).map { AddPeople.Choice(person: $0) },
                      people: people, editRequests: editPeople,
                      onOpen: { makeRoom += 1 },
                      onAdd: { new in
                          withAnimation(MFTheme.liveMind.spring(.pop)) { people += new }
                      },
                      onRemove: { gone in
                          withAnimation(MFTheme.liveMind.spring(.snap)) { people.removeAll { gone.contains($0) } }
                      })
        }
    }

    // MARK: Where it came from

    private var heard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("“\(item.said)”")
                .font(.lm(.callout))
                .foregroundStyle(LM.ink)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                if let speaker = item.speaker { AvatarStack(people: [speaker], size: 22) }
                Text([item.speaker?.name.components(separatedBy: " ").first ?? "You", filed.sourceLine]
                    .joined(separator: " · "))
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink2)
                    .lineLimit(1)
            }
        }
        .padding(LM.page)
        .frame(maxWidth: .infinity, alignment: .leading)
        .softCard(radius: 24)
    }

    // MARK: Actions

    /// Two buttons, the same size: do the steps, or keep them as a project.
    private var bar: some View {
        HStack(spacing: 10) {
            Button { log.runChain(item) } label: {
                HStack(spacing: 8) {
                    Image(systemName: finished ? "checkmark" : "sparkle")
                        .font(.system(size: 15, weight: .semibold))
                        .contentTransition(.symbolEffect(.replace))
                    Text(finished ? "Done" : running ? "Doing" : "Do it")
                        .contentTransition(.opacity)
                }
                .font(.lm(.headline))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .lit(.ink, lift: 0.6)
                .opacity(running && !finished ? 0.6 : 1)
            }
            .buttonStyle(DetailPressStyle())
            .disabled(running || finished)

            Button {
                guard !saved else { return }
                Haptics.success()
                withAnimation(.snappy) { log.makeProject(from: item, people: people) }
            } label: {
                HStack(spacing: 7) {
                    // Words alone until it is saved; then a tick says so.
                    if saved {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .semibold))
                            .transition(.scale(scale: 0.4).combined(with: .opacity))
                    }
                    Text(saved ? "Saved" : "Save as project")
                        .contentTransition(.opacity)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .font(.lm(.headline))
                .foregroundStyle(LM.ink)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
            }
            .glassEffect(.regular.tint(.white.opacity(0.6)).interactive(), in: .capsule)
            .accessibilityHint(saved ? "It is in Projects" : "Keeps this, with its steps, in Projects")
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }
}
