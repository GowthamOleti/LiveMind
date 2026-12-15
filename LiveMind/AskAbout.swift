import SwiftUI

/// Ask, kept to one task or one project. What it suggests, and what it answers
/// from, is that task or project and nothing else.
struct AskScope: Identifiable {
    let id = UUID()
    /// "task" or "project".
    let noun: String
    let title: String
    let art: Illo
    /// What to suggest, in order.
    var starters: [String] = []
    /// Answers written from the task or project itself. A question that is not
    /// here is answered the way Ask answers anything.
    var answers: [String: AskQA] = [:]

    fileprivate mutating func add(_ question: String, _ qa: AskQA) {
        starters.append(question)
        answers[question] = qa
    }
}

extension AskScope {
    /// Ask about a task: what is left, where it came from, who is on it.
    static func task(_ item: Actionable, steps: [ActionStep], people: [Person]) -> AskScope {
        var scope = AskScope(noun: "task", title: item.title, art: item.art)
        let cite = [AskCitation(art: item.art, title: item.title, when: item.when)]

        // The question this task is most often asked, when Ask has one.
        if let known = known(item.title) { scope.starters.append(known) }

        let open = steps.filter { !$0.done }.map(\.title)
        let left: String = switch open.count {
        case 0: "Nothing is left. Mark it done when you are happy with it."
        case 1: "One thing: \(open[0].lowercasedFirst)."
        default: "\(open.count) things, in this order:\n\n"
            + open.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
        }
        scope.add("What's left to do?",
                  AskQA(answer: left, steps: ["Reading the task", "Checking what is ticked off"], citations: cite))

        var from = "From \(item.sourceLine)."
        if let quote = item.quote, !quote.isEmpty { from += " The words were: “\(quote)”" }
        scope.add("Where did this come from?",
                  AskQA(answer: from, steps: ["Finding where it was said", "Reading that moment"], citations: cite))

        if !people.isEmpty {
            let names = ListFormatter.localizedString(byJoining: people.map(\.name))
            scope.add("Who is on this?",
                      AskQA(answer: people.count == 1 ? "Only \(names)." : "\(names).",
                            steps: ["Reading the task", "Checking who was in the conversation"], citations: cite))
        }
        return scope
    }

    /// Ask about a project: the latest, what is open, what was decided, who said what.
    static func project(_ project: Project, todos: [String], people: [Person]) -> AskScope {
        var scope = AskScope(noun: "project", title: project.title, art: project.art)
        let talks = project.talks
        let week = [AskCitation(art: project.art, title: project.title, when: "This week")]
        let heard = talks.prefix(3).map { AskCitation(art: $0.memory.art, title: $0.memory.title, when: $0.when) }
        let cite = heard.isEmpty ? week : Array(heard)

        scope.add("What's the latest on \(project.title)?",
                  AskQA(answer: project.note + " That comes from \(project.memories) memories this week.",
                        steps: ["Gathering everything about \(project.title)", "Reading \(project.memories) memories",
                                "Checking what's still open"],
                        citations: cite))

        let open: String = switch todos.count {
        case 0: "Nothing is open on this project right now."
        case 1: "One thing: \(todos[0].lowercasedFirst)."
        default: "\(todos.count) things:\n\n" + todos.map { "• \($0)" }.joined(separator: "\n")
        }
        scope.add("What's still open?",
                  AskQA(answer: open, steps: ["Reading the project", "Checking what is still to do"], citations: cite))

        if !project.notes.isEmpty {
            scope.add("What was decided?",
                      AskQA(answer: project.notes.map { "• \($0)" }.joined(separator: "\n"),
                            steps: ["Reading \(max(talks.count, 1)) conversations", "Pulling out what was agreed"],
                            citations: cite))
        }

        let said = project.said.prefix(3)
        if !said.isEmpty {
            let lines = said.map { "\($0.line.speaker?.name.components(separatedBy: " ").first ?? "You"): “\($0.line.text)”" }
            scope.add("Who said what?",
                      AskQA(answer: lines.joined(separator: "\n\n"),
                            steps: ["Searching the project's conversations", "Finding the lines that mattered"],
                            citations: said.map { AskCitation(art: $0.talk.memory.art, title: $0.talk.memory.title,
                                                              when: $0.talk.when) }))
        }
        return scope
    }

    /// A question Ask already has a full answer for, about this task.
    private static func known(_ title: String) -> String? {
        let t = title.lowercased()
        if t.contains("flight") { return "When should I leave for my flight?" }
        if t.contains("meera") { return "Where should I take Meera tomorrow?" }
        if t.contains("prd") { return "What did Daniel ask me for?" }
        if t.contains("kunal") { return "What did I promise Kunal?" }
        return nil
    }
}

private extension String {
    /// For a title set into the middle of a sentence. A name keeps its capital.
    var lowercasedFirst: String {
        guard let first, let second = dropFirst().first, second.isLowercase else { return self }
        let word = prefix { $0 != " " }
        // "Send", "Book" and the like are verbs; a short list of names is not.
        let names = ["Meera", "Kunal", "Daniel", "Aradhana", "Anmol", "Rahul", "Priya", "Kochi"]
        return names.contains(String(word)) ? self : first.lowercased() + dropFirst()
    }
}

/// Ask on a page of its own: a round glass button that says so.
struct AskRound: View {
    var size: CGFloat = 56
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Ask")
                .font(.lm(.subheadline, .semibold))
                .foregroundStyle(LM.ink)
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .glassEffect(.regular.tint(.white.opacity(0.6)).interactive(), in: .circle)
        .accessibilityLabel("Ask about this")
    }
}
