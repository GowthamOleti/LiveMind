import SwiftUI

// MARK: - Model

/// A point in the user's week. LiveMind reads the clock, location, calendar and
/// what it has heard, and decides the one thing that matters right now.
/// The app ships five of these so the demo can jump between them.
struct Moment: Identifiable, Hashable {
    let id: String
    let menuLabel: String
    let day: String          // "Friday"
    let date: String         // "Fri 11 Dec"
    let clock: String        // "8:02 AM"
    let mode: String         // "Workday"
    let greeting: String
    let line: String         // one sentence about the whole day
    let hero: Hero
    let beats: [Beat]
    let ahead: [Ahead]

    static func == (a: Moment, b: Moment) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

struct Hero {
    let eyebrow: String
    let lead: String         // "Leave by"
    let big: String          // "8:25"
    let detail: String
    let minutesLeft: Int?    // countdown; nil hides it
    let window: Int          // minutes the countdown started from
    let visual: Visual
    let why: [String]
    let primary: (String, String)        // label, symbol
    let primaryDone: String
    let secondary: (String, String)?

    enum Visual {
        case route(from: String, to: String, minutes: Int, slowStart: Double, slowEnd: Double)
        case flight(code: String, from: String, fromTime: String, to: String, toTime: String, seat: String)
        case scene(Illo, caption: String)
        case rhythm(title: String, days: [Bool], today: Int)
    }
}

struct Beat: Identifiable {
    let id = UUID()
    let time: String
    let title: String
    let note: String
    let symbol: String
    var state: State = .next
    var people: [Person] = []
    enum State { case past, now, next }
}

struct Ahead: Identifiable {
    let id = UUID()
    let when: String
    let title: String
    let note: String
    let art: Illo
}

enum Moments {
    /// The inbox as it stands at a moment. What hasn't come up yet, or is
    /// already dealt with by then, drops out, and due labels follow the day.
    static func inbox(_ items: [Actionable], at moment: Moment) -> [Actionable] {
        let gone: [String: [String]] = [
            "fri-am": ["Write the home PRD", LiveLog.actionTitle],
            "fri-pm": ["Send Kunal"],
            "sat-pm": ["Send Kunal", "Take Meera"],
            "sun-am": ["Send Kunal", "Take Meera"],
            "sun-noon": ["Send Kunal", "Take Meera"]
        ]
        let sunday = ["Flight to Kochi": "Today, 2:15 PM", "Write the home PRD": "Due tomorrow", "Book a stay": "Tonight – Tue"]
        let due: [String: [String: String]] = [
            "sat-pm": ["Flight to Kochi": "Tomorrow, 2:15 PM"],
            "sun-am": sunday,
            "sun-noon": sunday
        ]
        return items
            .filter { item in !(gone[moment.id] ?? []).contains { item.title.hasPrefix($0) } }
            .map { item in
                var copy = item
                if let when = due[moment.id]?.first(where: { item.title.hasPrefix($0.key) })?.value { copy.when = when }
                return copy
            }
    }

    static let workday = Moment(
        id: "fri-am", menuLabel: "Friday, 8:02 AM", day: "Friday", date: "Fri 11 Dec", clock: "8:02 AM",
        mode: "Workday", greeting: "Good morning, Gowtham",
        line: "Three meetings, a call with Meera, then gym.",
        hero: Hero(
            eyebrow: "Leave for work",
            lead: "Leave by", big: "8:25",
            detail: "Silk Board is slow this morning. It's 38 minutes to the office, so you'll walk into standup at 9:03.",
            minutesLeft: 23, window: 45,
            visual: .route(from: "Home", to: "CRED HQ", minutes: 38, slowStart: 0.38, slowEnd: 0.66),
            why: ["Traffic +14 min", "Standup at 9:00", "Your usual: 8:40"],
            primary: ("Start route", "car.fill"), primaryDone: "Route started · in by 9:03",
            secondary: ("Tell standup", "text.bubble")),
        beats: [
            Beat(time: "8:25", title: "Leave for the office", note: "Your weekday rhythm", symbol: "car", state: .now),
            Beat(time: "9:00", title: "Standup", note: "From your calendar", symbol: "person.3"),
            Beat(time: "11:00", title: "Design sync", note: "Daniel wants the PRD direction", symbol: "rectangle.on.rectangle", people: [People.daniel, People.anmol]),
            Beat(time: "1:15", title: "Call with Meera", note: "She'll ask about Saturday", symbol: "phone", people: [People.meera]),
            Beat(time: "6:30", title: "Gym", note: "Mon Wed Fri · 3 weeks running", symbol: "dumbbell"),
            Beat(time: "9:30", title: "Pack for Kochi", note: "You fly Sunday at 2:05", symbol: "suitcase"),
        ],
        ahead: [
            Ahead(when: "Sat · 8 PM", title: "Date with Meera", note: "Toit rooftop, table held", art: .date),
            Ahead(when: "Sun · 11:45 AM", title: "Leave for the airport", note: "6E 6331 to Kochi", art: .flight),
            Ahead(when: "Sun · 3:30 PM", title: "Rahul picks you up", note: "Arrivals, Gate 2", art: .kochi),
        ])

    /// Mid-meeting: the live widget on Home has something to follow.
    static let meeting = Moment(
        id: "fri-meeting", menuLabel: "Friday, 3:24 PM", day: "Friday", date: "Fri 11 Dec", clock: "3:24 PM",
        mode: "In a meeting", greeting: "Good afternoon, Gowtham",
        line: "Roadmap sync until 3:45, then gym at 6.",
        hero: workday.hero, beats: workday.beats, ahead: workday.ahead)

    static let gym = Moment(
        id: "fri-pm", menuLabel: "Friday, 6:05 PM", day: "Friday", date: "Fri 11 Dec", clock: "6:05 PM",
        mode: "Wind down", greeting: "Good evening, Gowtham",
        line: "Work's done. Gym, then pack for Kochi.",
        hero: Hero(
            eyebrow: "Your Friday rhythm",
            lead: "Gym at", big: "6:30",
            detail: "Three Fridays in a row. Cult Indiranagar is 9 minutes away, so leave by 6:18 to keep the streak.",
            minutesLeft: 13, window: 30,
            visual: .rhythm(title: "This week", days: [true, false, true, false, false, false, false], today: 4),
            why: ["9 min away", "Streak · 3 weeks", "Leg day"],
            primary: ("On my way", "figure.run"), primaryDone: "Logged · see you at 6:30",
            secondary: ("Skip today", "moon")),
        beats: [
            Beat(time: "11:00", title: "Design sync", note: "Notes saved · 2 flags", symbol: "rectangle.on.rectangle", state: .past),
            Beat(time: "1:15", title: "Call with Meera", note: "Saturday is on", symbol: "phone", state: .past, people: [People.meera]),
            Beat(time: "6:30", title: "Gym", note: "Mon Wed Fri · 3 weeks running", symbol: "dumbbell", state: .now),
            Beat(time: "9:30", title: "Pack for Kochi", note: "4 things you said you'd bring", symbol: "suitcase"),
        ],
        ahead: workday.ahead)

    static let date = Moment(
        id: "sat-pm", menuLabel: "Saturday, 7:20 PM", day: "Saturday", date: "Sat 12 Dec", clock: "7:20 PM",
        mode: "Date night", greeting: "Good evening, Gowtham",
        line: "Tonight is you and Meera. All booked.",
        hero: Hero(
            eyebrow: "Date with Meera",
            lead: "Leave by", big: "7:35",
            detail: "Your rooftop table at Toit is at 8. The lilies are ready at Ferns on the way, a 4 minute detour.",
            minutesLeft: 15, window: 30,
            visual: .scene(.date, caption: "Toit rooftop · table for 2 · 8 PM"),
            why: ["Lilies on the way", "22 min drive", "She's free from 7:30"],
            primary: ("Start route", "car.fill"), primaryDone: "Route started · lilies first",
            secondary: ("Text Meera", "heart")),
        beats: [
            Beat(time: "7:35", title: "Leave for Toit", note: "Pick up lilies at Ferns", symbol: "car", state: .now),
            Beat(time: "8:00", title: "Dinner with Meera", note: "Rooftop, railing table", symbol: "wineglass", people: [People.meera]),
            Beat(time: "10:30", title: "Last call to pack", note: "You fly tomorrow at 2:05", symbol: "suitcase"),
        ],
        ahead: Array(workday.ahead.dropFirst()))

    static let sunday = Moment(
        id: "sun-am", menuLabel: "Sunday, 8:30 AM", day: "Sunday", date: "Sun 13 Dec", clock: "8:30 AM",
        mode: "Slow Sunday", greeting: "Morning, Gowtham",
        line: "Nothing needs you until 11:45.",
        hero: Hero(
            eyebrow: "Free until 11:45",
            lead: "Nothing until", big: "11:45",
            detail: "Take the morning. The courts at Play Arena are open at 9 if you want a quick game before the airport.",
            minutesLeft: nil, window: 1,
            visual: .rhythm(title: "Badminton", days: [false, true, false, true, false, false, false], today: 6),
            why: ["3 hr free", "Court open at 9", "Packed · 4 of 4"],
            primary: ("Book a court", "figure.badminton"), primaryDone: "Court 3 · 9:00 AM",
            secondary: ("Just rest", "cup.and.saucer")),
        beats: [
            Beat(time: "9:00", title: "Badminton, if you like", note: "Play Arena has a court", symbol: "figure.badminton", state: .now),
            Beat(time: "11:45", title: "Leave for the airport", note: "Hebbal is usually slow", symbol: "car"),
            Beat(time: "1:35", title: "Boarding · 6E 6331", note: "Terminal 1 · seat 14A", symbol: "airplane"),
            Beat(time: "3:30", title: "Land in Kochi", note: "Rahul is picking you up", symbol: "mappin", people: [People.rahul]),
        ],
        ahead: [
            Ahead(when: "Sun · 3:30 PM", title: "Rahul picks you up", note: "Arrivals, Gate 2", art: .kochi),
            Ahead(when: "Mon · 10 AM", title: "PRD to Daniel", note: "Leadership review", art: .mail),
        ])

    static let flight = Moment(
        id: "sun-noon", menuLabel: "Sunday, 11:12 AM", day: "Sunday", date: "Sun 13 Dec", clock: "11:12 AM",
        mode: "Flight day", greeting: "Time to go, Gowtham",
        line: "Kochi today. You're checked in.",
        hero: Hero(
            eyebrow: "Flight to Kochi",
            lead: "Leave by", big: "11:45",
            detail: "Hebbal is slow, so the drive is 58 minutes. You'll reach T1 at 12:43, with time for coffee before boarding at 1:35.",
            minutesLeft: 33, window: 60,
            visual: .flight(code: "6E 6331", from: "BLR", fromTime: "2:05 PM", to: "COK", toTime: "3:15 PM", seat: "14A"),
            why: ["Hebbal +18 min", "Checked in", "Bag drop till 1:20"],
            primary: ("Book a cab", "car.fill"), primaryDone: "Uber · 6 min away",
            secondary: ("Tell Rahul", "paperplane")),
        beats: [
            Beat(time: "11:45", title: "Leave for the airport", note: "58 min · Hebbal is slow", symbol: "car", state: .now),
            Beat(time: "12:43", title: "Reach Terminal 1", note: "Bag drop closes 1:20", symbol: "building.columns"),
            Beat(time: "1:35", title: "Boarding · 6E 6331", note: "Gate 14 · seat 14A", symbol: "airplane"),
            Beat(time: "3:30", title: "Rahul at arrivals", note: "He knows your flight", symbol: "mappin", people: [People.rahul]),
        ],
        ahead: [
            Ahead(when: "Mon · 10 AM", title: "PRD to Daniel", note: "Leadership review", art: .mail),
        ])

    static let all = [workday, meeting, gym, date, sunday, flight]
}

// MARK: - Header

/// The top of Home: the date, a hello, and a sentence about the day.
/// The date opens a menu that jumps to another moment of the week,
/// and to the states that only this prototype can force.
struct NowHeader: View {
    var moment: Moment
    var line: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            greeting
            Text(line)
                .font(.lm(.subheadline))
                .foregroundStyle(LM.ink2)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .contentTransition(.opacity)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "Good morning, Gowtham": the hello in ink, the name a shade quieter.
    private var greeting: some View {
        let parts = moment.greeting.split(separator: ",", maxSplits: 1).map(String.init)
        let hello = parts.count == 2 ? parts[0] + "," : moment.greeting
        let name = parts.count == 2 ? parts[1] : ""
        return Text("\(Text(hello).foregroundStyle(LM.ink))\(Text(name).foregroundStyle(LM.ink3))")
            .font(.display(22))
            .tracking(-0.6)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .contentTransition(.opacity)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The prototype's own controls: which moment LiveMind is shown at, and the
/// states it can be put in. Nothing on screen says it is there; holding down on
/// whatever it wraps (the greeting) brings it up.
struct MomentMenu<Label: View>: View {
    @Binding var moment: Moment
    @Bindable var log: LiveLog
    var onLockScreen: () -> Void
    /// What a tap on the label does. Holding it still opens the menu.
    var onTap: () -> Void = {}
    @ViewBuilder var label: () -> Label

    enum Feed: String, CaseIterable {
        case loaded = "Loaded", first = "First open", loading = "Loading", failed = "Couldn't load"
    }

    private var feed: Binding<Feed> {
        Binding(
            get: { log.fresh ? .first : log.feed == .loading ? .loading : log.feed == .failed ? .failed : .loaded },
            set: { choice in
                Haptics.selection()
                withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
                    let wasFresh = log.fresh
                    log.fresh = choice == .first
                    log.feed = choice == .loading ? .loading : choice == .failed ? .failed : .loaded
                    if choice == .first {
                        log.finished = []
                        log.ready = nil
                    }
                    // Only a change to or from first open restarts the day.
                    if log.fresh != wasFresh { log.enter(log.place, clock: log.clock) }
                }
                guard choice == .loading else { return }
                Task {
                    try? await Task.sleep(for: .seconds(3.5))
                    if log.feed == .loading { withAnimation(.snappy) { log.feed = .loaded } }
                }
            })
    }

    var body: some View {
        Menu {
            Picker("See LiveMind at", selection: Binding(
                get: { moment },
                set: { m in
                    Haptics.selection()
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) { moment = m }
                })) {
                ForEach(Moments.all) { m in
                    VStack {
                        Text(m.mode)
                        Text(m.menuLabel)
                    }
                    .tag(m)
                }
            }
            .pickerStyle(.inline)

            Section("Prototype states") {
                Picker("Home feed", selection: feed) {
                    ForEach(Feed.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.menu)
                Picker("Important", selection: Binding(
                    get: { log.important },
                    set: { style in
                        Haptics.selection()
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) { log.important = style }
                    })) {
                    ForEach(ImportantStyle.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.menu)
                Picker("Flight ticket", selection: Binding(
                    get: { log.ticket },
                    set: { style in
                        Haptics.selection()
                        log.ticket = style
                    })) {
                    ForEach(TicketStyle.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.menu)
                Button("Interrupt the capture", systemImage: "mic.slash") { log.interrupt() }
                    .disabled(log.capture != .capturing)
                Toggle("Capturing on Mac", systemImage: "laptopcomputer", isOn: $log.onMac.animation(.spring(response: 0.5, dampingFraction: 0.86)))
                Toggle("Pro plan", systemImage: "crown", isOn: Binding(get: { log.plan == .pro }, set: { log.plan = $0 ? .pro : .free }))
                Toggle("Keep audio", systemImage: "waveform", isOn: $log.keepAudio)
                Button("Show the Lock Screen", systemImage: "lock.iphone", action: onLockScreen)
            }
        } label: {
            label()
        } primaryAction: {
            // A tap is the label's own; only holding it opens the menu.
            onTap()
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens everything in Important. Hold to change the moment being shown")
    }
}

// MARK: - Hero

/// The one thing that matters right now. Black, typographic, with a visual
/// that explains *why* (the route, the flight, the streak).
struct NowCard: View {
    let moment: Moment
    @State private var done = false

    private var hero: Hero { moment.hero }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                Text(hero.eyebrow.uppercased())
                    .font(.lm(.caption, .semibold))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.5))
                Spacer()
                if let m = hero.minutesLeft {
                    HStack(spacing: 6) {
                        Circle().fill(.white).frame(width: 5, height: 5)
                            .modifier(Pulse())
                        Text("in \(m) min")
                    }
                    .font(.lm(.caption, .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .background(Capsule().fill(.white.opacity(0.12)))
                }
            }
            .padding(.bottom, 18)

            Text(hero.lead)
                .font(.lm(.title3, .medium))
                .foregroundStyle(.white.opacity(0.55))
            Text(hero.big)
                .font(.custom(Geist.family, size: 76).weight(.bold))
                .tracking(-3.5)
                .foregroundStyle(.white)
                .padding(.top, -6)
                .padding(.bottom, 6)
                .contentTransition(.numericText())

            visual
                .padding(.bottom, 18)

            Text(hero.detail)
                .font(.lm(.subheadline))
                .foregroundStyle(.white.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 14)

            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(hero.why, id: \.self) { w in
                        Text(w)
                            .font(.lm(.caption, .medium))
                            .foregroundStyle(.white.opacity(0.8))
                            .padding(.horizontal, 10)
                            .frame(height: 26)
                            .overlay(Capsule().strokeBorder(.white.opacity(0.18), lineWidth: 1))
                    }
                }
            }
            .scrollIndicators(.hidden)
            .padding(.bottom, 20)

            HStack(spacing: 8) {
                Button {
                    Haptics.success()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { done.toggle() }
                } label: {
                    Label(done ? hero.primaryDone : hero.primary.0,
                          systemImage: done ? "checkmark" : hero.primary.1)
                        .font(.lm(.subheadline, .semibold))
                        .foregroundStyle(LM.ink)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .lit(lift: 0.6)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(BrinkPressStyle())

                if let s = hero.secondary, !done {
                    Button { Haptics.light() } label: {
                        Image(systemName: s.1)
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .glassEffect(.clear.interactive(), in: .circle)
                    }
                    .buttonStyle(BrinkPressStyle())
                    .accessibilityLabel(s.0)
                    .transition(.scale.combined(with: .opacity))
                }
            }

            if let m = hero.minutesLeft {
                GeometryReader { g in
                    Capsule().fill(.white.opacity(0.12))
                        .overlay(alignment: .leading) {
                            Capsule().fill(.white)
                                .frame(width: max(4, g.size.width * CGFloat(m) / CGFloat(max(hero.window, 1))))
                        }
                }
                .frame(height: 3)
                .padding(.top, 20)
                .accessibilityHidden(true)
            }
        }
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 34, style: .continuous).fill(LM.ink)
        )
        .onChange(of: moment.id) { done = false }
    }

    @ViewBuilder private var visual: some View {
        switch hero.visual {
        case let .route(from, to, minutes, s, e):
            RouteLine(from: from, to: to, minutes: minutes, slowStart: s, slowEnd: e)
                .frame(height: 58)
        case let .flight(code, from, ft, to, tt, seat):
            FlightLine(code: code, from: from, fromTime: ft, to: to, toTime: tt, seat: seat)
        case let .scene(illo, caption):
            SceneImage(illo: illo)
                .frame(height: 150)
                .overlay(alignment: .bottomLeading) {
                    Text(caption)
                        .font(.lm(.caption, .semibold))
                        .foregroundStyle(LM.ink)
                        .padding(.horizontal, 10)
                        .frame(height: 26)
                        .glassEffect(.regular.tint(.white.opacity(0.5)), in: .capsule)
                        .padding(10)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        case let .rhythm(title, days, today):
            RhythmDots(title: title, days: days, today: today)
        }
    }
}

/// Home to destination with the slow stretch drawn heavier. A dot drifts
/// along the route so the card feels alive.
private struct RouteLine: View {
    let from: String, to: String, minutes: Int
    let slowStart: Double, slowEnd: Double

    var body: some View {
        VStack(spacing: 8) {
            TimelineView(.animation(minimumInterval: 1 / 30)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    let y = size.height / 2
                    let path = curve(in: size)
                    ctx.stroke(path, with: .color(.white.opacity(0.22)),
                               style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [2, 5]))
                    let slow = path.trimmedPath(from: slowStart, to: slowEnd)
                    ctx.stroke(slow, with: .color(.white), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    let done = path.trimmedPath(from: 0, to: slowStart)
                    ctx.stroke(done, with: .color(.white.opacity(0.7)), style: StrokeStyle(lineWidth: 2, lineCap: .round))

                    // Endpoints
                    for x in [CGFloat(6), size.width - 6] {
                        ctx.fill(Path(ellipseIn: CGRect(x: x - 5, y: y - 5, width: 10, height: 10)), with: .color(.white))
                    }
                    ctx.fill(Path(ellipseIn: CGRect(x: size.width - 6 - 2.5, y: y - 2.5, width: 5, height: 5)), with: .color(LM.ink))

                    // The drifting car
                    let p = (t.truncatingRemainder(dividingBy: 6)) / 6
                    if let pt = path.trimmedPath(from: 0, to: max(0.001, p)).currentPoint {
                        let r: CGFloat = 4 + 2 * CGFloat(abs(sin(t * 3)))
                        ctx.fill(Path(ellipseIn: CGRect(x: pt.x - r - 4, y: pt.y - r - 4, width: (r + 4) * 2, height: (r + 4) * 2)),
                                 with: .color(.white.opacity(0.15)))
                        ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 4, y: pt.y - 4, width: 8, height: 8)), with: .color(.white))
                    }
                }
            }
            .frame(height: 30)

            HStack {
                Text(from)
                Spacer()
                Text("Silk Board · slow")
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                Text("\(to) · \(minutes) min")
            }
            .font(.lm(.caption, .medium))
            .foregroundStyle(.white.opacity(0.5))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(minutes) minutes from \(from) to \(to), slow at Silk Board")
    }

    private func curve(in size: CGSize) -> Path {
        var p = Path()
        let y = size.height / 2
        p.move(to: CGPoint(x: 6, y: y))
        p.addCurve(to: CGPoint(x: size.width * 0.5, y: y),
                   control1: CGPoint(x: size.width * 0.2, y: y - 18),
                   control2: CGPoint(x: size.width * 0.32, y: y + 18))
        p.addCurve(to: CGPoint(x: size.width - 6, y: y),
                   control1: CGPoint(x: size.width * 0.68, y: y - 18),
                   control2: CGPoint(x: size.width * 0.82, y: y + 14))
        return p
    }
}

private struct FlightLine: View {
    let code: String, from: String, fromTime: String, to: String, toTime: String, seat: String

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(from).font(.lm(.title, .semibold)).tracking(-0.5)
                    Text(fromTime).font(.lm(.caption, .medium)).foregroundStyle(.white.opacity(0.5))
                }
                Spacer()
                HStack(spacing: 6) {
                    Capsule().fill(.white.opacity(0.25)).frame(height: 1)
                    Image(systemName: "airplane").font(.system(size: 14, weight: .semibold))
                    Capsule().fill(.white.opacity(0.25)).frame(height: 1)
                }
                .frame(maxWidth: 120)
                .offset(y: -8)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(to).font(.lm(.title, .semibold)).tracking(-0.5)
                    Text(toTime).font(.lm(.caption, .medium)).foregroundStyle(.white.opacity(0.5))
                }
            }
            .foregroundStyle(.white)

            HStack {
                Text(code)
                Spacer()
                Text("Seat \(seat)")
                Spacer()
                Text("Boards 1:35")
            }
            .font(.lm(.caption, .semibold))
            .foregroundStyle(.white.opacity(0.75))
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(Capsule().fill(.white.opacity(0.08)))
        }
    }
}

private struct RhythmDots: View {
    let title: String
    let days: [Bool]
    let today: Int
    private let letters = ["M", "T", "W", "T", "F", "S", "S"]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.lm(.caption2, .semibold))
                .tracking(1)
                .foregroundStyle(.white.opacity(0.45))
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(days[i] ? .white : .white.opacity(0.08))
                            if i == today {
                                Circle().strokeBorder(.white, lineWidth: 2)
                                Circle().fill(.white).frame(width: 8, height: 8).modifier(Pulse())
                            }
                            if days[i] {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(LM.ink)
                            }
                        }
                        .frame(width: 30, height: 30)
                        Text(letters[i])
                            .font(.lm(.caption2, .semibold))
                            .foregroundStyle(.white.opacity(i == today ? 1 : 0.45))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }
}

private struct Pulse: ViewModifier {
    @State private var on = false
    func body(content: Content) -> some View {
        content
            .opacity(on ? 0.35 : 1)
            .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: on)
            .onAppear { on = true }
    }
}

// MARK: - Day rail

/// The rest of today, predicted. Every beat says where it came from.
struct DayRail: View {
    let moment: Moment

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Your \(moment.day)")
                    .font(.lm(.title3, .semibold))
                    .foregroundStyle(LM.ink)
                Spacer()
                Text("Predicted")
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink3)
            }

            VStack(spacing: 0) {
                ForEach(Array(moment.beats.enumerated()), id: \.element.id) { i, b in
                    row(b, first: i == 0, last: i == moment.beats.count - 1)
                }
            }
        }
    }

    private func row(_ b: Beat, first: Bool, last: Bool) -> some View {
        let past = b.state == .past
        return HStack(alignment: .top, spacing: 14) {
            Text(b.time)
                .font(.lm(.subheadline, .semibold))
                .foregroundStyle(past ? LM.ink3 : LM.ink)
                .frame(width: 46, alignment: .trailing)
                .padding(.top, 9)

            ZStack(alignment: .top) {
                Rectangle()
                    .fill(LM.hairline)
                    .frame(width: 1.5)
                    .padding(.top, first ? 18 : 0)
                    .frame(maxHeight: last ? 18 : .infinity, alignment: .top)
                node(b)
                    .padding(.top, 12)
            }
            .frame(width: 18)

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(b.title)
                        .font(.lm(.body, b.state == .now ? .semibold : .medium))
                        .foregroundStyle(past ? LM.ink3 : LM.ink)
                        .strikethrough(past, color: LM.ink3)
                    Text(b.note)
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink2)
                }
                Spacer(minLength: 0)
                if !b.people.isEmpty {
                    AvatarStack(people: b.people, size: 24)
                        .opacity(past ? 0.5 : 1)
                }
                Image(systemName: b.symbol)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(past ? LM.ink3 : LM.ink2)
                    .frame(width: 32, height: 32)
                    .well(in: Circle(), tone: LM.surface)
            }
            .padding(.vertical, 6)
            .padding(.horizontal, b.state == .now ? 12 : 0)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(b.state == .now ? LM.surface : .clear)
            )
            .padding(.bottom, 8)
        }
    }

    @ViewBuilder private func node(_ b: Beat) -> some View {
        switch b.state {
        case .now:
            ZStack {
                Circle().fill(LM.ink.opacity(0.12)).frame(width: 18, height: 18).modifier(Pulse())
                Circle().fill(LM.ink).frame(width: 10, height: 10)
            }
        case .past:
            Circle().fill(LM.ink3).frame(width: 7, height: 7).padding(.top, 2)
        case .next:
            Circle().strokeBorder(LM.ink, lineWidth: 1.5).background(Circle().fill(.white))
                .frame(width: 9, height: 9).padding(.top, 1)
        }
    }
}
