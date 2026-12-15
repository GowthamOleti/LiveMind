import SwiftUI

// MARK: - What is already prepared

/// What LiveMind has already prepared for one step, so doing it is a look and
/// a tap: an email that is written, an event that is filled in, a task with
/// its owner and its date.
struct Ready: Hashable {
    enum Kind { case mail, event, assign, note }

    let kind: Kind
    /// The word on the row's button, while it happens, and once it has.
    let verb: String
    let doing: String
    let did: String
    /// The button on the sheet: "Send email".
    let action: String
    /// The row's second line: "Draft ready · by Sunday".
    let state: String
    /// Who it goes to, who is invited, or who gets the task.
    var people: [Person] = []
    /// The subject, the event's name, or the task.
    var headline = ""
    /// An event's time, or the day a task is due.
    var when = ""
    /// The email, the note that goes with a task, or what a page holds.
    var body = ""
    /// What goes with it.
    var attach: String? = nil

    /// An email that is already written.
    static func mail(to people: [Person], subject: String, _ body: String,
                     attach: String? = nil, state: String = "Draft ready") -> Ready {
        Ready(kind: .mail, verb: "Send", doing: "Sending", did: "Sent", action: "Send email", state: state,
              people: people, headline: subject, body: body, attach: attach)
    }

    /// An event that is filled in, with who is coming.
    static func event(_ title: String, when: String, guests: [Person] = [], note: String = "",
                      attach: String? = nil, state: String = "Ready to add") -> Ready {
        Ready(kind: .event, verb: "Add", doing: "Adding", did: "Added", action: "Add to calendar", state: state,
              people: guests, headline: title, when: when, body: note, attach: attach)
    }

    /// A task with its owner, its date and the note that goes to them.
    static func assign(to person: Person, _ task: String, due: String, note: String,
                       state: String = "Ready to assign") -> Ready {
        Ready(kind: .assign, verb: "Assign", doing: "Assigning", did: "Assigned",
              action: "Assign to \(person.first)", state: state,
              people: [person], headline: task, when: due, body: note)
    }

    /// Something LiveMind put together, to look over.
    static func note(_ title: String, _ lines: String, state: String = "Ready") -> Ready {
        Ready(kind: .note, verb: "Use", doing: "Saving", did: "Kept", action: "Looks good", state: state,
              headline: title, body: lines)
    }
}

extension Person {
    /// The name people are called by.
    var first: String { name.split(separator: " ").first.map(String.init) ?? name }
}

extension ChainStep {
    /// What is ready for this step: written for it, or made from what it is.
    var prepared: Ready {
        if let ready { return ready }
        switch app {
        case "Mail": return .mail(to: [], subject: title, detail)
        case "Calendar": return .event(title, when: detail)
        default: return .note(title, detail)
        }
    }
}

// MARK: - The list

/// Steps as things that are ready. Each row says what is prepared and has its
/// own button, so any one of them can be done by itself; the number keeps the
/// order they were meant in.
struct ReadyList: View {
    let steps: [ChainStep]
    var done: Set<Int>
    /// The one being done right now, when "Do it" is running through them.
    var now: Int? = nil
    var onOpen: (ChainStep) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(steps) { step in
                Button {
                    Haptics.light()
                    onOpen(step)
                } label: {
                    row(step)
                }
                .buttonStyle(ReadyRowStyle())
            }
        }
    }

    private func row(_ step: ChainStep) -> some View {
        let ready = step.prepared
        let isDone = done.contains(step.id)
        let current = now == step.id
        let lit = LM.ink, dim = LM.ink.opacity(0.12)

        return HStack(spacing: 14) {
            VStack(spacing: 3) {
                Capsule().fill(isDone || current ? lit : dim)
                    .frame(width: 1.5)
                    .frame(maxHeight: .infinity)
                    .opacity(step.id == steps.first?.id ? 0 : 1)
                ChainMarker(number: step.id, finished: isDone, current: current,
                            size: 22, ink: LM.ink, onInk: .white)
                Capsule().fill(isDone ? lit : dim)
                    .frame(width: 1.5)
                    .frame(maxHeight: .infinity)
                    .opacity(step.id == steps.last?.id ? 0 : 1)
            }
            .frame(width: 22)

            VStack(alignment: .leading, spacing: 3) {
                Text(step.title)
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(isDone ? LM.ink2 : LM.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.88)
                HStack(spacing: 6) {
                    ReadyMark(ready: ready, size: 14)
                    // Once it is done, "ready" no longer applies: keep who or when.
                    Text(isDone ? (ready.state.components(separatedBy: " · ").last ?? ready.state) : ready.state)
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.9)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Its own button: what it does, in one word. Once done, the word
            // for that, and no button.
            ZStack(alignment: .trailing) {
                if isDone {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                        Text(ready.did)
                    }
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink2)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
                } else {
                    Text(current ? ready.doing : ready.verb)
                        .font(.lm(.footnote, .semibold))
                        .foregroundStyle(LM.ink)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .lit(lift: 0.8)
                        .opacity(current ? 0.6 : 1)
                        .contentTransition(.opacity)
                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                }
            }
        }
        .frame(height: 64)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(step.id): \(step.title). \(ready.state)\(isDone ? ". \(ready.did)" : "")")
        .accessibilityHint(isDone ? "Shows what was \(ready.did.lowercased())" : "Opens it, ready to \(ready.verb.lowercased())")
    }
}

/// A row gives a little under the finger, so it reads as something to press.
private struct ReadyRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.55 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Where a step happens, or who it goes to: Gmail, Google Calendar, a face.
struct ReadyMark: View {
    let ready: Ready
    var size: CGFloat = 14

    var body: some View {
        switch ready.kind {
        case .mail:
            Image("logo-gmail").resizable().scaledToFit().frame(width: size, height: size)
        case .event:
            GoogleCalendarMark(size: size)
        case .assign:
            if let person = ready.people.first {
                Avatar(person: person, size: size + 2)
            } else {
                Image(systemName: "person.fill").font(.system(size: size * 0.8)).foregroundStyle(LM.ink2)
            }
        case .note:
            Image(systemName: "sparkle")
                .font(.system(size: size * 0.86, weight: .semibold))
                .foregroundStyle(LM.ink)
                .frame(width: size, height: size)
        }
    }
}

// MARK: - The sheet

/// One step, already prepared: the email as written, the event as it will go
/// on the calendar, the task with its owner. One look, one button.
struct ReadySheet: View {
    let step: ChainStep
    /// How many steps there are, for "Step 2 of 5".
    let count: Int
    /// It has been done already; the sheet shows what went.
    var done = false
    var onDone: () -> Void

    @Environment(\.dismiss) private var dismiss
    private enum Phase { case ready, doing, did }
    @State private var phase: Phase = .ready
    /// How tall the title and the prepared thing came out, so the sheet can
    /// be exactly as tall as what it holds.
    @State private var headHeight: CGFloat = 0
    @State private var paperHeight: CGFloat = 0

    private var ready: Ready { step.prepared }
    private var finished: Bool { done || phase == .did }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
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
                Text("Step \(step.id) of \(count)")
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink2)
                Spacer()
                Color.clear.frame(width: 36, height: 36)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(step.title)
                    .font(.display(24))
                    .tracking(-0.6)
                    .foregroundStyle(LM.ink)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    ReadyMark(ready: ready, size: 14)
                    Text(finished ? ready.did : ready.state)
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink2)
                        .lineLimit(1)
                        .contentTransition(.opacity)
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headHeight = $0 }
            .padding(.top, 18)

            ScrollView {
                paper
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { paperHeight = $0 }
                    .padding(.top, 18)
                    .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)

            button
                .padding(.top, 8)
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 20)
        .padding(.bottom, 6)
        .background(.white)
        .presentationDetents([.height(height)])
        .presentationBackground(Color.white)
        .presentationCornerRadius(40)
    }

    /// As tall as what it holds: a short event is a short sheet, a long email
    /// a tall one. Past most of the screen, the prepared thing scrolls.
    private var height: CGFloat {
        guard paperHeight > 0, headHeight > 0 else {
            // Before it is measured: about right for each kind.
            switch ready.kind {
            case .mail: return 600
            case .assign: return 500
            case .event: return 450
            case .note: return 520
            }
        }
        // Top inset, the close row, the gaps, the button and the home bar.
        let around: CGFloat = 20 + 36 + 18 + 18 + 12 + 8 + 56 + 6 + 34
        return min((around + headHeight + paperHeight).rounded(.up), 760)
    }

    // MARK: What is ready

    @ViewBuilder private var paper: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch ready.kind {
            case .mail:
                field("To") { names(ready.people) }
                rule
                field("Subject") { strong(ready.headline) }
                rule
                words(ready.body).padding(.vertical, 14)
            case .event:
                HStack(spacing: 12) {
                    GoogleCalendarMark(size: 26)
                    VStack(alignment: .leading, spacing: 2) {
                        strong(ready.headline)
                        Text(ready.when)
                            .font(.lm(.footnote))
                            .foregroundStyle(LM.ink2)
                    }
                }
                .padding(.vertical, 14)
                if !ready.people.isEmpty {
                    rule
                    field("Guests") { names(ready.people) }
                }
                if !ready.body.isEmpty {
                    rule
                    words(ready.body).padding(.vertical, 14)
                }
            case .assign:
                if let person = ready.people.first {
                    HStack(spacing: 12) {
                        Avatar(person: person, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            strong(person.name)
                            Text("Due \(ready.when)")
                                .font(.lm(.footnote))
                                .foregroundStyle(LM.ink2)
                        }
                    }
                    .padding(.vertical, 14)
                    rule
                }
                field("Task") { strong(ready.headline) }
                rule
                words(ready.body).padding(.vertical, 14)
            case .note:
                strong(ready.headline).padding(.vertical, 14)
                rule
                words(ready.body).padding(.vertical, 14)
            }
            if let attach = ready.attach {
                rule
                HStack(spacing: 8) {
                    Image(systemName: "paperclip")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(LM.ink2)
                    Text(attach)
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink)
                        .lineLimit(1)
                }
                .padding(.vertical, 13)
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
    }

    private var rule: some View {
        Rectangle().fill(LM.hairline).frame(height: 0.5)
    }

    private func field(_ label: String, @ViewBuilder _ value: () -> some View) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Text(label)
                .font(.lm(.footnote))
                .foregroundStyle(LM.ink2)
                .frame(width: 54, alignment: .leading)
            value()
            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
    }

    private func strong(_ text: String) -> some View {
        Text(text)
            .font(.lm(.subheadline, .medium))
            .foregroundStyle(LM.ink)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func words(_ text: String) -> some View {
        Text(text)
            .font(.lm(.subheadline))
            .foregroundStyle(LM.ink)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Faces, then first names: "Daniel, Anmol and Kunal".
    private func names(_ people: [Person]) -> some View {
        HStack(spacing: 8) {
            AvatarStack(people: people, size: 22)
            Text(ListFormatter.localizedString(byJoining: people.map(\.first)))
                .font(.lm(.subheadline, .medium))
                .foregroundStyle(LM.ink)
                .lineLimit(1)
        }
    }

    // MARK: The one button

    private var button: some View {
        Button {
            guard phase == .ready, !done else { return }
            Haptics.medium()
            withAnimation(.snappy) { phase = .doing }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(900))
                Haptics.success()
                withAnimation(.snappy) { phase = .did }
                onDone()
                try? await Task.sleep(for: .milliseconds(650))
                dismiss()
            }
        } label: {
            HStack(spacing: 10) {
                if phase == .doing {
                    ProgressView().tint(.white)
                } else if finished {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .semibold))
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                }
                Text(finished ? ready.did : phase == .doing ? ready.doing : ready.action)
                    .contentTransition(.opacity)
            }
            .font(.lm(.headline))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .lit(.ink, lift: 0.6)
            .opacity(done ? 0.45 : 1)
        }
        .buttonStyle(DetailPressStyle())
        .disabled(done || phase != .ready)
    }
}
