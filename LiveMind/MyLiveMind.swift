import SwiftUI

// MARK: - The numbers

/// Your history with LiveMind, as this prototype tells it. The week in Memory
/// Lane is real: the days before it are made up to match.
enum History {
    static let since = "August"
    static let hoursSaved = 41
    static let handled = 128
    static let conversations = 214
    static let hoursCaptured = 96
    static let people = 31
    static let best = 23
    /// Your share of the talking.
    static let talk = 0.38

    /// Who you talk to most, in minutes.
    static let most: [(person: Person, minutes: Int)] = [
        (People.daniel, 560), (People.meera, 485), (People.anmol, 465), (People.kunal, 370)
    ]

    /// How much talking falls in each hour, 7 AM to 10 PM.
    static let hours: [Double] = [0.08, 0.22, 0.55, 0.78, 1.0, 0.62, 0.4, 0.58, 0.74, 0.82, 0.5, 0.3, 0.2, 0.34, 0.26, 0.1]
    static let firstHour = 7

    /// What comes up most, with the project it belongs to when it is one.
    static let topics: [(name: String, count: Int, project: String?)] = [
        ("Home PRD", 18, "Home PRD"), ("Memory Lane", 14, "Memory Lane launch"), ("Roadmap", 11, nil),
        ("Onboarding", 9, "Onboarding copy"), ("Hiring", 6, nil), ("Kochi", 5, "Kochi trip"), ("Date night", 3, nil)
    ]

    // MARK: The streak

    static let weeks = 18
    /// Today's square: Friday in the last week.
    static let today = (weeks - 1) * 7 + 4

    /// How much was captured on a day, 0 to 4. Nil is a day that has not come.
    static func level(_ i: Int) -> Int? {
        guard i <= today else { return nil }
        let ago = today - i
        // The week in Memory Lane, then the days that carry the streak back.
        let recent = [2, 3, 3, 4, 3, 1, 2, 3, 2, 4, 3, 2]
        if ago < recent.count { return recent[ago] }
        if ago == recent.count { return 0 }
        let h = Int((UInt64(i + 11) &* 0x9E3779B97F4A7C15) >> 58)
        let weekend = i % 7 >= 5
        let level = weekend ? (h < 34 ? 0 : 1 + h % 2) : (h < 6 ? 0 : 1 + h % 4)
        // The best run so far.
        return (40...62).contains(ago) ? max(1, level) : level
    }

    /// Days in a row up to today.
    static var streak: Int {
        var n = 0
        while let l = level(today - n), l > 0 { n += 1 }
        return n
    }

    static func date(_ i: Int) -> Date {
        let cal = Calendar(identifier: .gregorian)
        let end = cal.date(from: DateComponents(year: 2026, month: 12, day: 11)) ?? .now
        return cal.date(byAdding: .day, value: i - today, to: end) ?? end
    }

    /// The day in Memory Lane this square is, when it is one of them.
    static func digest(_ i: Int, in days: [DayDigest] = Mock.days) -> DayDigest? {
        let ago = today - i
        return (0..<days.count).contains(ago) ? days[days.count - 1 - ago] : nil
    }

    /// "Fri 11 Dec · 3 conversations · 1h 11m"
    static func caption(_ i: Int, in days: [DayDigest] = Mock.days) -> String {
        // "Thu 10 Dec": no comma, so the longest day still fits beside its button.
        let day = date(i).formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
            .replacingOccurrences(of: ",", with: "")
        if let d = digest(i, in: days) { return "\(day) · \(d.memories.count) conversations · \(d.talkLabel)" }
        guard let level = level(i), level > 0 else { return "\(day) · Nothing captured" }
        let count = [0, 1, 2, 4, 6][level]
        let minutes = level * 34 + (i * 7) % 20
        return "\(day) · \(count) conversation\(count == 1 ? "" : "s") · \(minutes >= 60 ? "\(minutes / 60)h \(minutes % 60)m" : "\(minutes)m")"
    }

    // MARK: Meetings, from the week itself

    private static var meetings: [Talk] { Talk.all.filter { !$0.memory.people.isEmpty && !$0.memory.live } }
    static var longest: Talk? { meetings.max { $0.memory.seconds < $1.memory.seconds } }
    static var shortest: Talk? { meetings.min { $0.memory.seconds < $1.memory.seconds } }
}

// MARK: - Colour

/// Colour, for the places that get to be bright: this page's numbers and a
/// trip's ticket, road and weather. The rest of the app keeps to ink. These
/// are the Tide's own blue and violet, with the green and warm sets it comes in.
enum Hue {
    case blue, violet, green, warm

    /// The strong one: numbers, icons and bars.
    var deep: Color {
        switch self {
        case .blue: Color(tideHex: 0x2A5BC4)
        case .violet: Color(tideHex: 0x5A52CE)
        case .green: Color(tideHex: 0x08805F)
        case .warm: Color(tideHex: 0xD9481C)
        }
    }

    /// Its lighter partner, for the far end of a bar.
    var light: Color {
        switch self {
        case .blue: Color(tideHex: 0x12AAEB)
        case .violet: Color(tideHex: 0xA896F4)
        case .green: Color(tideHex: 0x1FC4AE)
        case .warm: Color(tideHex: 0xFFB23F)
        }
    }

    /// A bar in this colour, strong end first.
    var bar: LinearGradient {
        LinearGradient(colors: [deep, light], startPoint: .leading, endPoint: .trailing)
    }

    /// The tile behind a number: white with the colour washed over it.
    var wash: some ShapeStyle {
        LinearGradient(colors: [light.opacity(0.20), deep.opacity(0.13)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// How much was captured on a day, 0 to 4, as the streak shows it.
    static let days: [Color] = [
        LM.ink.opacity(0.06), Color(tideHex: 0xC4E3FB), Color(tideHex: 0x7DC3F5),
        Color(tideHex: 0x2E94E8), Color(tideHex: 0x2F58C4)
    ]

    /// The day from 7 AM to 10 PM: warm in the morning, blue by night.
    private static let clock: [Color] = [
        Color(tideHex: 0xFFB23F), Color(tideHex: 0xF0602F), Color(tideHex: 0xE0457B),
        Color(tideHex: 0x676BD4), Color(tideHex: 0x3466C8)
    ]

    /// The colour of a moment in that day, 0 at its start and 1 at its end.
    static func hour(_ t: Double) -> Color {
        let x = min(max(t, 0), 1) * Double(clock.count - 1)
        let i = min(Int(x), clock.count - 2)
        return clock[i].mix(with: clock[i + 1], by: x - Double(i))
    }
}

// MARK: - The page

/// My LiveMind: how you have used it. What it saved you, the days you kept it
/// going, who you talk to, your meetings, when you talk, where you went, and
/// what it was all about. Most things on it open what they are about.
struct MyLiveMindView: View {
    var onBack: () -> Void

    /// The numbers and bars have come in.
    @State private var shown = false
    @State private var person: Person?
    @State private var project: Project?
    @State private var talk: Talk?
    @State private var digest: DayDigest?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HomeHeadline(parts: [
                        .quiet("Since \(History.since), LiveMind saved you "), .ink("\(History.hoursSaved) hours"),
                        .quiet(" & took "), .ink("\(History.handled) things"), .quiet(" off your plate.")
                    ], size: 28, lines: 3)
                    .padding(.top, 10)

                    StreakCard(shown: shown) { digest = $0 }
                        .padding(.top, 24)

                    tiles.padding(.top, 12)

                    PageSection("Who you talk to most") { people }
                    PageSection("Meetings") { meetings }
                    PageSection("When you talk") { hours }
                    PageSection("Travel") { travel }
                    PageSection("What you talk about") { topics }
                }
                .padding(.horizontal, LM.page)
                .padding(.bottom, 44)
            }
            .scrollIndicators(.hidden)
            .background(LM.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                BackItem(title: "My LiveMind", action: onBack)
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: "My LiveMind: \(History.hoursSaved) hours saved, a \(History.streak)-day streak and \(History.conversations) conversations remembered.") {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .tint(LM.ink)
                    .accessibilityLabel("Share")
                }
            }
            .navigationDestination(item: $person) { PersonPage(person: $0) }
            .navigationDestination(item: $project) { ProjectPage(project: $0) }
            .sheet(item: $talk) { t in RecordingView(memory: t.memory, dayLabel: t.day.date) }
            .fullScreenCover(item: $digest) { DigestPage(day: $0) }
        }
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.84).delay(0.25)) { shown = true }
        }
    }

    // MARK: Totals

    private var tiles: some View {
        let all: [(String, String, String, Hue)] = [
            ("\(shown ? History.conversations : 0)", "conversations", "waveform", .blue),
            ("\(shown ? History.hoursCaptured : 0)", "hours captured", "clock.fill", .violet),
            ("\(shown ? History.handled : 0)", "things done", "checkmark.circle.fill", .green),
            ("\(shown ? History.people : 0)", "people", "person.2.fill", .warm)
        ]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
            ForEach(all, id: \.1) { value, label, symbol, hue in
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .top) {
                        Text(value)
                            .font(.display(30))
                            .tracking(-0.9)
                            .foregroundStyle(hue.deep)
                            .contentTransition(.numericText())
                        Spacer(minLength: 0)
                        Image(systemName: symbol)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(hue.deep)
                            .padding(.top, 4)
                    }
                    Text(label)
                        .font(.lm(.subheadline, .medium))
                        .foregroundStyle(hue.deep.opacity(0.74))
                }
                .padding(.horizontal, LM.page)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(.white)
                        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(hue.wash))
                )
                .accessibilityElement(children: .combine)
            }
        }
    }

    // MARK: People

    private var people: some View {
        let top = Double(History.most.first?.minutes ?? 1)
        return VStack(spacing: 0) {
            ForEach(Array(History.most.enumerated()), id: \.offset) { i, entry in
                Button {
                    Haptics.soft()
                    person = entry.person
                } label: {
                    HStack(spacing: 14) {
                        Avatar(person: entry.person, size: 40)
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(entry.person.name.components(separatedBy: " ").first ?? entry.person.name)
                                    .font(.lm(.callout, .medium))
                                    .foregroundStyle(LM.ink)
                                Spacer(minLength: 8)
                                Text("\(entry.minutes / 60)h \(entry.minutes % 60)m")
                                    .font(.lm(.footnote))
                                    .foregroundStyle(LM.ink2)
                            }
                            Capsule()
                                .fill(LM.fill)
                                .frame(height: 6)
                                .overlay(alignment: .leading) {
                                    GeometryReader { g in
                                        Capsule()
                                            .fill(Hue.blue.bar)
                                            .frame(width: shown ? g.size.width * Double(entry.minutes) / top : 6)
                                    }
                                }
                        }
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(LM.ink3)
                    }
                    .frame(height: 68)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                if i < History.most.count - 1 {
                    Rectangle().fill(LM.hairline).frame(height: 0.5).padding(.leading, 54)
                }
            }
        }
        .padding(.horizontal, LM.page)
        .softCard(radius: 24)
    }

    // MARK: Meetings

    private var meetings: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                meeting("Longest", History.longest)
                meeting("Shortest", History.shortest)
            }

            // Who does the talking.
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text("You talk \(Int(History.talk * 100))% of the time")
                        .font(.lm(.callout, .medium))
                        .foregroundStyle(LM.ink)
                    Spacer(minLength: 8)
                    Text("38 min on average")
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink2)
                }
                GeometryReader { g in
                    HStack(spacing: 3) {
                        Capsule().fill(Hue.violet.bar)
                            .frame(width: max(8, (g.size.width - 3) * (shown ? History.talk : 0.04)))
                        Capsule().fill(Hue.violet.light.opacity(0.26))
                    }
                }
                .frame(height: 8)
                HStack {
                    Text("You")
                    Spacer()
                    Text("Everyone else")
                }
                .font(.lm(.footnote))
                .foregroundStyle(LM.ink3)
            }
            .padding(LM.page)
            .softCard(radius: 24)
            .accessibilityElement(children: .combine)
        }
    }

    private func meeting(_ label: String, _ entry: Talk?) -> some View {
        Button {
            guard let entry else { return }
            Haptics.soft()
            talk = entry
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Text(label)
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink2)
                Text(entry?.memory.lengthLabel ?? "None")
                    .font(.display(24))
                    .tracking(-0.7)
                    .foregroundStyle(LM.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.top, 6)
                Text(entry?.memory.title ?? "")
                    .font(.lm(.subheadline, .medium))
                    .foregroundStyle(LM.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .padding(.top, 12)
                Text(entry?.day.title ?? "")
                    .font(.lm(.footnote))
                    .foregroundStyle(LM.ink3)
                    .padding(.top, 1)
            }
            .padding(LM.page)
            .frame(maxWidth: .infinity, alignment: .leading)
            .softCard(radius: 24)
        }
        .buttonStyle(BrinkPressStyle())
    }

    // MARK: Hours

    private var hours: some View {
        let peak = History.hours.indices.max { History.hours[$0] < History.hours[$1] } ?? 0
        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text("Most at \(label(History.firstHour + peak, long: true))")
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink)
                Spacer(minLength: 8)
                Text("Quiet after 9 PM")
                    .font(.lm(.footnote))
                    .foregroundStyle(LM.ink2)
            }
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(History.hours.indices, id: \.self) { i in
                    VStack(spacing: 6) {
                        Capsule()
                            .fill(Hue.hour(Double(i) / Double(History.hours.count - 1)).opacity(i == peak ? 1 : 0.6))
                            .frame(height: max(6, 76 * (shown ? History.hours[i] : 0.05)))
                            .frame(maxWidth: .infinity)
                            .animation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.25 + Double(i) * 0.025), value: shown)
                        Text(i % 4 == 1 ? label(History.firstHour + i, long: false) : " ")
                            .font(.lm(.caption2))
                            .foregroundStyle(LM.ink3)
                            .fixedSize()
                            .frame(width: 1)
                    }
                }
            }
            .frame(height: 100, alignment: .bottom)
        }
        .padding(LM.page)
        .softCard(radius: 24)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("You talk most at \(label(History.firstHour + peak, long: true))")
    }

    private func label(_ hour: Int, long: Bool) -> String {
        let h = hour % 12 == 0 ? 12 : hour % 12
        return long ? "\(h) \(hour < 12 ? "AM" : "PM")" : "\(h)\(hour < 12 ? "a" : "p")"
    }

    // MARK: Travel

    private var travel: some View {
        Button {
            Haptics.soft()
            project = Project.all.first { $0.title == "Kochi trip" }
        } label: {
            GlassSceneCard(illo: .kochi, chipSymbol: "airplane", chip: "2 trips this year", imageSpace: 128) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Kochi is next, on Sunday.")
                        .font(.lm(.headline))
                        .foregroundStyle(LM.ink)
                    Text("Goa in October · 1,380 km in the air")
                        .font(.lm(.subheadline))
                        .foregroundStyle(LM.ink2)
                        .lineLimit(1)
                }
            }
        }
        .buttonStyle(BrinkPressStyle())
        .accessibilityHint("Opens the Kochi trip")
    }

    // MARK: Topics

    private var topics: some View {
        ChipFlow(spacing: 8) {
            ForEach(History.topics, id: \.name) { topic in
                let target = topic.project.flatMap { title in Project.all.first { $0.title == title } }
                Button {
                    guard let target else { return }
                    Haptics.soft()
                    project = target
                } label: {
                    HStack(spacing: 6) {
                        Text(topic.name)
                            .font(.lm(.subheadline, .medium))
                            .foregroundStyle(LM.ink)
                        Text("\(topic.count)")
                            .font(.lm(.footnote))
                            .foregroundStyle(LM.ink3)
                        if target != nil {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(LM.ink3)
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 38)
                    .background {
                        if target != nil {
                            Capsule().fill(.white)
                                .shadow(color: .black.opacity(0.07), radius: 10, y: 5)
                        } else {
                            Capsule().fill(LM.ink.opacity(0.05))
                        }
                    }
                }
                .buttonStyle(BrinkPressStyle())
                .disabled(target == nil)
            }
        }
    }
}

// MARK: - The streak

/// The days you kept LiveMind going, as squares: a column a week, a deeper
/// blue for more. Tap a day to read it; a day in Memory Lane opens its digest.
private struct StreakCard: View {
    var shown: Bool
    var onOpen: (DayDigest) -> Void

    @State private var picked = History.today

    @Environment(LiveLog.self) private var log
    /// The week as the rest of the app shows it, today's capture included.
    private var days: [DayDigest] { log.days(Mock.days) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(LinearGradient(colors: [Hue.warm.light, Hue.warm.deep],
                                                    startPoint: .top, endPoint: .bottom))
                    .accessibilityHidden(true)
                Text("\(shown ? History.streak : 0)")
                    .font(.display(30))
                    .tracking(-0.9)
                    .foregroundStyle(LM.ink)
                    .contentTransition(.numericText())
                Text("days in a row")
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink)
                Spacer(minLength: 8)
                Text("Best \(History.best)")
                    .font(.lm(.footnote))
                    .foregroundStyle(LM.ink2)
            }

            VStack(alignment: .leading, spacing: 6) {
                // The month, over the week it starts in.
                HStack(spacing: 4) {
                    ForEach(0..<History.weeks, id: \.self) { w in
                        Text(month(w) ?? " ")
                            .font(.lm(.caption2))
                            .foregroundStyle(LM.ink3)
                            .fixedSize()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .frame(height: 12)
                    }
                }
                HStack(spacing: 4) {
                    ForEach(0..<History.weeks, id: \.self) { w in
                        VStack(spacing: 4) {
                            ForEach(0..<7, id: \.self) { d in
                                square(w * 7 + d)
                            }
                        }
                        .opacity(shown ? 1 : 0)
                        .animation(.easeOut(duration: 0.4).delay(0.2 + Double(w) * 0.03), value: shown)
                    }
                }
            }

            HStack(spacing: 8) {
                Text(History.caption(picked, in: days))
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .contentTransition(.opacity)
                Spacer(minLength: 0)
                if let day = History.digest(picked, in: days) {
                    Button {
                        Haptics.soft()
                        onOpen(day)
                    } label: {
                        HStack(spacing: 4) {
                            Text("Digest")
                            Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold))
                        }
                        .font(.lm(.footnote, .semibold))
                        .foregroundStyle(LM.ink)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .well(tone: LM.surface)
                    }
                    .buttonStyle(BrinkPressStyle())
                    .transition(.opacity)
                }
            }
            .frame(height: 30)
        }
        .padding(LM.page)
        .softCard(radius: 28)
        .sensoryFeedback(.selection, trigger: picked)
    }

    @ViewBuilder
    private func square(_ i: Int) -> some View {
        let shape = RoundedRectangle(cornerRadius: 4, style: .continuous)
        if let level = History.level(i) {
            shape
                .fill(Hue.days[level])
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    if picked == i {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(LM.ink, lineWidth: 1.5)
                            .padding(-3)
                    }
                }
                .contentShape(Rectangle().inset(by: -2))
                .onTapGesture {
                    withAnimation(.snappy(duration: 0.2)) { picked = i }
                }
                .accessibilityLabel(History.caption(i, in: days))
        } else {
            // A day that has not come yet.
            shape
                .strokeBorder(LM.ink.opacity(0.08), lineWidth: 1)
                .aspectRatio(1, contentMode: .fit)
                .accessibilityHidden(true)
        }
    }

    /// The month's name, on the first week that starts in it.
    private func month(_ week: Int) -> String? {
        let cal = Calendar(identifier: .gregorian)
        let now = cal.component(.month, from: History.date(week * 7))
        if week > 0, cal.component(.month, from: History.date((week - 1) * 7)) == now { return nil }
        return History.date(week * 7).formatted(.dateTime.month(.abbreviated))
    }
}

// MARK: - Layout

/// Lays chips out in rows, wrapping to the next when one is full.
struct ChipFlow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += row + spacing
                row = 0
            }
            x += size.width + spacing
            row = max(row, size.height)
        }
        return CGSize(width: proposal.width ?? max(0, x - spacing), height: y + row)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += row + spacing
                row = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            row = max(row, size.height)
        }
    }
}
