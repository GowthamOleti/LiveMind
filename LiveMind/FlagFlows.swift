import SwiftUI

// MARK: - What a flag can do

/// One way to deal with a flag. None of them is a single tap. Time goes through
/// Google Calendar, where you pick the slot and see the day it lands in.
/// Preparing goes to an AI app, which shows its work and waits for your OK.
enum FlagWay: Identifiable {
    case calendar(CalendarAsk)
    case agent(label: String, receipt: String, item: Actionable)

    var id: String {
        switch self {
        case .calendar(let ask): "cal-" + ask.event
        case .agent(let label, _, _): "ai-" + label
        }
    }

    var label: String {
        switch self {
        case .calendar(let ask): ask.reminder ? "Remind me" : "Block time"
        case .agent(let label, _, _): label
        }
    }
}

/// Time to hold in Google Calendar: what for, and the slots LiveMind found.
struct CalendarAsk: Identifiable, Hashable {
    var id: String { event }
    let event: String
    let why: String
    /// What goes into the event with it.
    let attach: String
    let slots: [Slot]
    /// A reminder at a moment, not a block of time.
    var reminder = false

    struct Slot: Hashable {
        let weekday: String
        let number: Int
        /// "Sunday", for the line above that day's plan.
        let dayName: String
        /// "Sun 13 Dec"
        let day: String
        let time: String
        /// Why this slot.
        let note: String
        /// That day in order, with the new event in its place.
        let agenda: [Entry]
    }

    struct Entry: Hashable {
        let time: String
        let title: String
        var new = false

        init(_ time: String, _ title: String, new: Bool = false) {
            self.time = time
            self.title = title
            self.new = new
        }
    }

    static let prd = CalendarAsk(
        event: "Write the home PRD",
        why: "Daniel wants the one-pager by Monday morning.",
        attach: "Notes from today's design sync",
        slots: [
            Slot(weekday: "Sun", number: 13, dayName: "Sunday", day: "Sun 13 Dec", time: "7 – 9 PM",
                 note: "After you land in Kochi",
                 agenda: [Entry("2:15 PM", "Flight to Kochi"),
                          Entry("3:25 PM", "Rahul picks you up"),
                          Entry("7 PM", "Write the home PRD", new: true)]),
            Slot(weekday: "Sat", number: 12, dayName: "Saturday", day: "Sat 12 Dec", time: "10 AM – 12 PM",
                 note: "A free morning, before date night",
                 agenda: [Entry("10 AM", "Write the home PRD", new: true),
                          Entry("8 PM", "Date night at Toit")]),
            Slot(weekday: "Mon", number: 14, dayName: "Monday", day: "Mon 14 Dec", time: "7 – 9 AM",
                 note: "Cutting it close to the review",
                 agenda: [Entry("7 AM", "Write the home PRD", new: true),
                          Entry("10 AM", "Leadership review")])
        ])

    static let visuals = CalendarAsk(
        event: "Look at Anmol's visuals",
        why: "They arrive Sunday, and you want them before you write the pillars.",
        attach: "Link to Anmol's file",
        slots: [
            Slot(weekday: "Sun", number: 13, dayName: "Sunday", day: "Sun 13 Dec", time: "6:30 PM",
                 note: "Once you are settled in Kochi",
                 agenda: [Entry("2:15 PM", "Flight to Kochi"),
                          Entry("3:25 PM", "Rahul picks you up"),
                          Entry("6:30 PM", "Look at Anmol's visuals", new: true)]),
            Slot(weekday: "Mon", number: 14, dayName: "Monday", day: "Mon 14 Dec", time: "8 AM",
                 note: "Before the leadership review",
                 agenda: [Entry("8 AM", "Look at Anmol's visuals", new: true),
                          Entry("10 AM", "Leadership review")])
        ],
        reminder: true)
}

extension Memory.Flag {
    /// What this flag offers. Flags are told apart by their title, the way the
    /// rest of the mock week is.
    var ways: [FlagWay] {
        func task(_ title: String) -> Actionable? { Mock.task(title) }
        switch title {
        case "The PRD for Daniel isn't on your calendar":
            var ways: [FlagWay] = [.calendar(.prd)]
            if let prd = task("Write the home PRD") {
                ways.append(.agent(label: "Prepare", receipt: "Draft ready", item: prd))
            }
            return ways
        case "Anmol's visuals arrive Sunday":
            return [.calendar(.visuals)]
        case "Kunal is waiting on you":
            if let notes = task("Send Kunal your copy notes") {
                return [.agent(label: "Draft the notes", receipt: "Notes sent", item: notes)]
            }
        case "Nothing is booked yet":
            if let date = task("Take Meera out on a date") {
                return [.agent(label: "Book both", receipt: "Booked", item: date)]
            }
        case "You said you'd message Rahul when you board":
            return [.agent(label: "Draft the message", receipt: "Set for boarding", item: .boardingNote)]
        default:
            break
        }
        return [.agent(label: action, receipt: "Done", item: .standIn(for: self))]
    }
}

private extension Actionable {
    /// The message Rahul asked for, written now and held until boarding opens.
    static let boardingNote = Actionable(
        art: .kochi, source: .conversation, when: "Sunday, 1:35 PM",
        title: "Message Rahul when you board",
        detail: "He is picking you up in Kochi and asked for a message when you board.",
        sourceLine: "Call with Rahul, Thursday 10:40 PM",
        quote: "Message me when you board.",
        primary: "Draft the message", secondary: nil,
        steps: [], people: [People.rahul], priority: 1,
        plan: AgentPlan(task: "Message Rahul when you board on Sunday",
                        actions: [
                            AgentAction(.recall, "Recalling your call with Rahul", "“Message me when you board.” · Thursday, 10:40 PM"),
                            AgentAction(.open, "Reading your IndiGo booking", "6E 6331 · boards 1:35 PM · lands 3:25 PM"),
                            AgentAction(.draft, "Writing the message", "“Boarding now. Landing 3:25 PM, see you at arrivals.”"),
                            AgentAction(.hold, "Holding it for boarding", "Sends Sunday at 1:35 PM, when boarding opens")],
                        result: "The message to Rahul is written and held until boarding opens on Sunday at 1:35 PM. Schedule it?"))

    /// A flag with no task of its own in the inbox, as something to hand off.
    static func standIn(for flag: Memory.Flag) -> Actionable {
        Actionable(art: .focus, source: .conversation, when: "",
                   title: flag.title, detail: flag.detail,
                   sourceLine: "", quote: nil,
                   primary: flag.action, secondary: nil,
                   steps: [], people: [], priority: 1)
    }
}

extension LiveLog {
    /// Where the receipt for one of a flag's ways is kept.
    func key(_ flag: Memory.Flag, _ way: FlagWay) -> String { flag.title + "|" + way.id }

    /// A flag stops needing you once everything it offered has been done.
    /// The memory's row counts the same way, so "2 open" drops as you go.
    func settled(_ flag: Memory.Flag) -> Bool {
        flag.done || flag.ways.allSatisfy { handled[key(flag, $0)] != nil }
    }
}

// MARK: - The card

/// Something LiveMind flagged in a recording, with what can be done about it.
/// Each button opens the place where it is done: Google Calendar for time, an
/// AI app for preparing. The card keeps a receipt once that is finished.
struct FlagCard: View {
    let flag: Memory.Flag
    var onAsk: () -> Void

    @Environment(LiveLog.self) private var log
    @State private var calendar: CalendarAsk?
    @State private var handoff: Handoff?

    private struct Handoff: Identifiable {
        let id: String
        let item: Actionable
        let receipt: String
    }

    private var ways: [FlagWay] { flag.ways }
    private func key(_ way: FlagWay) -> String { log.key(flag, way) }
    private func receipt(_ way: FlagWay) -> String? { flag.done ? "Done" : log.handled[key(way)] }
    private var allDone: Bool { log.settled(flag) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // The words take the flag to Ask.
            Button(action: onAsk) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: allDone ? "checkmark" : "flag.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .lit(.ink, in: Circle(), lift: 0.6)
                        .contentTransition(.symbolEffect(.replace))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(flag.title)
                            .font(.lm(.headline))
                            .foregroundStyle(LM.ink)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(flag.detail)
                            .font(.lm(.subheadline))
                            .foregroundStyle(LM.ink2)
                            .lineSpacing(2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Asks LiveMind why this was flagged")

            // Side by side when they fit, one under the other when they don't.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { actions }
                VStack(alignment: .leading, spacing: 8) { actions }
            }
            .padding(.leading, 42)
        }
        .padding(LM.page)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
        .sheet(item: $calendar) { ask in
            CalendarFlow(ask: ask) { line in
                withAnimation(.snappy) { log.handled[key(.calendar(ask))] = line }
            }
        }
        .doIt($handoff, item: { $0.item }) { h in
            withAnimation(.snappy) { log.handled[h.id] = h.receipt }
        }
    }

    @ViewBuilder private var actions: some View {
        ForEach(ways) { way in action(way) }
        if ways.count == 1, !allDone {
            Button(action: onAsk) { Text("Ask") }
                .buttonStyle(PillButtonStyle(prominent: false))
        }
    }

    @ViewBuilder private func action(_ way: FlagWay) -> some View {
        if let line = receipt(way) {
            // Done: where it went, and what came of it.
            HStack(spacing: 7) {
                mark(way)
                Text(line)
                    .font(.lm(.subheadline, .medium))
                    .foregroundStyle(LM.ink2)
                    .lineLimit(1)
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(LM.ink2)
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .background(Capsule().strokeBorder(LM.ink.opacity(0.1), lineWidth: 1))
            .fixedSize()
            .transition(.opacity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(way.label), done: \(line)")
        } else {
            Button {
                Haptics.light()
                switch way {
                case .calendar(let ask): calendar = ask
                case .agent(_, let receipt, let item): handoff = Handoff(id: key(way), item: item, receipt: receipt)
                }
            } label: {
                HStack(spacing: 8) {
                    mark(way)
                    Text(way.label)
                }
            }
            .buttonStyle(SoftPillStyle(height: 38, padding: 13))
            // Its full width or the next line: a label is never cut short.
            .fixedSize()
            .accessibilityHint(hint(way))
        }
    }

    @ViewBuilder private func mark(_ way: FlagWay) -> some View {
        switch way {
        case .calendar: GoogleCalendarMark(size: 18)
        case .agent: AIMarks()
        }
    }

    private func hint(_ way: FlagWay) -> String {
        switch way {
        case .calendar: "Opens Google Calendar to pick a time"
        case .agent: "Hands it to an AI app, which shows its work first"
        }
    }
}

/// The AI apps a task can go to, as three small marks.
struct AIMarks: View {
    var body: some View {
        HStack(spacing: -6) {
            ForEach(HandoffOption.all.prefix(3)) { option in
                Group {
                    if let logo = option.logo {
                        Image(logo)
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .foregroundStyle(option.tint)
                            .frame(width: 10, height: 10)
                    }
                }
                .frame(width: 18, height: 18)
                .lit(in: Circle(), lift: 0.6)
                .overlay(Circle().strokeBorder(LM.ink.opacity(0.1), lineWidth: 1))
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Google Calendar

/// Putting something on the calendar, in three steps: pick one of the slots
/// LiveMind found and see the day it lands in, add it, and get the event back.
struct CalendarFlow: View {
    let ask: CalendarAsk
    /// The event is on the calendar. Carries a short line for the card.
    var onAdded: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    private enum Phase: Equatable { case pick, adding(Int), added }
    @State private var phase: Phase = .pick
    @State private var chosen = 0

    private static let blue = Color(red: 0.102, green: 0.451, blue: 0.910)

    private var slot: CalendarAsk.Slot { ask.slots[chosen] }
    private var adding: Bool { if case .adding = phase { true } else { false } }
    private var steps: [String] {
        ["Checking your \(slot.dayName)", "Holding \(slot.time)", ask.reminder ? "Setting the reminder" : "Adding your notes"]
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                Group {
                    if phase == .added {
                        added.transition(.opacity.combined(with: .scale(scale: 0.96)))
                    } else {
                        picker.transition(.opacity)
                    }
                }
                .padding(.horizontal, LM.page)
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { bar }
        .background(Color.white.ignoresSafeArea())
        .presentationDetents([.large])
        .interactiveDismissDisabled(adding)
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(LM.ink)
                    .frame(width: 44, height: 44)
                    // The whole disc takes the tap, not only the glyph.
                    .contentShape(.circle)
            }
            .glassEffect(.regular.interactive(), in: .circle)
            .accessibilityLabel("Close")
            Spacer()
            HStack(spacing: 8) {
                GoogleCalendarMark(size: 20)
                Text("Google Calendar")
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink)
            }
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
    }

    // MARK: Pick

    private var picker: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(ask.event)
                .font(.display(24))
                .tracking(-0.6)
                .foregroundStyle(LM.ink)
            Text(ask.why)
                .font(.lm(.callout))
                .foregroundStyle(LM.ink2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)

            VStack(spacing: 2) {
                ForEach(ask.slots.indices, id: \.self) { i in slotRow(i) }
            }
            .padding(6)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(LM.surface))
            .padding(.top, 22)

            Text("Your \(slot.dayName)")
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)
                .contentTransition(.opacity)
                .padding(.leading, 4)
                .padding(.top, 24)
            agenda
                .padding(.top, 10)
                .id(chosen)
                .transition(.opacity)
        }
        .opacity(adding ? 0.45 : 1)
        .allowsHitTesting(!adding)
    }

    private func slotRow(_ i: Int) -> some View {
        let s = ask.slots[i]
        let on = chosen == i
        return Button {
            guard !on else { return }
            Haptics.selection()
            withAnimation(.snappy(duration: 0.28)) { chosen = i }
        } label: {
            HStack(spacing: 12) {
                VStack(spacing: -1) {
                    Text(s.weekday.uppercased())
                        .font(.lm(.caption2, .semibold))
                        .foregroundStyle(on ? Self.blue : LM.ink3)
                    Text("\(s.number)")
                        .font(.lm(.headline, .semibold))
                        .foregroundStyle(LM.ink)
                }
                .frame(width: 44, height: 44)
                .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(on ? LM.surface : .white))
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.time)
                        .font(.lm(.headline, .medium))
                        .foregroundStyle(LM.ink)
                    Text(s.note)
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink2)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                CheckDot(on: on)
            }
            .padding(.leading, 10)
            .padding(.trailing, 14)
            .padding(.vertical, 10)
            // The chosen one is lifted out of the tray.
            .background {
                if on {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(.white)
                        .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(s.day), \(s.time). \(s.note)")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// The chosen day in order, with the new event where it would sit.
    private var agenda: some View {
        VStack(spacing: 6) {
            ForEach(slot.agenda, id: \.self) { entry in
                HStack(spacing: 10) {
                    Text(entry.time)
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(entry.new ? LM.ink : LM.ink3)
                        .frame(width: 62, alignment: .trailing)
                    HStack(spacing: 10) {
                        Capsule()
                            .fill(entry.new ? Self.blue : LM.ink3.opacity(0.55))
                            .frame(width: 3, height: entry.new ? 26 : 18)
                        Text(entry.title)
                            .font(.lm(.subheadline, .medium))
                            .foregroundStyle(entry.new ? LM.ink : LM.ink2)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        if entry.new {
                            Text("New")
                                .font(.lm(.caption, .semibold))
                                .foregroundStyle(Self.blue)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: entry.new ? 54 : 42)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(entry.new ? Self.blue.opacity(0.1) : LM.surface))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(entry.time), \(entry.title)\(entry.new ? ", new" : "")")
            }
        }
    }

    // MARK: Added

    private var added: some View {
        VStack(spacing: 0) {
            GoogleCalendarMark(size: 56)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .lit(.ink, in: Circle(), lift: 0.6)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                        .offset(x: 7, y: 6)
                }
            Text(ask.reminder ? "Reminder set" : "On your calendar")
                .font(.display(24))
                .tracking(-0.6)
                .foregroundStyle(LM.ink)
                .padding(.top, 20)
            Text("\(slot.day) · \(slot.time)")
                .font(.lm(.callout))
                .foregroundStyle(LM.ink2)
                .padding(.top, 6)

            HStack(alignment: .top, spacing: 14) {
                Capsule().fill(Self.blue).frame(width: 4)
                VStack(alignment: .leading, spacing: 10) {
                    Text(ask.event)
                        .font(.lm(.headline))
                        .foregroundStyle(LM.ink)
                    line("clock", "\(slot.day), \(slot.time)")
                    line("paperclip", ask.attach)
                    if !ask.reminder { line("bell", "10 minutes before") }
                }
                Spacer(minLength: 0)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
            .padding(.top, 28)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 28)
    }

    private func line(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .medium))
                .frame(width: 16)
            Text(text)
                .font(.lm(.subheadline))
        }
        .foregroundStyle(LM.ink2)
    }

    // MARK: Bar

    private var bar: some View {
        Button {
            if phase == .added { dismiss() } else { add() }
        } label: {
            HStack(spacing: 10) {
                switch phase {
                case .pick:
                    GoogleCalendarMark(size: 16)
                        .frame(width: 26, height: 26)
                        .lit(in: Circle(), lift: 0.6)
                    Text(ask.reminder ? "Add reminder to Google Calendar" : "Add to Google Calendar")
                case .adding(let i):
                    ProgressView().controlSize(.small).tint(.white)
                    Text(steps[i])
                        .contentTransition(.opacity)
                case .added:
                    Text("Done")
                }
            }
        }
        .buttonStyle(InkPillStyle())
        .disabled(adding)
        .padding(.horizontal, LM.page)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(.white)
    }

    private func add() {
        Haptics.medium()
        let line = "\(slot.weekday) \(slot.time)"
        Task {
            for i in steps.indices {
                withAnimation(.snappy(duration: 0.25)) { phase = .adding(i) }
                try? await Task.sleep(for: .milliseconds(850))
            }
            Haptics.success()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.84)) { phase = .added }
            onAdded(line)
        }
    }
}
