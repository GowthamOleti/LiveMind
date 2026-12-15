import SwiftUI

/// A question another screen hands to Ask, with the answer if it already has one.
struct AskRequest {
    let id = UUID()
    let question: String
    var qa: AskQA? = nil
}

// MARK: - What LiveMind finds

/// One thing LiveMind found while listening: something to do, something that
/// clashes, or something worth knowing.
struct LiveItem: Identifiable {
    enum Kind { case task, flag, insight }
    enum Priority: Int, CaseIterable {
        case high, medium, low
        var label: String {
            switch self {
            case .high: "High priority"
            case .medium: "Medium priority"
            case .low: "Low priority"
            }
        }
        /// Monochrome weight of the priority dot.
        var shade: Double {
            switch self {
            case .high: 1
            case .medium: 0.45
            case .low: 0.18
            }
        }
    }

    let id: String
    /// Title of the capture it came from.
    let session: String
    let kind: Kind
    let priority: Priority
    let title: String
    /// Who said it (nil is you), the full line, and when in the capture.
    var speaker: Person? = nil
    let said: String
    let at: Int
    /// The few words that triggered it, as heard.
    let quote: String
    /// What LiveMind can do about it, or what it found.
    let note: String
    /// Where an insight came from.
    var source: String? = nil
    /// The connected app a Direct-mode task runs in.
    var app: String? = nil
    /// An icon that says what this is about, when the kind alone does not.
    var glyph: String? = nil
    /// The prompt handed to another AI app in Deep link mode.
    var prompt: String = ""
    /// What Ask is asked, and what it answers.
    let question: String
    let answer: AskQA
    /// When this is several things to do, each one in the order it has to
    /// happen. The card in the band shows the first three and opens to all.
    var chain: [ChainStep] = []
    /// What "Add to inbox" files.
    var inbox: Actionable? = nil
    /// The trigger word that made this, when one of yours did.
    var trigger: String? = nil
    /// Someone LiveMind has not heard before. The action is to add them.
    var newVoice: Person? = nil
    var archived = false
    var relevant: Bool?
    var done = false

    var button: String {
        if newVoice != nil { return "Add" }
        switch kind {
        case .task: return "Do it"
        case .flag: return "Ask more"
        case .insight: return "Learn more"
        }
    }

    /// The small line over the title on a quick action: its priority, or what
    /// set it off.
    var tag: String {
        if trigger != nil { return "Trigger word" }
        if newVoice != nil { return "New voice" }
        return priority.label
    }

    /// Where it sits among items of the same priority: work an agent can do for
    /// you leads (a message to send, something for the calendar), then a word of
    /// yours, then a new voice.
    var rank: Int {
        if newVoice != nil { return 2 }
        if trigger != nil { return 1 }
        return 0
    }

    func symbol(direct: Bool) -> String {
        if let glyph { return glyph }
        switch kind {
        // What gets done: a message to send, or something for the calendar.
        case .task: return app == "Calendar" ? "calendar" : "envelope.fill"
        case .flag: return "flag.fill"
        case .insight: return "lightbulb.fill"
        }
    }

    var kindLabel: String {
        switch kind {
        case .task: "Task"
        case .flag: "Flag"
        case .insight: "Insight"
        }
    }

    /// The inbox card for this, written for it or made from what was heard.
    var filed: Actionable {
        inbox ?? Actionable(
            art: app == "Mail" ? .mail : .meeting, source: .meeting, when: "Just now",
            title: title, detail: note, sourceLine: "\(session), today",
            quote: said, primary: "Do it", secondary: nil,
            steps: [ActionStep(title: title)],
            people: speaker.map { [$0] } ?? [], priority: 90)
    }
}

/// One thing to do on the way to a bigger one. It waits for the step before it.
struct ChainStep: Identifiable, Hashable {
    let id: Int
    let title: String
    /// One word for it, for the one line a card has.
    let short: String
    /// Where it happens: "Mail", "Calendar", or LiveMind itself.
    let app: String
    /// What is done there, in a few words.
    let detail: String
    /// What LiveMind has already prepared for it: the email, the event, the task.
    var ready: Ready? = nil

    init(_ id: Int, _ title: String, short: String = "", in app: String, _ detail: String, ready: Ready? = nil) {
        self.id = id
        self.title = title
        self.short = short
        self.app = app
        self.detail = detail
        self.ready = ready
    }

    /// The app, as its name is written.
    var place: String { app == "Mail" ? "Gmail" : app }
}

/// A word, a name or a phrase you have told LiveMind to act on. Said in a
/// capture, it puts its action at the top right away.
struct Trigger: Identifiable, Hashable {
    let id: UUID
    var phrase: String
    /// What happens, as the quick action says it.
    var action: String
    /// Where it happens.
    var with: String
    var on: Bool

    init(id: UUID = UUID(), phrase: String, action: String, with: String = "An agent", on: Bool = true) {
        self.id = id
        self.phrase = phrase
        self.action = action
        self.with = with
        self.on = on
    }

    static let ways = ["An agent", "Reminders", "Calendar", "Mail", "Messages"]

    static func symbol(for way: String) -> String {
        switch way {
        case "Reminders": "bell"
        case "Calendar": "calendar"
        case "Mail": "envelope"
        case "Messages": "message"
        default: "sparkle"
        }
    }
    var symbol: String { Self.symbol(for: with) }

    static let starters = [
        Trigger(phrase: "Remind me", action: "Add a reminder with what I said next", with: "Reminders"),
        Trigger(phrase: "Block time", action: "Hold time on my calendar for what I said", with: "Calendar"),
        Trigger(phrase: "Book a cab", action: "Get a cab to where I said", on: false)
    ]
}

extension People {
    /// Someone new in the room. LiveMind has only her voice, so she has no face yet.
    static let sana = Person(name: "Sana Iyer", relation: "Research. Joined the roadmap sync.", memories: 1)
}

/// A capture LiveMind can follow in this prototype: a scripted conversation
/// and what gets found in it.
struct LiveSession: Identifiable {
    enum Step {
        case hear(Person?, String, topic: String? = nil)
        case working(String)
        case found(String)
    }

    let id: String
    let title: String
    /// "Listening to the meeting".
    let hearing: String
    let people: [Person]
    let art: Illo
    let start: String
    /// Seconds already captured when we join.
    let elapsed: Int
    let items: [LiveItem]
    /// Ids found before we joined.
    let already: [String]
    let steps: [Step]
    /// What keeps being said once everything has been found.
    let ambient: [(Person?, String)]

    func item(_ id: String) -> LiveItem? { items.first { $0.id == id } }
}

extension LiveSession {
    static let roadmap = LiveSession(
        id: "roadmap", title: LiveLog.meeting, hearing: "the meeting",
        people: [People.daniel, People.anmol], art: .meeting,
        start: "3:00 PM", elapsed: 24 * 60 + 12,
        items: [
            LiveItem(
                id: "agenda", session: LiveLog.meeting, kind: .task, priority: .low,
                title: "Share the agenda with Anmol",
                speaker: People.anmol, said: "Can you drop the agenda in the chat?", at: 95,
                quote: "can you drop the agenda in the chat?",
                note: "I shared the agenda in the meeting chat.",
                prompt: "Share today's roadmap sync agenda with Anmol.",
                question: "Did Anmol get the agenda?",
                answer: AskQA(answer: "Yes. The agenda went to the meeting chat a minute after Anmol asked for it.",
                              steps: ["Opening the roadmap sync", "Finding the agenda", "Checking the meeting chat"],
                              citations: [AskCitation(art: .meeting, title: LiveLog.meeting, when: "Today, 3:00 PM")]),
                done: true),
            LiveItem(
                id: "digest", session: LiveLog.meeting, kind: .insight, priority: .medium,
                title: "Memory Lane ships with the weekly digest",
                speaker: People.anmol, said: "When does Memory Lane go out again?", at: 8 * 60 + 52,
                quote: "when does Memory Lane go out again?",
                note: "From Tuesday's roadmap review: both ship together in January.",
                source: "Tue · Q1 roadmap review",
                question: "When does Memory Lane ship?",
                answer: AskQA(answer: "Together with the weekly digest, in the January release. That was agreed in Tuesday's Q1 roadmap review, so the two launch as one story instead of two.",
                              steps: ["Searching this week's meetings", "Found it in the Q1 roadmap review", "Checking nothing changed since"],
                              citations: [AskCitation(art: .meeting, title: "Q1 roadmap review", when: "Tue, 4:00 PM")],
                              followUps: ["What else was agreed in the roadmap review?"])),
            LiveItem(
                id: "kochi", session: LiveLog.meeting, kind: .flag, priority: .high,
                title: "Monday's review lands while you're in Kochi",
                speaker: People.daniel, said: "Where are we on the home PRD? Leadership reads it on Monday.", at: 24 * 60 + 14,
                quote: "leadership reads it on Monday",
                note: "Your calendar has you in Kochi until Tuesday. You'd be joining remotely.",
                glyph: "calendar",
                question: "Does Monday's leadership review clash with my Kochi trip?",
                answer: AskQA(answer: "Yes. The leadership review is Monday at 10:00 AM, and you fly to Kochi on Sunday and stay until Tuesday. You can still join remotely: the stay has wifi, and nothing else is on your calendar that morning. Daniel doesn't know you're away yet.",
                              steps: ["Reading the roadmap sync", "Checking your calendar for Monday", "Checking the Kochi booking"],
                              citations: [AskCitation(art: .meeting, title: LiveLog.meeting, when: "Today, 3:00 PM"),
                                          AskCitation(art: .flight, title: "Booked the Kochi flight", when: "Mon, 9:20 PM")],
                              clip: AskClip(speaker: People.daniel, label: "\(LiveLog.meeting) · 3:24 PM", seconds: 5),
                              followUps: ["Tell Daniel I'll join remotely"])),
            LiveItem(
                id: "aradhana", session: LiveLog.meeting, kind: .task, priority: .high,
                title: LiveLog.actionTitle,
                speaker: People.daniel, said: "Can you loop in Aradhana before the review?", at: 24 * 60 + 38,
                quote: "can you loop in Aradhana before the review?",
                note: "I can draft a message to Aradhana with the PRD outline.",
                app: "Mail",
                prompt: "Draft a short message to Aradhana Biradar. Share the home PRD outline (two pillars, Q1 bets, open questions), mention the leadership review on Monday at 10 AM, and ask for her view by Sunday. Keep it warm and under 80 words.",
                question: "Do it: loop in Aradhana before the review",
                answer: AskQA(answer: "Done. A message to Aradhana is drafted in Mail with the PRD outline, the review time, and one ask for her view by Sunday. It's waiting in your drafts, so you can read it before it goes out.",
                              steps: ["Recalling what Daniel asked", "Opening the home PRD outline", "Drafting in Mail"],
                              citations: [AskCitation(art: .meeting, title: LiveLog.meeting, when: "Today, 3:00 PM")],
                              followUps: ["Send it now", "Make it shorter"]),
                chain: [
                    ChainStep(1, "Pull the home PRD outline", short: "Outline", in: "LiveMind", "From today's design sync",
                              ready: .note("Home PRD, the outline",
                                           "The problem: conversations create promises nobody writes down.\n\nTwo pillars: Smart Stack for what's next, Memory Lane for what happened.\n\nQ1 bets: Memory Lane search, Ask across your week, Android.\n\nOpen questions: privacy review, on-device limits.",
                                           state: "Outline ready")),
                    ChainStep(2, "Send it to Aradhana", short: "Email", in: "Mail", "Asks for her view by Sunday",
                              ready: .mail(to: [People.aradhana], subject: "Home PRD outline, before Monday's review",
                                           "Hi Aradhana,\n\nDaniel is taking the new home to leadership on Monday at 10. Before it goes, I'd love your view on the outline, attached. It is one page.\n\nCould you send your notes by Sunday evening?\n\nThanks,\nGowtham",
                                           attach: "Home PRD outline · 1 page", state: "Draft ready · by Sunday")),
                    ChainStep(3, "Add her to Monday's review", short: "Invite", in: "Calendar", "Mon, 10:00 AM",
                              ready: .event("Leadership review", when: "Mon 14 Dec · 10:00 – 11:00 AM",
                                            guests: [People.daniel, People.anmol, People.aradhana],
                                            note: "Aradhana is added as a guest. She is free from 10 to 11.",
                                            attach: "Home PRD outline · 1 page", state: "Invite ready · Mon, 10 AM")),
                    ChainStep(4, "Hold 30 min for her notes", short: "Notes", in: "Calendar", "Sun, 6:00 PM",
                              ready: .event("Read Aradhana's notes", when: "Sun 13 Dec · 6:00 – 6:30 PM",
                                            note: "After you land in Kochi, and before you write the PRD at 7.",
                                            state: "Ready to add · Sun, 6 PM")),
                    ChainStep(5, "Tell Daniel she's in", short: "Confirm", in: "Mail", "One line, after she replies",
                              ready: .mail(to: [People.daniel], subject: "Aradhana is in for Monday",
                                           "Hi Daniel,\n\nAradhana has the home PRD outline and joins the review on Monday at 10. I'll fold her notes in on Sunday.\n\nGowtham",
                                           state: "Draft ready · after she replies"))
                ],
                inbox: Actionable(
                    art: .meeting, source: .meeting, when: "Just now",
                    title: LiveLog.actionTitle,
                    detail: "Daniel wants her view on the home PRD before Monday's leadership review.",
                    sourceLine: "Roadmap sync, today 3:24 PM",
                    quote: "Can you loop in Aradhana before the review?",
                    primary: "Message Aradhana", secondary: nil,
                    steps: [ActionStep(title: "Send Aradhana the PRD draft"),
                            ActionStep(title: "Ask for her notes by Sunday")],
                    people: [People.daniel, People.aradhana], priority: 101,
                    facts: [Fact(label: "Due", value: "Before Monday"), Fact(label: "For", value: "Aradhana"),
                            Fact(label: "About", value: "Home PRD"), Fact(label: "Asked by", value: "Daniel")],
                    plan: AgentPlan(task: "Loop Aradhana in on the home PRD",
                                    actions: [
                                        AgentAction(.recall, "Recalling the roadmap sync", "Daniel: “Can you loop in Aradhana before the review?”"),
                                        AgentAction(.open, "Opening the home PRD outline", "Two pillars · Q1 bets · open questions"),
                                        AgentAction(.calendar, "Checking the review time", "Leadership review · Mon, 10:00 AM"),
                                        AgentAction(.draft, "Writing to Aradhana", "Sharing the home PRD before Monday. Would love your view by Sunday."),
                                        AgentAction(.check, "Checking the tone", "Short, clear, one ask")],
                                    result: "A message to Aradhana is ready: the PRD outline, the review time, and one ask for her view by Sunday. Read it before it goes out."))),
            LiveItem(
                id: "kunal", session: LiveLog.meeting, kind: .task, priority: .medium,
                title: "Reply to Kunal about the onboarding copy",
                speaker: nil, said: "I'll get back to Kunal on the onboarding copy today.", at: 25 * 60 + 6,
                quote: "I'll get back to Kunal on the onboarding copy today",
                note: "I can draft a reply in Mail with your notes on the first two screens.",
                app: "Mail",
                prompt: "Draft a reply to Kunal Rao about the onboarding copy. Include my notes: screen one is too long, screen two should lead with the benefit. Friendly, four sentences at most.",
                question: "Do it: reply to Kunal about the onboarding copy",
                answer: AskQA(answer: "Done. A reply to Kunal is drafted in Mail with your two notes: screen one runs long, and screen two should lead with the benefit. It's in your drafts.",
                              steps: ["Finding Kunal's last email", "Pulling your notes from the onboarding review", "Drafting in Mail"],
                              citations: [AskCitation(art: .mail, title: "Onboarding review", when: "Thu, 2:00 PM")],
                              followUps: ["Send it now"])),
            LiveItem(
                id: "remind", session: LiveLog.meeting, kind: .task, priority: .high,
                title: "Set a reminder to book the review room",
                speaker: nil, said: "Remind me to book the room for Monday's review.", at: 25 * 60 + 31,
                quote: "remind me to book the room",
                note: "Your trigger word. I can add it to Reminders for 5 PM today.",
                glyph: "bolt.fill",
                prompt: "Add a reminder for 5 PM today: book the room for Monday's leadership review, 10:00 AM.",
                question: "Do it: set a reminder to book the review room",
                answer: AskQA(answer: "Done. A reminder is set for 5:00 PM today: book the room for Monday's leadership review. It's in Reminders, and I'll nudge you here too.",
                              steps: ["Heard your trigger word", "Picking up what you said next", "Adding it to Reminders"],
                              citations: [AskCitation(art: .meeting, title: LiveLog.meeting, when: "Today, 3:00 PM")],
                              followUps: ["Make it 4 PM", "Remind me on Monday too"]),
                trigger: "Remind me"),
            LiveItem(
                id: "voice", session: LiveLog.meeting, kind: .task, priority: .high,
                title: "Add Sana to People?",
                speaker: People.sana, said: "Sorry I'm late. Sana, from research.", at: 25 * 60 + 52,
                quote: "Sana, from research",
                note: "Someone I have not heard before. Add her, and what she says is kept under her name.",
                glyph: "person.crop.circle.badge.plus",
                question: "Who is Sana?",
                answer: AskQA(answer: "Sana Iyer joined the roadmap sync a minute ago and said she is from research. This is the first time I have heard her.",
                              steps: ["Listening to the new voice", "Checking it against people you know"],
                              citations: [AskCitation(art: .meeting, title: LiveLog.meeting, when: "Today, 3:00 PM")]),
                newVoice: People.sana)
        ],
        already: ["agenda", "digest"],
        steps: [
            .hear(People.daniel, "How does Granola handle different meeting formats?", topic: "meeting templates"),
            .hear(People.daniel, "Where are we on the home PRD? Leadership reads it on Monday.", topic: "the Home redesign"),
            .working("Monday's leadership review"),
            .found("kochi"),
            .hear(People.daniel, "Can you loop in Aradhana before the review?"),
            .working("Looping in Aradhana"),
            .found("aradhana"),
            .hear(nil, "Yes. I'll get back to Kunal on the onboarding copy today.", topic: "onboarding copy"),
            .working("A reply to Kunal"),
            .found("kunal"),
            .hear(nil, "Remind me to book the room for Monday's review.", topic: "Monday’s review"),
            .working("Your trigger word"),
            .found("remind"),
            .hear(People.sana, "Sorry I'm late. Sana, from research."),
            .working("A new voice"),
            .found("voice")
        ],
        ambient: [
            (People.daniel, "Otter only sends a transcript, right?"),
            (People.anmol, "I'll share the motion specs by Wednesday."),
            (People.daniel, "Good. Let's keep the scope where it is."),
            (People.anmol, "How does Granola handle different meeting formats?"),
            (People.anmol, "The glass treatment needs one more pass on older phones."),
            (nil, "Agreed. I'll note that down for the critique.")
        ])

    /// What a capture started by hand follows: you, thinking out loud.
    static let note = LiveSession(
        id: "note", title: "Voice note", hearing: "you",
        people: [], art: .focus, start: "", elapsed: 0,
        items: [
            LiveItem(
                id: "note-kunal", session: "Voice note", kind: .task, priority: .medium,
                title: "Send Kunal your onboarding notes",
                speaker: nil, said: "Note to self. Send Kunal my notes on the onboarding copy tonight.", at: 6,
                quote: "send Kunal my notes on the onboarding copy tonight",
                note: "I can draft the email to Kunal with your notes attached.",
                app: "Mail",
                prompt: "Draft an email to Kunal Rao with my notes on the onboarding copy attached. Two lines, friendly.",
                question: "Do it: send Kunal your onboarding notes",
                answer: AskQA(answer: "Done. An email to Kunal is drafted in Mail with your onboarding notes attached. It's in your drafts.",
                              steps: ["Finding your onboarding notes", "Opening Mail", "Drafting the email"],
                              followUps: ["Send it now"])),
            LiveItem(
                id: "note-flight", session: "Voice note", kind: .insight, priority: .low,
                title: "Your flight to Kochi leaves at 2:15 PM",
                speaker: nil, said: "And what time is the flight on Sunday again?", at: 19,
                quote: "what time is the flight on Sunday again?",
                note: "From Monday's booking: IndiGo 6E 514, Sunday 2:15 PM. Leave home by 12:15.",
                source: "Mon · Booked the Kochi flight",
                glyph: "calendar",
                question: "What time is my flight on Sunday?",
                answer: AskQA(answer: "2:15 PM on Sunday, IndiGo 6E 514 from Bengaluru to Kochi. With Sunday traffic you should leave home by 12:15 PM.",
                              steps: ["Searching your bookings", "Found the Kochi flight", "Checking Sunday traffic"],
                              citations: [AskCitation(art: .flight, title: "Booked the Kochi flight", when: "Mon, 9:20 PM")],
                              followUps: ["When should I leave for my flight?"]))
        ],
        already: [],
        steps: [
            .hear(nil, "Note to self. Send Kunal my notes on the onboarding copy tonight.", topic: "onboarding copy"),
            .working("Notes for Kunal"),
            .found("note-kunal"),
            .hear(nil, "And what time is the flight on Sunday again?", topic: "your flight to Kochi"),
            .working("Sunday's flight"),
            .found("note-flight")
        ],
        ambient: [(nil, "That's it for now.")])

    /// What the Mac is capturing, read from the server.
    static let macItems = [
        LiveItem(
            id: "mac-prd", session: "Mac", kind: .insight, priority: .medium,
            title: "The home PRD has two open questions",
            speaker: nil, said: "What was still open on the PRD?", at: 30 * 60,
            quote: "what was still open on the PRD?",
            note: "From Tuesday's roadmap review: pricing for the digest, and who owns onboarding.",
            source: "Tue · Q1 roadmap review",
            question: "What is still open on the home PRD?",
            answer: AskQA(answer: "Two things: how the weekly digest is priced, and who owns onboarding after launch. Both came up in Tuesday's Q1 roadmap review and neither has an owner yet.",
                          steps: ["Searching this week's meetings", "Found it in the Q1 roadmap review", "Checking what's still open"],
                          citations: [AskCitation(art: .meeting, title: "Q1 roadmap review", when: "Tue, 4:00 PM")]))
    ]
}

// MARK: - The log

/// The capture in progress and everything it has found, shared by every screen.
///
/// The live card, the dock, the lock screen, Memory Lane and Ask all read from
/// here, so something caught in a meeting shows up everywhere.
@Observable
final class LiveLog {
    /// Where the action Daniel raised stands.
    enum Stage { case none, filed, handled }
    /// Where the day is relative to the meeting being captured.
    enum Phase { case before, during, after }
    enum Capture { case idle, capturing, paused, interrupted, summarizing }
    /// How "Do it" runs: handed to another AI app, or done here through a connected app.
    enum Mode: String, CaseIterable { case deepLink = "Deep link", direct = "Direct" }
    enum Plan { case free, pro }
    enum Feed { case loaded, loading, failed }

    var stage: Stage = .none
    /// Set by any screen that wants Ask to answer something.
    var ask: AskRequest?
    /// Flags that have been dealt with, and the receipt each left: the slot that
    /// was held, or what the AI app came back with.
    var handled: [String: String] = [:]
    /// Projects you started yourself, newest first, and the rules you have set
    /// or changed. A project without one keeps the rule LiveMind worked out.
    var madeProjects: [Project] = []
    var projectRules: [Project.ID: ProjectRule] = [:]

    var capture: Capture = .idle
    var session: LiveSession? {
        didSet { discussion = nil; shownCueIDs.removeAll() }
    }
    @ObservationIgnored var shownCueIDs: Set<String> = []
    /// Topic cues accompany the demo transcript, independent of suggested tasks.
    struct Discussion: Equatable {
        let topic: String
        let speaker: String?
    }
    private(set) var discussion: Discussion?
    /// Everything found so far, oldest first.
    var items: [LiveItem] = []
    var mac: [LiveItem] = LiveSession.macItems
    /// What LiveMind is preparing right now.
    var working: String?
    var speaker: Person?
    var heard = ""
    /// Notes typed in during a capture, by session.
    var notes: [String: [Memory.Line]] = [:]
    /// Moments marked by hand during a capture, by session: seconds in.
    var marks: [String: [Int]] = [:]
    /// People added to a memory after it was made, by its title.
    var added: [String: [Person]] = [:]

    /// People taken off a memory by hand, by its title.
    var removed: [String: Set<Person.ID>] = [:]

    /// Everyone on a memory: who was there, then who was added, less anyone taken off.
    func people(in memory: Memory) -> [Person] {
        let gone = removed[memory.title] ?? []
        return (memory.people + (added[memory.title] ?? [])).filter { !gone.contains($0.id) }
    }
    func add(_ people: [Person], to memory: Memory) {
        // Someone who was there and was taken off comes back where they were.
        removed[memory.title]?.subtract(people.map(\.id))
        let have = Set((memory.people + (added[memory.title] ?? [])).map(\.id))
        added[memory.title, default: []] += people.filter { !have.contains($0.id) }
    }
    func remove(_ people: [Person], from memory: Memory) {
        let ids = Set(people.map(\.id))
        added[memory.title]?.removeAll { ids.contains($0.id) }
        removed[memory.title, default: []].formUnion(ids)
    }

    /// The words you have set to act on. Settings edits them.
    var triggers: [Trigger] = Trigger.starters
    /// People added from a "new voice" prompt, newest last.
    var joined: [Person] = []

    /// Something a trigger word made only counts while that word is switched on.
    private func allowed(_ item: LiveItem) -> Bool {
        guard let word = item.trigger else { return true }
        return triggers.contains { $0.on && $0.phrase.caseInsensitiveCompare(word) == .orderedSame }
    }

    var mode: Mode = .deepLink
    var plan: Plan = .free
    var keepAudio = true
    var feed: Feed = .loaded
    /// The app as it is before anything has been captured.
    var fresh = UserDefaults.standard.bool(forKey: "firstOpen")
    /// How a flight's ticket is drawn. A prototype switch.
    var ticket: TicketStyle = .atLaunch
    /// Another device signed in to this account is capturing.
    var onMac = false
    /// A task waiting on the "Do it with" sheet.
    var handoff: LiveItem?
    /// How many steps of a chain are finished, by item, and the chain being
    /// worked through right now.
    /// The steps of something that have been done, by its key: a quick
    /// action's id, or a task's title. Any one can be done by itself.
    var stepsDone: [String: Set<Int>] = [:]
    /// The step "Do it" is on right now, by the same key.
    var stepNow: [String: Int] = [:]
    var chainRunning: String?
    @ObservationIgnored private var chainTask: Task<Void, Never>?
    /// The capture that just finished, shown where the live card was.
    var ready: Memory?
    /// Captures started by hand that have ended.
    var finished: [Memory] = []

    private(set) var place: Phase = .during
    private(set) var clock = "3:24 PM"
    private var roadmapStopped = false
    private var stopClock = "3:25 PM"
    private var cursor: [String: Int] = [:]
    private var runner: Task<Void, Never>?
    private var began = Date()
    private var banked: TimeInterval = 0

    static let meeting = "Roadmap sync"
    static let actionTitle = "Loop in Aradhana before the review"
    static let question = "What did Daniel say about Aradhana?"

    var phase: Phase { place == .during && roadmapStopped ? .after : place }
    var active: Bool { capture != .idle }

    // MARK: Reading

    func found(in title: String) -> [LiveItem] { items.filter { $0.session == title } }
    var pendingCues: [LiveItem] {
        guard active, capture != .summarizing else { return [] }
        return current.reversed().filter { $0.kind == .task && !$0.done && !$0.archived }
    }

    var current: [LiveItem] { session.map { found(in: $0.title) } ?? [] }

    /// Seconds captured so far.
    func seconds(at date: Date = .now) -> Int {
        Int(banked + (capture == .capturing ? date.timeIntervalSince(began) : 0))
    }

    static func time(_ s: Int) -> String {
        s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
                  : String(format: "%d:%02d", s / 60, s % 60)
    }

    /// What has been said so far in the capture, for the live transcript.
    var transcript: [Memory.Line] {
        guard let session else { return [] }
        let seed = session.id == "roadmap" ? recording.transcript : []
        let found = current.map { Memory.Line(speaker: $0.speaker, at: $0.at, text: $0.said) }
        return (seed + found + (notes[session.id] ?? [])).sorted { $0.at < $1.at }
    }

    // MARK: Moving through the week

    /// The demo moved to another moment. The roadmap sync is only running at 3:24 PM.
    func enter(_ place: Phase, clock: String) {
        self.place = place
        self.clock = clock
        runner?.cancel()
        working = nil
        heard = ""
        speaker = nil
        if place == .during, !roadmapStopped, !fresh {
            let s = LiveSession.roadmap
            for id in s.already where !items.contains(where: { $0.id == id }) {
                if let item = s.item(id) { items.append(item) }
            }
            session = s
            banked = TimeInterval(s.elapsed)
            began = .now
            capture = .capturing
            run()
        } else {
            session = nil
            capture = .idle
            if place == .after { revealRoadmap() }
        }
    }

    /// Once the meeting is over, everything in it has been found.
    private func revealRoadmap() {
        for item in LiveSession.roadmap.items where !items.contains(where: { $0.id == item.id }) && allowed(item) {
            items.append(item)
        }
    }

    // MARK: Capture controls

    /// Start a capture by hand.
    func start() {
        guard capture == .idle else { return }
        let s = LiveSession.note
        items.removeAll { $0.session == s.title }
        notes[s.id] = nil
        marks[s.id] = nil
        cursor[s.id] = 0
        ready = nil
        session = s
        banked = 0
        began = .now
        Haptics.medium()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.84)) { capture = .capturing }
        run()
    }

    func pause() {
        guard capture == .capturing else { return }
        banked += Date().timeIntervalSince(began)
        Haptics.medium()
        withAnimation(.snappy) {
            capture = .paused
            working = nil
        }
    }

    func resume() {
        guard capture == .paused || capture == .interrupted else { return }
        began = .now
        Haptics.medium()
        withAnimation(.snappy) { capture = .capturing }
    }

    /// Another app took the microphone.
    func interrupt() {
        guard capture == .capturing else { return }
        banked += Date().timeIntervalSince(began)
        Haptics.rigid()
        withAnimation(.snappy) {
            capture = .interrupted
            working = nil
        }
    }

    /// The demo clock stays fixed while a capture runs.
    private func endTime(from start: String, duration: TimeInterval) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "h:mm a"
        guard let time = formatter.date(from: start) else { return start }
        return formatter.string(from: time.addingTimeInterval(duration))
    }

    func stop() {
        guard let s = session, capture != .idle, capture != .summarizing else { return }
        if capture == .capturing { banked += Date().timeIntervalSince(began) }
        runner?.cancel()
        Haptics.rigid()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
            capture = .summarizing
            working = nil
            heard = ""
            speaker = nil
        }
        Task {
            try? await Task.sleep(for: .seconds(4))
            guard capture == .summarizing, session?.id == s.id else { return }
            let memory: Memory
            if s.id == "roadmap" {
                roadmapStopped = true
                stopClock = endTime(from: recording.start, duration: banked)
                memory = roadmapMemory()
            } else {
                memory = noteMemory(s)
                finished.insert(memory, at: 0)
            }
            Haptics.success()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
                capture = .idle
                session = nil
                ready = memory
            }
        }
    }

    func addNote(_ text: String) {
        guard let session else { return }
        notes[session.id, default: []].append(.init(speaker: nil, at: seconds(), text: "Note: " + text))
    }

    /// "Mark this moment": a bookmark at this point in the capture. It shows up
    /// with the key moments of the recording.
    func mark() {
        guard let session else { return }
        marks[session.id, default: []].append(seconds())
    }

    // MARK: Acting on what was found

    func item(_ id: String) -> LiveItem? { (items + mac).first { $0.id == id } }

    func archiveCue(_ id: String) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].archived = true
    }

    func rateCue(_ id: String, relevant: Bool) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].relevant = items[i].relevant == relevant ? nil : relevant
    }

    func setDone(_ id: String, _ done: Bool = true) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
            if let i = items.firstIndex(where: { $0.id == id }) { items[i].done = done }
            if let i = mac.firstIndex(where: { $0.id == id }) { mac[i].done = done }
        }
        if id == "aradhana" { stage = done ? .handled : (stage == .handled ? .none : stage) }
    }

    func dismiss(_ id: String) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
            items.removeAll { $0.id == id }
            mac.removeAll { $0.id == id }
        }
    }

    /// The button on an item: Do it, Ask more or Learn more.
    func act(on item: LiveItem) {
        if let person = item.newVoice {
            // Yes to the prompt: she is someone you know now.
            Haptics.success()
            if !joined.contains(person) { joined.append(person) }
            setDone(item.id)
            return
        }
        Haptics.light()
        switch item.kind {
        case .task where mode == .deepLink:
            handoff = item
        case .task:
            // Direct: it runs here, in LiveMind's own chat, through the connected app.
            ask = AskRequest(question: item.question, qa: item.answer)
            setDone(item.id)
        case .flag, .insight:
            ask = AskRequest(question: item.question, qa: item.answer)
        }
    }

    /// Do it, on something with steps: each one is done in turn, and the next
    /// only starts when the one before it has finished.
    func runChain(_ item: LiveItem) {
        runSteps(item.id, item.chain) { [weak self] in self?.setDone(item.id) }
    }

    /// The steps that are left, one after the other, under `key`.
    func runSteps(_ key: String, _ steps: [ChainStep], finish: @escaping () -> Void = {}) {
        let left = steps.filter { !(stepsDone[key] ?? []).contains($0.id) }
        guard !left.isEmpty, chainRunning == nil else { return }
        Haptics.medium()
        withAnimation(.snappy) { chainRunning = key }
        chainTask?.cancel()
        chainTask = Task { @MainActor in
            for (n, step) in left.enumerated() {
                withAnimation(.snappy) { stepNow[key] = step.id }
                try? await Task.sleep(for: .milliseconds(n == 0 ? 900 : 1150))
                if Task.isCancelled { return }
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { stepsDone[key, default: []].insert(step.id) }
                if n == left.count - 1 { Haptics.success() } else { Haptics.light() }
            }
            withAnimation(.snappy) { stepNow[key] = nil }
            // Finished: it stays a moment, so the last tick is seen, then leaves.
            try? await Task.sleep(for: .milliseconds(1500))
            if Task.isCancelled { return }
            withAnimation(.snappy) { chainRunning = nil }
            finish()
        }
    }

    /// One step, done by itself. When it was the last one left, `finish` runs
    /// after a moment, as it does when "Do it" gets there.
    func tick(_ step: ChainStep, key: String, of steps: [ChainStep], finish: @escaping () -> Void = {}) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { stepsDone[key, default: []].insert(step.id) }
        guard steps.allSatisfy({ stepsDone[key]?.contains($0.id) == true }) else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1500))
            finish()
        }
    }

    /// Keep something with steps as a project of its own. Its steps become the
    /// project's notes, and the people on it are who it was about.
    func makeProject(from item: LiveItem, people: [Person]) {
        guard !madeProjects.contains(where: { $0.title == item.title }) else { return }
        let filed = item.filed
        let project = Project(title: item.title, note: filed.detail, art: filed.art, memories: 2, people: people)
        var rule = ProjectRule(people: people)
        rule.auto = false
        projectRules[project.id] = rule
        madeProjects.insert(project, at: 0)
    }

    // MARK: Memory Lane

    /// The recording of the roadmap sync. Made once so it keeps its identity.
    private let recording = Memory(
        start: "3:00 PM", end: "3:25 PM", title: LiveLog.meeting, summary: "",
        people: [People.daniel, People.anmol], art: .meeting,
        transcript: [
            .init(speaker: People.daniel, at: 5, text: "Quick one before the weekend. Roadmap first."),
            .init(speaker: nil, at: 12, text: "Home is on track. Smart Stack and Memory Lane both build."),
            .init(speaker: People.anmol, at: 8 * 60 + 40, text: "Motion is the last open piece on my side.")
        ],
        moments: [.init(at: 0, title: "Roadmap status"), .init(at: 8 * 60 + 40, title: "Motion still open")])

    private func roadmapMemory() -> Memory {
        var m = recording
        let over = phase == .after
        let found = found(in: Self.meeting).sorted { $0.at < $1.at }
        m.live = !over
        m.end = roadmapStopped ? stopClock : over ? "3:45 PM" : "3:25 PM"
        m.audio = keepAudio
        m.captured = true
        m.summary = !over ? "Recording now. Anything that needs you is noted as it comes up."
            : stage == .handled ? "Home is on track for Monday, and Aradhana is looped in."
            : "Home is on track for Monday. Daniel wants Aradhana looped in first."
        m.transcript += found.map { .init(speaker: $0.speaker, at: $0.at, text: $0.said) }
        m.transcript += notes["roadmap"] ?? []
        m.transcript.sort { $0.at < $1.at }
        m.moments += found.filter { $0.id != "agenda" && $0.newVoice == nil }.map { .init(at: $0.at, title: $0.title) }
        m.moments += (marks["roadmap"] ?? []).map { .init(at: $0, title: "Marked by you") }
        m.moments.sort { $0.at < $1.at }
        return m
    }

    private func noteMemory(_ s: LiveSession) -> Memory {
        let found = found(in: s.title)
        var m = Memory(start: clock, end: endTime(from: clock, duration: banked), title: s.title,
                       summary: found.isEmpty ? "A short note to yourself. Nothing in it needed you."
                           : "A short note to yourself. " + (found.count == 1 ? "One thing" : "\(found.count) things") + " came out of it.",
                       people: [], art: s.art,
                       transcript: found.map { .init(speaker: nil, at: $0.at, text: $0.said) } + (notes[s.id] ?? []),
                       moments: (found.map { Memory.Moment(at: $0.at, title: $0.title) }
                                 + (marks[s.id] ?? []).map { Memory.Moment(at: $0, title: "Marked by you") })
                           .sorted { $0.at < $1.at })
        m.audio = keepAudio
        m.captured = true
        return m
    }

    /// The week, with today carrying whatever was captured.
    func days(_ base: [DayDigest]) -> [DayDigest] {
        guard var today = base.last else { return base }
        if fresh {
            return [DayDigest(weekday: today.weekday, dayNumber: today.dayNumber, title: today.title, date: today.date,
                              headline: finished.isEmpty ? "Nothing captured yet." : "Your first capture is in.",
                              art: .focus, talkMinutes: finished.isEmpty ? 0 : 1, memories: finished)]
        }
        var new = finished
        if phase != .before { new.append(roadmapMemory()) }
        today.memories.insert(contentsOf: new, at: 0)
        return base.dropLast() + [today]
    }

    /// The answer Ask gives about Aradhana, once there is something to say.
    var answer: AskQA? {
        guard stage != .none else { return nil }
        let status = stage == .handled
            ? "That's done. She has the PRD outline and a note asking for her view by Sunday, and you approved it before it went out."
            : "It's in Important and hasn't gone out yet."
        return AskQA(
            answer: "He asked you to loop her in before Monday's leadership review. He wants her view on the home PRD first. " + status,
            steps: ["Searching today's conversations", "Found Aradhana in the roadmap sync", "Checking what happened next"],
            citations: [AskCitation(art: .meeting, title: Self.meeting, when: "Today, 3:00 PM")],
            clip: AskClip(speaker: People.daniel, label: "\(Self.meeting) · 3:24 PM", seconds: 6),
            followUps: ["When is the leadership review?"])
    }

    // MARK: Right now

    /// Who is in the capture, by first name: "Daniel and Anmol".
    var room: String {
        let names = (session?.people ?? []).map { $0.name.split(separator: " ").first.map(String.init) ?? $0.name }
        return names.isEmpty ? "yourself" : names.formatted(.list(type: .and))
    }

    /// "Catch me up": what the last few minutes of the capture were about, and
    /// what they leave you with. It only mentions what has been heard so far.
    var catchUp: AskRequest {
        let name = session?.title ?? Self.meeting
        let heard = Set(current.map(\.id))
        var lines: [String] = []
        if session?.id == "roadmap" {
            lines.append("Daniel asked where the home PRD stands. Leadership reads it on Monday.")
            if heard.contains("kochi") { lines.append("That review lands while you're in Kochi, so you'd be joining remotely.") }
            if heard.contains("aradhana") { lines.append("He wants Aradhana looped in before then.") }
            if heard.contains("kunal") { lines.append("You said you'd get back to Kunal on the onboarding copy today.") }
        } else {
            let recent = current.suffix(3).map(\.title)
            lines.append(recent.isEmpty ? "Nothing in the last five minutes needed you."
                                        : "Here's what came up: " + recent.joined(separator: "; ") + ".")
        }
        var answer = lines.joined(separator: " ")
        let open = current.filter { $0.kind == .task && !$0.done }.count
        if open > 0 { answer += "\n\n" + (open == 1 ? "One thing is" : "\(open) things are") + " waiting on you." }

        return AskRequest(
            question: "Catch me up on the last 5 minutes",
            qa: AskQA(answer: answer,
                      steps: ["Going back 5 minutes in \(name)", "Reading what was said", "Checking what it leaves you with"],
                      citations: [AskCitation(art: session?.art ?? .meeting, title: name, when: "Live · \(Self.time(seconds()))")],
                      clip: session?.id == "roadmap" ? AskClip(speaker: People.daniel, label: "\(name) · 3:24 PM", seconds: 5) : nil,
                      followUps: session?.id == "roadmap" ? ["When is the leadership review?"] : []))
    }

    /// "Draft the follow-up": what was agreed and who owns it, as a note to the room.
    var followUp: AskRequest {
        let name = session?.title ?? Self.meeting
        let heard = Set(current.map(\.id))
        var points: [String] = []
        if session?.id == "roadmap" {
            points.append("Home is on track for Monday's leadership review")
            if heard.contains("digest") { points.append("Memory Lane ships with the weekly digest in January") }
            if heard.contains("aradhana") { points.append("I'll loop in Aradhana before the review") }
            if heard.contains("kunal") { points.append("I'll get back to Kunal on the onboarding copy today") }
            points.append("Anmol is closing out motion")
        } else {
            points = current.map(\.title)
        }
        let body = points.isEmpty ? "Nothing has been agreed yet, so there is nothing to send."
            : "Here's a follow-up for \(room):\n\n" + points.map { "• " + $0 }.joined(separator: "\n")
              + "\n\nIt's a draft. I'll hold it until the capture ends, so anything that comes up next gets added."

        return AskRequest(
            question: "Draft the follow-up for \(name)",
            qa: AskQA(answer: body,
                      steps: ["Reading \(name) so far", "Pulling out what was agreed and who owns it", "Writing it as a short note"],
                      citations: [AskCitation(art: session?.art ?? .meeting, title: name, when: "Live · \(Self.time(seconds()))")]))
    }

    // MARK: The scripted capture

    private func run() {
        runner?.cancel()
        guard let s = session else { return }
        runner = Task {
            try? await Task.sleep(for: .milliseconds(1600))
            while !Task.isCancelled, session?.id == s.id {
                guard capture == .capturing else {
                    try? await Task.sleep(for: .milliseconds(300))
                    continue
                }
                let i = cursor[s.id, default: 0]
                if i < s.steps.count {
                    await play(s.steps[i], in: s)
                } else {
                    let line = s.ambient[(i - s.steps.count) % s.ambient.count]
                    await say(line.0, line.1)
                    if !Task.isCancelled, i == s.steps.count, s.id == LiveSession.roadmap.id {
                        discussion = Discussion(topic: "design details", speaker: nil)
                    }
                    try? await Task.sleep(for: .seconds(2.6))
                }
                if Task.isCancelled { return }
                cursor[s.id] = i + 1
            }
        }
    }

    private func play(_ step: LiveSession.Step, in s: LiveSession) async {
        switch step {
        case .hear(let person, let text, let topic):
            await say(person, text)
            if text.contains("Granola") { try? await Task.sleep(for: .seconds(5)) }
            guard !Task.isCancelled, session?.id == s.id else { return }
            if let topic {
                discussion = Discussion(topic: topic, speaker: person?.name.split(separator: " ").first.map(String.init))
            }
            try? await Task.sleep(for: .milliseconds(600))
        case .working(let topic):
            withAnimation(.snappy) { working = topic }
            try? await Task.sleep(for: .seconds(2.4))
        case .found(let id):
            guard !Task.isCancelled, let item = s.item(id) else { return }
            guard allowed(item) else {
                withAnimation(.snappy) { working = nil }
                return
            }
            Haptics.soft()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.82)) {
                working = nil
                if !items.contains(where: { $0.id == id }) { items.append(item) }
            }
            try? await Task.sleep(for: .seconds(4))
        }
    }

    private func say(_ person: Person?, _ text: String) async {
        withAnimation(.snappy) { speaker = person }
        heard = ""
        for word in text.split(separator: " ") {
            heard += (heard.isEmpty ? "" : " ") + word
            try? await Task.sleep(for: .milliseconds(130))
            if Task.isCancelled { return }
        }
    }
}
