import SwiftUI

// MARK: - Models

enum Illo: String, CaseIterable {
    case flight, meeting, trip, mail, birthday, focus, coffee, call, date, kochi
}

enum Source: String {
    case conversation = "Conversation"
    case meeting = "Meeting"
    case mail = "Mail"

    var symbol: String {
        switch self {
        case .conversation: "waveform"
        case .meeting: "person.2"
        case .mail: "envelope"
        }
    }
}

struct Person: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let relation: String
    let memories: Int
    /// Portrait in the asset catalog, e.g. "face-daniel".
    var photo: String { "face-" + (name.split(separator: " ").first.map(String.init) ?? name).lowercased() }
    var initials: String {
        name.split(separator: " ").prefix(2).compactMap { $0.first }.map(String.init).joined()
    }
    /// Has a drawn face. Someone without one shows their initial instead.
    var hasFace: Bool { Person.drawn.contains(photo) }
    private static let drawn: Set<String> = ["face-meera", "face-daniel", "face-anmol", "face-kunal",
                                             "face-rahul", "face-aradhana", "face-priya"]
}

struct ActionStep: Identifiable, Hashable {
    let id = UUID()
    let title: String
    var done: Bool = false
}

struct Actionable: Identifiable, Hashable {
    let id = UUID()
    let art: Illo
    let source: Source
    var when: String            // short, e.g. "Just now"
    let title: String
    let detail: String
    /// The one line a card has room for.
    var brief: String = ""
    let sourceLine: String
    let quote: String?
    let primary: String
    let secondary: String?
    let steps: [ActionStep]
    let people: [Person]
    let priority: Int
    /// Key details shown as a grid on the detail screen.
    var facts: [Fact] = []
    /// Set for travel; drawn as a boarding pass.
    var route: Route? = nil
    /// What an agent does when you hand this off with "Do it".
    var plan: AgentPlan? = nil
    /// Its steps, when each one is already prepared and can be done by itself.
    var chain: [ChainStep] = []
}

struct AgentPlan: Hashable {
    let task: String
    let actions: [AgentAction]
    let result: String
}

/// One thing an agent does while working on a task.
struct AgentAction: Hashable {
    enum Kind { case recall, calendar, search, open, compare, hold, draft, message, map, check }
    let kind: Kind
    let title: String
    let detail: String

    init(_ kind: Kind, _ title: String, _ detail: String) {
        self.kind = kind
        self.title = title
        self.detail = detail
    }
}

extension AgentAction.Kind {
    var symbol: String {
        switch self {
        case .recall: "waveform"
        case .calendar: "calendar"
        case .search: "magnifyingglass"
        case .open: "arrow.up.forward.app"
        case .compare: "square.split.2x1"
        case .hold: "lock"
        case .draft: "pencil.line"
        case .message: "paperplane"
        case .map: "map"
        case .check: "checkmark.seal"
        }
    }
}

struct Agent: Identifiable, Hashable {
    let id: String
    let name: String
    let strength: String
    /// Brand mark tint. LiveMind uses its own waveform mark instead of a logo.
    let tint: Color
    var logo: String? { id == "livemind" ? nil : "logo-" + id }
}

enum Agents {
    static let all = [
        Agent(id: "livemind", name: "LiveMind", strength: "Knows everything you heard this week", tint: LM.ink),
        Agent(id: "claude", name: "Claude", strength: "Careful with writing and plans",
              tint: Color(red: 0.851, green: 0.467, blue: 0.341)),
        Agent(id: "chatgpt", name: "ChatGPT", strength: "Quick, and works with your apps", tint: LM.ink),
        Agent(id: "gemini", name: "Gemini", strength: "Lives in your Google account",
              tint: Color(red: 0.259, green: 0.522, blue: 0.957)),
        Agent(id: "perplexity", name: "Perplexity", strength: "Searches the live web",
              tint: Color(red: 0.122, green: 0.722, blue: 0.804))
    ]
}

struct Fact: Hashable {
    let label: String
    let value: String
}

struct Route: Hashable {
    let from: String, fromCity: String
    let to: String, toCity: String
    let duration: String
    /// Who flies it, and under what number: the top line of the ticket.
    var airline: String = ""
    var flight: String = ""
    /// When it leaves and when it lands, in local time.
    var departs: String = ""
    var arrives: String = ""
    /// What is printed under the ticket's tear, in the order you need it.
    var stub: [Fact] = []
}

struct Memory: Identifiable, Hashable {
    let id = UUID()
    let start: String
    var end: String
    let title: String
    var summary: String
    let people: [Person]
    let art: Illo
    /// What was said, by whom. Empty for memories we only have notes for.
    var transcript: [Line] = []
    /// Chapters you can jump to.
    var moments: [Moment] = []
    /// Things LiveMind noticed that need you.
    var flags: [Flag] = []
    /// Still being recorded.
    var live = false
    /// False when the capture was kept as notes only, with no audio saved.
    var audio = true
    /// Came from a live capture, so the things LiveMind found sit on its page.
    var captured = false

    /// Length of the recording, from the start and end times.
    var seconds: Int {
        func minutes(_ t: String) -> Int? {
            let parts = t.split(separator: " ")
            guard parts.count == 2 else { return nil }
            let hm = parts[0].split(separator: ":").compactMap { Int($0) }
            guard hm.count == 2 else { return nil }
            var h = hm[0] % 12
            if parts[1] == "PM" { h += 12 }
            return h * 60 + hm[1]
        }
        guard let a = minutes(start), let b = minutes(end) else { return 600 }
        return max(1, (b - a + 1440) % 1440) * 60
    }
    var lengthLabel: String {
        let m = seconds / 60
        return m >= 60 ? (m % 60 == 0 ? "\(m / 60) hr" : "\(m / 60) hr \(m % 60) min") : "\(m) min"
    }

    /// Who spoke, with their share of the talking, loudest first.
    var speakers: [(person: Person?, share: Double)] {
        guard !transcript.isEmpty else { return [] }
        var words: [String: (Person?, Int)] = [:]
        for l in transcript {
            let key = l.speaker?.name ?? "You"
            words[key, default: (l.speaker, 0)].1 += l.text.split(separator: " ").count
        }
        let total = Double(words.values.reduce(0) { $0 + $1.1 })
        return words.values.map { ($0.0, Double($0.1) / total) }.sorted { $0.share > $1.share }
    }

    struct Line: Hashable {
        /// nil is you.
        let speaker: Person?
        let at: Int
        let text: String
    }
    struct Moment: Hashable {
        let at: Int
        let title: String
    }
    struct Flag: Hashable {
        let title: String
        let detail: String
        let action: String
        /// Already taken care of when the recording is opened.
        var done = false
    }
}

/// Shorthand for writing transcripts: `L(.daniel, "1:05", "…")`.
private func L(_ p: Person?, _ at: String, _ text: String) -> Memory.Line {
    let parts = at.split(separator: ":").compactMap { Int($0) }
    let seconds = parts.count == 2 ? parts[0] * 60 + parts[1] : 0
    return Memory.Line(speaker: p, at: seconds, text: text)
}
private func M(_ at: String, _ title: String) -> Memory.Moment {
    let parts = at.split(separator: ":").compactMap { Int($0) }
    return Memory.Moment(at: parts.count == 2 ? parts[0] * 60 + parts[1] : 0, title: title)
}

struct DayDigest: Identifiable, Hashable {
    let id = UUID()
    let weekday: String         // "Fri"
    let dayNumber: Int          // 11
    let title: String           // "Today"
    let date: String            // "Friday, Dec 11"
    let headline: String
    /// The opening paragraph of the day's write-up.
    var lede: String = ""
    let art: Illo
    let talkMinutes: Int
    var memories: [Memory]

    var talkLabel: String {
        talkMinutes >= 60 ? "\(talkMinutes / 60)h \(talkMinutes % 60)m" : "\(talkMinutes)m"
    }
}

// MARK: - People

enum People {
    static let meera = Person(name: "Meera", relation: "Your wife. Date night tomorrow.", memories: 2)
    static let daniel = Person(name: "Daniel George", relation: "Your manager. PRD due Monday.", memories: 4)
    static let anmol = Person(name: "Anmol Arora", relation: "Your design critique partner.", memories: 4)
    static let kunal = Person(name: "Kunal Rao", relation: "Waiting on your onboarding notes.", memories: 4)
    static let rahul = Person(name: "Rahul Menon", relation: "In Kochi. Picks you up Sunday.", memories: 1)
    static let aradhana = Person(name: "Aradhana Biradar", relation: "Apple Developer Relations.", memories: 2)
    /// A friend, not work: she is on Waiting on, and has no page of her own yet.
    static let priya = Person(name: "Priya", relation: "A close friend. Her birthday is today.", memories: 3)

    static let all = [meera, daniel, anmol, kunal, rahul, aradhana]
}

// MARK: - Mock week

enum Mock {
    /// The board review's follow-ups, as Important calls them.
    static let boardTitle = "Board review follow-ups"

    /// Something in Important, or kept beside it, by its title.
    static func task(_ title: String) -> Actionable? {
        (actionables + shelved).first { $0.title == title }
    }

    /// Kept for the conversations that point at it. It is not in Important.
    static let shelved: [Actionable] = [
        Actionable(
            art: .date, source: .conversation, when: "Tomorrow, 8 PM",
            title: "Take Meera out on a date",
            detail: "You promised her a proper evening after this week. She'd love the Toit rooftop.",
            brief: "You promised her a proper evening.",
            sourceLine: "Call with Meera, today 1:15 PM",
            quote: "You've been in meetings all week. Tomorrow evening is just us, okay?",
            primary: "Reserve a table", secondary: "Flowers",
            steps: [
                ActionStep(title: "Reserve a table for 2 at 8 PM"),
                ActionStep(title: "Order her favourite lilies"),
                ActionStep(title: "Turn on Do Not Disturb from 7:30 PM")
            ],
            people: [People.meera], priority: 100,
            facts: [Fact(label: "When", value: "Sat, 8:00 PM"), Fact(label: "Where", value: "Toit rooftop"),
                    Fact(label: "Table", value: "For 2"), Fact(label: "Heads-up", value: "Book by tonight")],
            plan: AgentPlan(task: "Book the Toit rooftop for 2 at 8 PM",
                            actions: [
                                AgentAction(.recall, "Recalling your call with Meera", "“Tomorrow evening is just us” · today, 1:15 PM"),
                                AgentAction(.recall, "Checking what she'd love", "The Toit rooftop came up twice this week. She loves lilies."),
                                AgentAction(.calendar, "Checking your Saturday", "Free from 6 PM. Nothing booked after 7:30."),
                                AgentAction(.search, "Looking up Toit, Indiranagar", "Rooftop opens at 7 PM · 4.5 ★ · 2.1 km from home"),
                                AgentAction(.open, "Opening Toit's reservations", "Saturday, Dec 12 · 2 guests · rooftop"),
                                AgentAction(.compare, "Comparing open tables", "8:00 PM by the railing vs 8:30 PM indoors"),
                                AgentAction(.hold, "Holding the railing table", "Rooftop · 8:00 PM · held for 15 minutes"),
                                AgentAction(.search, "Finding lilies nearby", "Ferns N Petals, 1.4 km · white lilies · ₹1,150"),
                                AgentAction(.draft, "Drafting a note for Meera", "“Saturday is ours. Toit rooftop, 8 PM. Can't wait.”"),
                                AgentAction(.calendar, "Blocking your evening", "Sat 7:30–11 PM · Do Not Disturb on")],
                            result: "A railing table on the Toit rooftop is held for Saturday at 8 PM, and lilies are ready to order. Approve to book both and send Meera the note."))
    ]

    static let actionables: [Actionable] = [
        Actionable(
            art: .meeting, source: .meeting, when: "Due today",
            title: Mock.boardTitle,
            detail: "Five things came out of the board room this morning. Each one is ready: the minutes are written, the owners and dates are set.",
            brief: "5 follow-ups, ready to send.",
            sourceLine: "Q1 board review, today 9:30 AM",
            quote: "Let's not leave this room without owners and dates.",
            primary: "Send them all", secondary: nil,
            steps: [
                ActionStep(title: "Send the minutes"),
                ActionStep(title: "Assign the launch copy to Kunal"),
                ActionStep(title: "Assign the hiring plan to Anmol"),
                ActionStep(title: "Add the January board review"),
                ActionStep(title: "Block time for the launch plan")
            ],
            people: [People.daniel, People.anmol, People.kunal], priority: 100,
            facts: [Fact(label: "Meeting", value: "Q1 board review"), Fact(label: "Decisions", value: "3"),
                    Fact(label: "Owners", value: "Kunal, Anmol"), Fact(label: "Next", value: "Thu, Jan 14")],
            plan: AgentPlan(task: "Send out the board review follow-ups",
                            actions: [
                                AgentAction(.recall, "Recalling the board review", "Daniel: “Let's not leave this room without owners and dates.”"),
                                AgentAction(.draft, "Writing the minutes", "3 decisions · 2 owners · 1 new date"),
                                AgentAction(.message, "Assigning the launch copy", "Kunal · due Wed, Dec 16"),
                                AgentAction(.message, "Assigning the hiring plan", "Anmol · due Fri, Dec 18"),
                                AgentAction(.calendar, "Setting up the January review", "Thu 14 Jan · 10:00 AM · board room"),
                                AgentAction(.hold, "Holding time for the launch plan", "Mon 14 Dec · 4:00 – 5:00 PM"),
                                AgentAction(.check, "Checking names and dates", "Everything matches what was said")],
                            result: "The minutes, two assignments and two calendar events are ready. Approve to send them all."),
            chain: [
                ChainStep(1, "Send the minutes", in: "Mail", "To Daniel, Anmol and Kunal",
                          ready: .mail(to: [People.daniel, People.anmol, People.kunal],
                                       subject: "Q1 board review: decisions and owners",
                                       "Hi all,\n\nThree decisions from this morning:\n1. Launch moves to March 3.\n2. The new onboarding ships with it.\n3. Two design hires are approved for Q1.\n\nKunal has the launch copy, due Wednesday. Anmol has the hiring plan, due Friday. We meet again on January 14.\n\nGowtham",
                                       attach: "Board review summary · 1 page", state: "Draft ready · to 3 people")),
                ChainStep(2, "Launch copy to Kunal", in: "LiveMind", "Due Wednesday",
                          ready: .assign(to: People.kunal, "Rework the launch copy for March 3", due: "Wed, Dec 16",
                                         note: "Kunal, from today's board review: the launch moves to March 3 and the new onboarding ships with it. Could you rework the launch copy for the new date by Wednesday?",
                                         state: "Ready to assign · due Wed")),
                ChainStep(3, "Hiring plan to Anmol", in: "LiveMind", "Due Friday",
                          ready: .assign(to: People.anmol, "Q1 design hiring plan", due: "Fri, Dec 18",
                                         note: "Anmol, the board approved two design hires for Q1. Could you draft the two roles and the interview loop by Friday?",
                                         state: "Ready to assign · due Fri")),
                ChainStep(4, "January board review", in: "Calendar", "Thu, Jan 14",
                          ready: .event("Q1 board review, check-in", when: "Thu 14 Jan · 10:00 – 11:00 AM",
                                        guests: [People.daniel, People.anmol, People.kunal],
                                        note: "Board room, 4th floor. Launch date, onboarding and hiring.",
                                        state: "Invite ready · Thu, Jan 14")),
                ChainStep(5, "Block time for the launch plan", in: "Calendar", "Mon, 4:00 PM",
                          ready: .event("Rework the launch plan", when: "Mon 14 Dec · 4:00 – 5:00 PM",
                                        note: "After the leadership review. The new date is March 3.",
                                        attach: "Launch plan, v2", state: "Ready to add · Mon, 4 PM"))
            ]),
        Actionable(
            art: .kochi, source: .mail, when: "Sunday, 2:15 PM",
            title: "Flight to Kochi",
            detail: "6E 6331 from BLR Terminal 1. Leave home by 11:45 AM for boarding at 1:35.",
            brief: "Leave home by 11:45 AM.",
            sourceLine: "IndiGo booking email, Monday 9:20 PM",
            quote: nil,
            primary: "Book a cab for 11:45", secondary: "Share",
            steps: [
                ActionStep(title: "Web check-in opens tomorrow"),
                ActionStep(title: "Book a cab for 11:45 AM"),
                ActionStep(title: "Send flight details to Rahul"),
                ActionStep(title: "Pack charger and sunglasses"),
                ActionStep(title: "Carry an umbrella for Monday's rain")
            ],
            people: [], priority: 95,
            facts: [Fact(label: "Flight", value: "6E 6331"), Fact(label: "Terminal", value: "T1"),
                    Fact(label: "Boarding", value: "1:35 PM"), Fact(label: "Lands", value: "3:25 PM")],
            route: Route(from: "BLR", fromCity: "Bengaluru", to: "COK", toCity: "Kochi", duration: "1h 10m",
                         airline: "IndiGo", flight: "6E 6331", departs: "2:15 PM", arrives: "3:25 PM",
                         stub: [Fact(label: "Terminal", value: "T1"), Fact(label: "Boarding", value: "1:35 PM"),
                                Fact(label: "Seat", value: "14A"), Fact(label: "Lands", value: "3:25 PM")]),
            plan: AgentPlan(task: "Get a cab to the airport for 11:45 AM Sunday",
                            actions: [
                                AgentAction(.open, "Reading your IndiGo booking", "6E 6331 · BLR → COK · Sun 2:15 PM · Terminal 1"),
                                AgentAction(.map, "Checking Sunday traffic", "Home → Terminal 1 · about 58 min around noon"),
                                AgentAction(.check, "Working back from boarding", "Boarding 1:35 PM, so leave by 11:45 AM"),
                                AgentAction(.search, "Finding cabs for 11:45", "3 sedans nearby · ₹1,050 to ₹1,300"),
                                AgentAction(.compare, "Picking the best one", "Sedan · 4.9 ★ driver · ₹1,150 · free cancellation"),
                                AgentAction(.hold, "Scheduling the pickup", "Sun 11:45 AM · home → BLR Terminal 1"),
                                AgentAction(.calendar, "Adding it to your calendar", "Leave for the airport · reminder at 11:15 AM"),
                                AgentAction(.message, "Telling Rahul when you land", "“Landing at COK 3:25 PM on 6E 6331.”")],
                            result: "A sedan is booked for 11:45 AM on Sunday, about ₹1,150 with free cancellation. Rahul gets your landing time.")),
        Actionable(
            art: .meeting, source: .meeting, when: "Due Monday",
            title: "Write the home PRD",
            detail: "Daniel needs a one-pager on the new home for Monday's leadership review.",
            brief: "For Daniel's leadership review.",
            sourceLine: "Design sync with Daniel and Anmol, today 11:00 AM",
            quote: "Can you get me a one-pager on the home by Monday? Something I can take to leadership.",
            primary: "Start a draft", secondary: "Notes",
            steps: [
                ActionStep(title: "Draft the PRD for Daniel"),
                ActionStep(title: "Pull in Anmol's critique notes from Tuesday"),
                ActionStep(title: "Add the Q1 bets from Tuesday's roadmap review")
            ],
            people: [People.daniel, People.anmol], priority: 90,
            facts: [Fact(label: "Due", value: "Mon, 10:00 AM"), Fact(label: "For", value: "Leadership review"),
                    Fact(label: "Length", value: "One page"), Fact(label: "Owner", value: "You")],
            plan: AgentPlan(task: "Draft the one-page home PRD for Daniel",
                            actions: [
                                AgentAction(.recall, "Recalling today's design sync", "Daniel: “a one-pager I can take to leadership”"),
                                AgentAction(.recall, "Pulling Anmol's critique notes", "One shared product language across the home"),
                                AgentAction(.recall, "Adding Tuesday's Q1 bets", "Memory Lane search · Ask across your week · Android"),
                                AgentAction(.search, "Studying daily digest patterns", "3 strong references for morning summaries"),
                                AgentAction(.draft, "Writing the problem", "Conversations create promises nobody writes down."),
                                AgentAction(.draft, "Writing the two pillars", "Smart Stack for what's next · Memory Lane for what happened"),
                                AgentAction(.draft, "Listing open questions", "Privacy review · on-device limits · launch markets"),
                                AgentAction(.check, "Fitting it on one page", "412 words · one page · ready to share")],
                            result: "A one-page draft is ready: the problem, the two pillars, the Q1 bets and open questions. Read it before it goes to Daniel.")),
        Actionable(
            art: .mail, source: .meeting, when: "Promised today",
            title: "Send Kunal your copy notes",
            detail: "You promised notes on his onboarding copy. He's blocked until he hears back.",
            brief: "He's blocked until he hears back.",
            sourceLine: "Onboarding review, Thursday 2:00 PM",
            quote: "Can you send me notes on the copy by Friday? I'm stuck until then.",
            primary: "Write notes", secondary: "Later",
            steps: [
                ActionStep(title: "Read the latest onboarding draft"),
                ActionStep(title: "Send Kunal your notes")
            ],
            people: [People.kunal], priority: 70,
            facts: [Fact(label: "Due", value: "Today"), Fact(label: "Topic", value: "Onboarding copy"),
                    Fact(label: "Screens", value: "6"), Fact(label: "Blocking", value: "Kunal")],
            plan: AgentPlan(task: "Write notes on Kunal's onboarding copy",
                            actions: [
                                AgentAction(.open, "Opening the onboarding draft", "6 screens · last edited Thursday"),
                                AgentAction(.recall, "Recalling Thursday's review", "You promised Kunal notes by Friday"),
                                AgentAction(.draft, "Notes on screens 1 to 3", "Shorter headline on screen 2 · cut the jargon"),
                                AgentAction(.draft, "Notes on screens 4 to 6", "Make the microphone ask feel like a promise"),
                                AgentAction(.check, "Checking the tone", "Plain, warm, and in the second person"),
                                AgentAction(.message, "Preparing a message to Kunal", "“Notes on all 6 screens. Mostly small fixes.”")],
                            result: "Notes for all 6 screens are ready, with a shorter headline for screen 2. Send them to Kunal?")),
        Actionable(
            art: .trip, source: .conversation, when: "Sun – Tue",
            title: "Book a stay in Fort Kochi",
            detail: "Rahul suggested two homestays near the fishing nets, about ₹4k a night.",
            brief: "Rahul sent two, about ₹4k a night.",
            sourceLine: "Call with Rahul, Thursday 10:40 PM",
            quote: "Stay in Fort Kochi, not the city. You can walk to the fishing nets in the morning.",
            primary: "Compare stays", secondary: "Share",
            steps: [
                ActionStep(title: "Compare the two homestays"),
                ActionStep(title: "Book 2 nights, Sunday to Tuesday"),
                ActionStep(title: "Send the address to Rahul")
            ],
            people: [People.rahul], priority: 60,
            facts: [Fact(label: "Dates", value: "Sun – Tue"), Fact(label: "Nights", value: "2"),
                    Fact(label: "Budget", value: "₹4k a night"), Fact(label: "Area", value: "Fort Kochi")],
            plan: AgentPlan(task: "Compare Rahul's two Fort Kochi homestays",
                            actions: [
                                AgentAction(.recall, "Recalling your call with Rahul", "“Stay in Fort Kochi, not the city.”"),
                                AgentAction(.search, "Finding both homestays", "Princess Street and Rose Street, Fort Kochi"),
                                AgentAction(.calendar, "Checking Sunday to Tuesday", "Both are free for 2 nights"),
                                AgentAction(.compare, "Comparing prices", "₹3,800 vs ₹4,400 a night"),
                                AgentAction(.search, "Reading recent reviews", "4.8 ★ vs 4.6 ★ · quiet, great breakfast"),
                                AgentAction(.map, "Measuring the walk to the nets", "4 minutes vs 11 minutes"),
                                AgentAction(.hold, "Holding Princess Street", "2 nights · Sun to Tue · free cancellation")],
                            result: "Princess Street wins: ₹3,800 a night, 4.8 ★ and a 4-minute walk to the nets. It's held for you. Book 2 nights?"))
    ]

    static let days: [DayDigest] = [
        DayDigest(weekday: "Mon", dayNumber: 7, title: "Monday", date: "Monday, Dec 7",
                  headline: "Planning with Daniel, and the home redesign kicked off.",
                  lede: "The week opened with priorities. Daniel made the new home the one thing that matters, and by the afternoon it had a seven-day plan and Anmol on the visual language.",
                  art: .coffee, talkMinutes: 128, memories: [
            Memory(start: "9:20 PM", end: "9:28 PM", title: "Booked the Kochi flight",
                   summary: "IndiGo 6E 6331 on Sunday afternoon. Rahul will pick you up at COK.",
                   people: [], art: .flight),
            Memory(start: "3:30 PM", end: "4:40 PM", title: "Home redesign kickoff",
                   summary: "Scoped a seven-day redesign of the LiveMind home. Anmol takes the visual language.",
                   people: [People.daniel, People.anmol], art: .meeting),
            Memory(start: "10:00 AM", end: "10:45 AM", title: "Weekly planning with Daniel",
                   summary: "Set the week's priorities. The new home is the one that matters most.",
                   people: [People.daniel], art: .focus)
        ]),
        DayDigest(weekday: "Tue", dayNumber: 8, title: "Tuesday", date: "Tuesday, Dec 8",
                  headline: "Back-to-back reviews, then a quiet dinner with Meera.",
                  lede: "A day of reviews that ran long. The roadmap got its three bets for the quarter, and Meera asked for one thing: a real evening, just the two of you.",
                  art: .call, talkMinutes: 170, memories: [
            Memory(start: "9:15 PM", end: "10:05 PM", title: "Dinner with Meera",
                   summary: "She said this week has been all work and asked for a real date night. The Toit rooftop came up.",
                   people: [People.meera], art: .date),
            Memory(start: "4:00 PM", end: "5:10 PM", title: "Q1 roadmap review",
                   summary: "Bets for Q1: Memory Lane search, Ask across your whole week, and the Android beta.",
                   people: [People.daniel, People.kunal], art: .meeting),
            Memory(start: "11:00 AM", end: "11:50 AM", title: "Design critique",
                   summary: "Anmol pushed for one shared product language across the home and Memory Lane.",
                   people: [People.anmol], art: .focus)
        ]),
        DayDigest(weekday: "Wed", dayNumber: 9, title: "Wednesday", date: "Wednesday, Dec 9",
                  headline: "Meetings until 7. Lunch was the only break.",
                  lede: "Wednesday barely paused. A privacy walkthrough, a call with Apple and a hiring decision, with lunch the only gap between them.",
                  art: .focus, talkMinutes: 130, memories: [
            Memory(start: "5:00 PM", end: "5:45 PM", title: "Partner call with Apple",
                   summary: "Walked through LiveMind's privacy story. They want a demo build by January.",
                   people: [People.aradhana], art: .call),
            Memory(start: "1:00 PM", end: "1:40 PM", title: "Lunch with Aradhana",
                   summary: "Apple Developer Relations wants to feature apps that adopt Liquid Glass early.",
                   people: [People.aradhana], art: .coffee),
            Memory(start: "10:30 AM", end: "11:15 AM", title: "Hiring debrief",
                   summary: "A strong yes on the product designer. Anmol will send the offer notes.",
                   people: [People.anmol], art: .meeting)
        ]),
        DayDigest(weekday: "Thu", dayNumber: 10, title: "Yesterday", date: "Thursday, Dec 10",
                  headline: "Onboarding reviews all day, and Rahul sorted out Kochi.",
                  lede: "Most of Thursday went to the onboarding copy. In between, Rahul took care of Kochi: he will be at arrivals on Sunday.",
                  art: .kochi, talkMinutes: 115, memories: [
            Memory(start: "10:40 PM", end: "11:05 PM", title: "Call with Rahul",
                   summary: "He'll pick you up at the airport. Suggested two homestays in Fort Kochi.",
                   people: [People.rahul], art: .call,
                   transcript: [
                    L(People.rahul, "0:03", "So, Sunday! What time do you land?"),
                    L(nil, "0:07", "IndiGo, 6E 6331. Should be around 3:25."),
                    L(People.rahul, "0:13", "I'll pick you up from COK, don't book anything."),
                    L(nil, "0:18", "You're the best. Where should I stay?"),
                    L(People.rahul, "0:24", "Stay in Fort Kochi, not the city. Princess Street or Rose Street, both homestays."),
                    L(People.rahul, "0:35", "Princess Street is a short walk to the Chinese fishing nets."),
                    L(nil, "0:42", "Sunday to Tuesday. I'll look tonight."),
                    L(People.rahul, "12:10", "And we're eating at Kashi on Monday, no arguments."),
                    L(People.rahul, "24:30", "Okay, safe flight. Message me when you board.")
                   ],
                   moments: [M("0:00", "Landing time"), M("0:24", "Where to stay"), M("12:10", "Monday plans")],
                   flags: [
                    Memory.Flag(title: "You said you'd message Rahul when you board",
                                detail: "Boarding is Sunday at 1:35 PM. LiveMind can send him your landing time then.",
                                action: "Send it at boarding")
                   ]),
            Memory(start: "2:00 PM", end: "3:10 PM", title: "Onboarding review",
                   summary: "You offered to send Kunal detailed notes on the copy by Friday.",
                   people: [People.kunal], art: .meeting,
                   transcript: [
                    L(People.kunal, "0:05", "Six screens. I'd love a proper pass on the words."),
                    L(nil, "0:11", "Screen two's headline is doing too much."),
                    L(People.kunal, "0:18", "Agreed. And the microphone ask feels scary."),
                    L(nil, "0:24", "It should feel like a promise, not a permission."),
                    L(nil, "1:02", "Let me send you detailed notes by Friday."),
                    L(People.kunal, "1:07", "Perfect, I'll hold the build until then.")
                   ],
                   moments: [M("0:00", "Six screens"), M("0:24", "The microphone ask"), M("1:02", "Notes by Friday")],
                   flags: [
                    Memory.Flag(title: "Kunal is waiting on you",
                                detail: "You promised notes by Friday and he's holding the build. It's Friday.",
                                action: "Draft the notes")
                   ]),
            Memory(start: "9:30 AM", end: "9:50 AM", title: "Standup",
                   summary: "Kunal's onboarding copy is ready. Anmol is out on Friday afternoon.",
                   people: [People.kunal], art: .coffee)
        ]),
        DayDigest(weekday: "Fri", dayNumber: 11, title: "Today", date: "Friday, Dec 11",
                  headline: "The last meetings of the week, and a big ask from Daniel.",
                  lede: "Friday closed the week out. Date night is set for tomorrow, the new home has its two pillars, and Daniel wants the PRD on Monday.",
                  art: .focus, talkMinutes: 71, memories: [
            Memory(start: "1:15 PM", end: "1:24 PM", title: "Call with Meera",
                   summary: "Date night is on for tomorrow at 8. She'd love the Toit rooftop again.",
                   people: [People.meera], art: .date,
                   transcript: [
                    L(People.meera, "0:02", "Hey, are you free for a minute?"),
                    L(nil, "0:05", "Always. Between meetings."),
                    L(People.meera, "0:09", "You've been in meetings all week. Tomorrow evening is just us, okay?"),
                    L(nil, "0:16", "Deal. No laptop. Where do you want to go?"),
                    L(People.meera, "0:22", "The Toit rooftop again? The table by the railing was lovely."),
                    L(nil, "0:29", "Rooftop it is. Eight?"),
                    L(People.meera, "0:32", "Eight's perfect. And you still owe me flowers from last time."),
                    L(nil, "0:38", "Lilies. I remember."),
                    L(People.meera, "8:50", "Okay, go. Love you.")
                   ],
                   moments: [M("0:00", "Tomorrow is just us"), M("0:22", "The Toit rooftop"), M("0:32", "Flowers")],
                   flags: [
                    Memory.Flag(title: "Nothing is booked yet",
                                detail: "You said yes to the Toit rooftop at 8 tomorrow, and lilies. Neither is booked.",
                                action: "Book both")
                   ]),
            Memory(start: "11:00 AM", end: "11:42 AM", title: "Design sync",
                   summary: "Smart Stack and Memory Lane are the two pillars of the new home. PRD due Monday.",
                   people: [People.daniel, People.anmol], art: .meeting,
                   transcript: [
                    L(People.daniel, "0:04", "Okay, let's start. Where are we with the new home?"),
                    L(nil, "0:09", "Two pillars. The Smart Stack up top for what needs you, and Memory Lane under it for what happened."),
                    L(People.anmol, "0:21", "And they finally share one language. Same cards, same glass, same type."),
                    L(People.daniel, "0:30", "I like that it reads like an inbox. That's the story."),
                    L(nil, "0:37", "Every card has one main action. Do it hands it to an agent, and you just approve."),
                    L(People.anmol, "0:48", "The agent picker should feel like art, not a settings list."),
                    L(People.daniel, "0:56", "Fine by me, as long as it's fast. What's left on Memory Lane?"),
                    L(nil, "6:20", "Search across the week, and a page for each recording you can play back."),
                    L(People.anmol, "6:34", "With the transcript split by who's talking. Tap a line, it plays from there."),
                    L(People.daniel, "18:40", "Good. I need this written down before I take it to leadership."),
                    L(nil, "18:47", "A one-pager?"),
                    L(People.daniel, "18:50", "One page, by Monday. Problem, the two pillars, and what we're betting on in Q1."),
                    L(nil, "19:02", "I'll have it to you Monday morning."),
                    L(People.anmol, "31:05", "I'll send you the visuals for it on Sunday."),
                    L(People.daniel, "41:20", "Great work, both of you. Have a good weekend.")
                   ],
                   moments: [M("0:00", "Where the new home stands"), M("6:20", "Memory Lane playback"),
                             M("18:40", "PRD due Monday"), M("31:05", "Visuals from Anmol")],
                   flags: [
                    Memory.Flag(title: "The PRD for Daniel isn't on your calendar",
                                detail: "You promised a one-pager by Monday morning and nothing is blocked for it. Sunday evening is free once you land.",
                                action: "Block time"),
                    Memory.Flag(title: "Anmol's visuals arrive Sunday",
                                detail: "You'll want them before you write the pillars. LiveMind can remind you when they land.",
                                action: "Remind me")
                   ]),
            Memory(start: "9:10 AM", end: "9:30 AM", title: "Standup and coffee",
                   summary: "Kunal is still blocked until he hears back on the onboarding copy.",
                   people: [People.kunal], art: .coffee)
        ])
    ]

    static var memoryCount: Int { days.reduce(0) { $0 + $1.memories.count } }
}
