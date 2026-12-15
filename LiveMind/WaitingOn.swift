import SwiftUI

// MARK: - Model

/// Someone to get in touch with. Important is the task; this is the person: a
/// call to make, a meeting to set up, or something they said they would send.
struct Waiting: Identifiable, Hashable {
    /// How it gets done.
    enum Kind {
        /// They owe you something. LiveMind has a nudge ready.
        case nudge
        /// Something to set up with them. LiveMind has the invite ready.
        case invite
        /// Yours to do, away from the app: a call. You tick it off after.
        case yours
    }

    let id = UUID()
    let person: Person
    /// What it is, in a few words.
    let title: String
    /// The words it came from, as they were heard.
    let quote: String
    /// Where and when it was said.
    let heard: String
    /// When it is due, as a row has room for it.
    let due: String
    /// Past the day they named.
    var late = false
    /// The message LiveMind has ready. For something that is yours to do, what
    /// it knows that helps.
    let nudge: String
    var kind: Kind = .nudge

    var name: String { person.name.components(separatedBy: " ").first ?? person.name }
}

extension Mock {
    /// Each one is a line from a memory in the week: the receipt.
    static let waiting: [Waiting] = [
        Waiting(person: People.priya, title: "Call for her birthday",
                quote: "Don't forget, Priya's birthday is on Friday. Call her before dinner.",
                heard: "Dinner with Meera · Tuesday",
                due: "Today",
                nudge: "She turns 30 today. She's at work till 6, so try after 7.",
                kind: .yours),
        Waiting(person: People.daniel, title: "Set up a 1:1",
                quote: "Let's find half an hour next week to talk about your growth plan.",
                heard: "Weekly planning with Daniel · Monday",
                due: "This week",
                nudge: "Hi Daniel, does Tuesday at 11 work for our 1:1? I've held 30 minutes.",
                kind: .invite),
        Waiting(person: People.aradhana, title: "Review guidelines",
                quote: "I'll send the review guidelines over by Thursday.",
                heard: "Partner call with Apple · Wednesday",
                due: "1 day late", late: true,
                nudge: "Hi Aradhana, could you send the review guidelines today?"),
        Waiting(person: People.rahul, title: "Airport pickup in Kochi",
                quote: "I'll pick you up from COK, don't book anything.",
                heard: "Call with Rahul · Yesterday, 10:40 PM",
                due: "On Sunday",
                nudge: "Hi Rahul, I land in Kochi around 3 on Sunday. Still good to pick me up?")
    ]

    /// Everything of this kind, with what Home leaves to a project's own page.
    static let owed: [Waiting] = waiting + [
        Waiting(person: People.anmol, title: "Visuals for the one-pager",
                quote: "I'll send you the visuals for it on Sunday.",
                heard: "Design sync · Today, 11:31 AM",
                due: "Due Sunday",
                nudge: "Hi Anmol, still good to send the one-pager visuals on Sunday?")
    ]
}

// MARK: - Home section

/// Home's Follow up: the people to get in touch with, one line each. The
/// circle ticks one off, like a to-do. The row opens what was said.
struct WaitingOnSection: View {
    let items: [Waiting]
    var nudged: Set<Waiting.ID>
    var onOpen: (Waiting) -> Void
    /// Ticked off, and the tick has had its moment.
    var onDone: (Waiting) -> Void

    /// Ticked, and about to leave. A second tap in that moment takes it back.
    @State private var ticked: Set<Waiting.ID> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Follow up")
                    .font(.lm(.title3, .semibold))
                    .foregroundStyle(LM.ink)
                Rolling("\(items.count)", size: 20)
                    .font(.lm(.title3, .semibold))
                    .foregroundStyle(LM.ink3)
                Spacer()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Follow up, \(items.count)")
            .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                ForEach(items) { item in
                    let done = ticked.contains(item.id)
                    Button { onOpen(item) } label: {
                        WaitingRow(item: item, nudged: nudged.contains(item.id), done: done)
                    }
                    .buttonStyle(MFRowHighlight(t: .liveMind, fill: LM.surface))
                    // The circle is its own button, on top of the row's.
                    .overlay(alignment: .trailing) {
                        Button { tick(item) } label: {
                            CheckDot(on: done)
                                .frame(width: 48, height: 52)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(done ? "Done. Undo" : "Mark \(item.title) as done")
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
            .padding(6)
            .softCard(radius: 28)
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.86), value: items.map(\.id))
    }

    private func tick(_ item: Waiting) {
        if ticked.contains(item.id) {
            Haptics.light()
            withAnimation(.snappy) { _ = ticked.remove(item.id) }
            return
        }
        Haptics.success()
        withAnimation(.snappy) { _ = ticked.insert(item.id) }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(900))
            guard ticked.contains(item.id) else { return }
            onDone(item)
            ticked.remove(item.id)
        }
    }
}

private struct WaitingRow: View {
    let item: Waiting
    var nudged: Bool
    var done: Bool

    var body: some View {
        HStack(spacing: 12) {
            Avatar(person: item.person, size: 40)
                .opacity(done ? 0.45 : 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.lm(.headline, .medium))
                    .foregroundStyle(done ? LM.ink3 : LM.ink)
                    .strikethrough(done, color: LM.ink3)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(item.name)
                    Text("·")
                    Text(nudged ? (item.kind == .invite ? "Invited" : "Nudged") : item.due)
                        .foregroundStyle(item.late && !nudged && !done ? LM.ink : LM.ink3)
                        .contentTransition(.opacity)
                }
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink3)
                .lineLimit(1)
            }
            Spacer(minLength: 8)
            // Room for the circle, which sits over the row as a button of its own.
            Color.clear.frame(width: 30, height: 24)
        }
        .padding(10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.title). \(item.name), \(nudged ? "nudged" : item.due)")
        .accessibilityHint("Shows what was said")
    }
}

// MARK: - The receipt

/// One of them: what was said and where, what LiveMind has ready (a nudge, an
/// invite, or what it knows about a call that is yours to make), and how it ends.
struct WaitingSheet: View {
    let item: Waiting
    var onNudge: () -> Void
    var onGotIt: () -> Void

    private enum Stage { case draft, sending, sent }

    @Environment(\.dismiss) private var dismiss
    @State private var stage: Stage
    @State private var burst = MFBurst()
    /// A reminder was asked for, on something that is yours to do.
    @State private var reminded = false

    init(item: Waiting, nudged: Bool, onNudge: @escaping () -> Void, onGotIt: @escaping () -> Void) {
        self.item = item
        self.onNudge = onNudge
        self.onGotIt = onGotIt
        _stage = State(initialValue: nudged ? .sent : .draft)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            bar
            heading
                .padding(.top, 18)
            said
                .padding(.top, 26)
            nudge
                .padding(.top, 16)
            Spacer(minLength: 16)
            actions
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 20)
        .padding(.bottom, 6)
        .background(.white)
        .presentationDetents([.height(470)])
        .presentationBackground(Color.white)
        .presentationCornerRadius(40)
    }

    private var bar: some View {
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
            Text("Follow up")
                .font(.lm(.callout, .medium))
                .foregroundStyle(LM.ink2)
            Spacer()
            Color.clear.frame(width: 36, height: 36)
        }
    }

    private var heading: some View {
        HStack(spacing: 14) {
            Avatar(person: item.person, size: 48)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.display(24))
                    .tracking(-0.6)
                    .foregroundStyle(LM.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                HStack(spacing: 6) {
                    Text(item.name)
                    Text("·")
                    Text(item.due).foregroundStyle(item.late ? LM.ink : LM.ink2)
                }
                .font(.lm(.subheadline))
                .foregroundStyle(LM.ink2)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    /// The receipt: their words, and the memory they came from.
    private var said: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "waveform").font(.lm(.caption2, .semibold))
                Text(item.heard).font(.lm(.footnote, .medium))
            }
            .foregroundStyle(LM.ink3)
            Text("“\(item.quote)”")
                .font(.lm(.callout, .medium))
                .lineSpacing(2)
                .foregroundStyle(LM.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(LM.surface, in: UnevenRoundedRectangle(
                    topLeadingRadius: 22, bottomLeadingRadius: 6, bottomTrailingRadius: 22, topTrailingRadius: 22,
                    style: .continuous))
        }
        .padding(.trailing, 44)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// What LiveMind would send, in your voice. For a call that is yours to
    /// make there is nothing to send: it says what it knows that helps.
    @ViewBuilder private var nudge: some View {
        if item.kind == .yours {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "sparkle")
                    .font(.system(size: 12, weight: .semibold))
                Text(item.nudge)
                    .font(.lm(.callout))
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(LM.ink2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 4)
            .accessibilityElement(children: .combine)
        } else {
            draft
        }
    }

    private var draft: some View {
        VStack(alignment: .trailing, spacing: 8) {
            Text(item.nudge)
                .font(.lm(.callout, .medium))
                .lineSpacing(2)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(LM.ink, in: UnevenRoundedRectangle(
                    topLeadingRadius: 22, bottomLeadingRadius: 22, bottomTrailingRadius: 6, topTrailingRadius: 22,
                    style: .continuous))
            HStack(spacing: 4) {
                if stage == .sent {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .transition(.opacity.combined(with: .scale(scale: 0.5)))
                }
                Text(stage == .sent ? "Sent" : "Draft")
                    .font(.lm(.footnote, .medium))
                    .contentTransition(.opacity)
            }
            .foregroundStyle(LM.ink3)
        }
        .padding(.leading, 44)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .accessibilityElement(children: .combine)
    }

    /// What the black key says before, while and after.
    private var keyWords: (String, String, String) {
        item.kind == .invite ? ("Send invite", "Sending", "Invited") : ("Send nudge", "Sending", "Nudged")
    }

    @ViewBuilder private var actions: some View {
        if item.kind == .yours {
            // Calls are made outside LiveMind. Here it is only ticked off.
            HStack(spacing: 10) {
                Button(action: gotIt) {
                    Label("Mark as done", systemImage: "checkmark")
                        .font(.lm(.headline))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .lit(.ink, lift: 0.6)
                }
                .buttonStyle(DetailPressStyle())
                .accessibilityHint("Takes it off the list")

                Button {
                    Haptics.light()
                    withAnimation(.snappy) { reminded = true }
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(900))
                        dismiss()
                    }
                } label: {
                    Label(reminded ? "At 7 PM" : "Remind me", systemImage: reminded ? "checkmark" : "bell")
                        .font(.lm(.headline))
                        .foregroundStyle(LM.ink)
                        .padding(.horizontal, 20)
                        .frame(height: 56)
                        .well(tone: LM.surface)
                        .contentTransition(.opacity)
                }
                .buttonStyle(DetailPressStyle())
                .disabled(reminded)
            }
        } else {
            HStack(spacing: 10) {
                Button(action: send) {
                    HStack(spacing: 8) {
                        MFIcon(name: stage == .sent ? "check" : stage == .sending ? "spinner" : "send", t: .liveMind)
                        MFMorphText(stage == .sent ? keyWords.2 : stage == .sending ? keyWords.1 : keyWords.0,
                                    t: .liveMind, roll: .none, em: 17)
                    }
                    .font(.lm(.headline))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .lit(.ink, lift: 0.6)
                }
                .buttonStyle(DetailPressStyle())
                .disabled(stage != .draft)
                // Sparks off the button's edge once it has gone.
                .background {
                    MFFlourishLayer(burst: burst, t: .liveMind, outer: true, radius: 28)
                        .padding(-MFFlourish.reach)
                }
                .accessibilityLabel(stage == .sent ? keyWords.2 : "\(keyWords.0) to \(item.name)")

                Button(action: gotIt) {
                    Label(item.kind == .invite ? "Done" : "Got it", systemImage: "checkmark")
                        .font(.lm(.headline))
                        .foregroundStyle(LM.ink)
                        .padding(.horizontal, 20)
                        .frame(height: 56)
                        .well(tone: LM.surface)
                }
                .buttonStyle(DetailPressStyle())
                .accessibilityHint("It is settled. Takes it off the list")
            }
        }
    }

    private func send() {
        guard stage == .draft else { return }
        Haptics.medium()
        stage = .sending
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(750))
            withAnimation(.snappy) { stage = .sent }
            burst.done()
            Haptics.success()
            onNudge()
            try? await Task.sleep(for: .milliseconds(1500))
            dismiss()
        }
    }

    private func gotIt() {
        Haptics.success()
        onGotIt()
        dismiss()
    }
}
