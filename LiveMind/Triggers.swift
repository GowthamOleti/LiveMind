import SwiftUI

/// Trigger words: a word, a name or a phrase you set, each with an action. Say
/// one in a capture and its action is at the top of the screen, ready to run.
/// Opened from Settings.
///
/// The page is built like Home: the black capture band on top, where a word is
/// heard and its action lands, and the page hanging below it with your words.
struct TriggersSheet: View {
    @Bindable var log: LiveLog
    @Environment(\.dismiss) private var dismiss

    /// The one being edited, or a new one being made.
    @State private var editing: Trigger?

    /// Words LiveMind hears often, offered as a start. Word, what it does, where.
    private static let ideas: [(String, String, String)] = [
        ("Zomato", "Order my usual dinner", "An agent"),
        ("Invoice", "Add it to this week's to-dos", "Reminders"),
        ("Next week", "Hold a slot on my calendar", "Calendar")
    ]

    private var ideas: [(String, String, String)] {
        Self.ideas.filter { idea in !log.triggers.contains { $0.phrase.lowercased() == idea.0.lowercased() } }
    }

    var body: some View {
        VStack(spacing: 0) {
            TriggerBand(triggers: log.triggers.filter(\.on)) { dismiss() }
            page
        }
        .background(Color.black.ignoresSafeArea())
        .presentationDragIndicator(.hidden)
        .sheet(item: $editing) { t in
            let known = log.triggers.contains { $0.id == t.id }
            TriggerEditor(trigger: t, isNew: !known,
                          onSave: { saved in
                              withAnimation(.snappy) {
                                  if let i = log.triggers.firstIndex(where: { $0.id == saved.id }) {
                                      log.triggers[i] = saved
                                  } else {
                                      log.triggers.append(saved)
                                  }
                              }
                          },
                          onDelete: known ? { withAnimation(.snappy) { log.triggers.removeAll { $0.id == t.id } } } : nil)
        }
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("Your words")
                        .font(.lm(.title3, .semibold))
                        .foregroundStyle(LM.ink)
                    Rolling("\(log.triggers.count)", size: 20)
                        .font(.lm(.title3, .semibold))
                        .foregroundStyle(LM.ink3)
                    Spacer()
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Your words, \(log.triggers.count)")
                .accessibilityAddTraits(.isHeader)

                if !log.triggers.isEmpty {
                    VStack(spacing: 0) {
                        ForEach($log.triggers) { $trigger in row($trigger) }
                    }
                    .padding(6)
                    .softCard(radius: 30)
                    .padding(.top, 16)
                }

                Button {
                    Haptics.light()
                    editing = Trigger(phrase: "", action: "")
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus")
                            .font(.system(size: 13, weight: .semibold))
                        Text("New word")
                    }
                }
                .buttonStyle(SoftPillStyle(height: 44, padding: 18))
                .padding(.top, 18)

                if !ideas.isEmpty {
                    Text("You say these a lot")
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink2)
                        .padding(.top, 34)
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(ideas, id: \.0) { idea in
                                Button {
                                    Haptics.light()
                                    editing = Trigger(phrase: idea.0, action: idea.1, with: idea.2)
                                } label: {
                                    HStack(spacing: 7) {
                                        Image(systemName: Trigger.symbol(for: idea.2))
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(LM.ink2)
                                        Text(idea.0)
                                    }
                                }
                                .buttonStyle(SoftPillStyle(height: 40, padding: 14))
                                .accessibilityHint("Starts a trigger word: \(idea.1)")
                            }
                        }
                        // Room for the pills' shadows inside the clip.
                        .padding(.horizontal, LM.page)
                        .padding(.top, 12)
                        .padding(.bottom, 24)
                    }
                    .scrollIndicators(.hidden)
                    .padding(.horizontal, -LM.page)
                }
            }
            .padding(.horizontal, LM.page)
            .padding(.top, 26)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .background(LM.paper)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: CaptureDock.cardRadius,
                                          topTrailingRadius: CaptureDock.cardRadius, style: .continuous))
        .ignoresSafeArea(edges: .bottom)
    }

    /// The word and what it does. The row opens it to edit; the switch turns it off.
    private func row(_ trigger: Binding<Trigger>) -> some View {
        let t = trigger.wrappedValue
        return HStack(spacing: 0) {
            Button {
                Haptics.light()
                editing = t
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: t.symbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 40, height: 40)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(LM.surface))
                        .opacity(t.on ? 1 : 0.45)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(t.phrase)
                            .font(.lm(.headline, .medium))
                            .foregroundStyle(t.on ? LM.ink : LM.ink3)
                            .lineLimit(1)
                        Text(t.action)
                            .font(.lm(.footnote, .medium))
                            .foregroundStyle(LM.ink3)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                }
                .padding(10)
                .contentShape(.rect)
            }
            .buttonStyle(MFRowHighlight(t: .liveMind, fill: LM.surface))
            .accessibilityLabel("\(t.phrase). \(t.action)")
            .accessibilityHint("Edits this trigger word")

            Toggle(t.phrase, isOn: trigger.on)
                .labelsHidden()
                .tint(LM.ink)
                .padding(.trailing, 10)
                .sensoryFeedback(.selection, trigger: t.on)
        }
    }
}

// MARK: - The band

/// The capture band, hearing your words. A line is heard word by word; when the
/// trigger word lands it lights up and its quick action springs in under it, as
/// it does on Home. It goes round the words that are on.
private struct TriggerBand: View {
    let triggers: [Trigger]
    var onDone: () -> Void

    @State private var index = 0
    /// How many words of the line have been heard.
    @State private var heard = 0
    @State private var card = false
    @State private var leaving = false

    private var trigger: Trigger? { triggers.isEmpty ? nil : triggers[index % triggers.count] }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                LevelBars(active: !triggers.isEmpty)
                    .foregroundStyle(.white)
                    .frame(width: 18, height: 16)
                Text("Trigger words")
                    .font(.lm(.headline, .medium))
                    .foregroundStyle(.white)
                Spacer()
                Button(action: onDone) {
                    Text("Done")
                        .font(.lm(.subheadline, .semibold))
                        .foregroundStyle(LM.ink)
                        .padding(.horizontal, 16)
                        .frame(height: 36)
                        .lit(lift: 0.6)
                }
                .buttonStyle(BrinkPressStyle())
            }
            .padding(.horizontal, 20)

            Text(line)
                .font(.display(22))
                .tracking(-0.5)
                .lineSpacing(2)
                .frame(maxWidth: .infinity, minHeight: 60, alignment: .topLeading)
                .opacity(leaving ? 0 : 1)
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .accessibilityLabel(trigger.map { "When you say \($0.phrase), a quick action appears: \($0.action)" }
                    ?? "No trigger word is on")

            ZStack {
                if card, let trigger {
                    TriggerCard(action: trigger.action)
                        .transition(.scale(scale: 0.9, anchor: .top).combined(with: .opacity))
                }
            }
            .frame(height: 70)
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .accessibilityHidden(true)
        }
        .padding(.top, 18)
        .padding(.bottom, 14)
        .task(id: triggers.map(\.id)) { await play() }
    }

    /// The line as heard so far: quiet words, with the trigger word in full white.
    private var line: AttributedString {
        guard let trigger else {
            var none = AttributedString("Nothing is listening for a word.")
            none.foregroundColor = .white.opacity(0.5)
            return none
        }
        let words = trigger.heardWords
        var out = AttributedString()
        for (i, word) in words.enumerated() {
            var part = AttributedString(word.text + (i < words.count - 1 ? " " : ""))
            // Unheard words keep their place, so the line never reflows.
            part.foregroundColor = i < heard ? (word.hit ? .white : .white.opacity(0.5)) : .clear
            out += part
        }
        return out
    }

    private func play() async {
        index = 0
        heard = 0
        card = false
        leaving = false
        while !Task.isCancelled {
            guard let trigger else { return }
            let words = trigger.heardWords
            try? await Task.sleep(for: .milliseconds(500))
            var fired = false
            for i in words.indices {
                if Task.isCancelled { return }
                heard = i + 1
                // The moment the last word of the phrase lands, its action is up.
                if !fired, words[i].hit, i == words.count - 1 || !words[i + 1].hit {
                    fired = true
                    try? await Task.sleep(for: .milliseconds(200))
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) { card = true }
                }
                try? await Task.sleep(for: .milliseconds(150))
            }
            if !fired { withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) { card = true } }
            try? await Task.sleep(for: .seconds(2.8))
            if Task.isCancelled { return }
            withAnimation(.easeOut(duration: 0.28)) {
                card = false
                leaving = true
            }
            try? await Task.sleep(for: .milliseconds(380))
            if Task.isCancelled { return }
            heard = 0
            index += 1
            leaving = false
        }
    }
}

/// The quick action a trigger word puts in the band, drawn as the band draws it.
struct TriggerCard: View {
    let action: String

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(LM.ink)
                    .frame(width: 38, height: 38)
                    .background(RoundedRectangle(cornerRadius: 11.4, style: .continuous).fill(LM.surface))
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Circle().fill(.white).frame(width: 6, height: 6)
                        Text("Trigger word")
                            .font(.lm(.caption, .medium))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    Text(action)
                        .font(.lm(.subheadline, .medium))
                        .tracking(-0.2)
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .contentTransition(.opacity)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Text("Do it")
                .font(.lm(.subheadline, .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(height: 38)
                .background(Capsule().fill(Color(white: 0.26)))
        }
        .padding(.horizontal, 11)
        .frame(height: 70)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white.opacity(0.13)))
    }
}

extension Trigger {
    /// Something someone might say with the word in it.
    var heardLine: String {
        switch phrase.lowercased() {
        case "remind me": "Remind me to book the room for Monday's review."
        case "block time": "Block time for the PRD on Sunday evening."
        case "book a cab": "Can you book a cab to the airport for eleven?"
        case "zomato": "I'll get dinner on Zomato tonight."
        case "invoice": "Did the invoice go out to them yet?"
        case "next week": "Let's pick this up next week."
        default: "And then someone says \(phrase)."
        }
    }

    /// That line word by word, with the words of the phrase marked.
    var heardWords: [(text: String, hit: Bool)] {
        let line = heardLine
        let phraseRange = line.range(of: phrase, options: .caseInsensitive)
        var out: [(text: String, hit: Bool)] = []
        var from = line.startIndex
        for word in line.split(separator: " ") {
            guard let r = line.range(of: word, range: from..<line.endIndex) else { continue }
            out.append((String(word), phraseRange.map { $0.overlaps(r) } ?? false))
            from = r.upperBound
        }
        return out
    }
}

// MARK: - Making or changing one

/// One trigger word. The word is typed in the band, where it will be heard, and
/// its action shows under it as you write it on the page below.
struct TriggerEditor: View {
    let isNew: Bool
    var onSave: (Trigger) -> Void
    var onDelete: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var draft: Trigger
    @FocusState private var focus: Field?

    private enum Field { case phrase, action }

    init(trigger: Trigger, isNew: Bool, onSave: @escaping (Trigger) -> Void, onDelete: (() -> Void)? = nil) {
        self.isNew = isNew
        self.onSave = onSave
        self.onDelete = onDelete
        _draft = State(initialValue: trigger)
    }

    private var ready: Bool {
        !draft.phrase.trimmingCharacters(in: .whitespaces).isEmpty
            && !draft.action.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            band
            page
        }
        .background(Color.black.ignoresSafeArea())
        .presentationDragIndicator(.hidden)
        .onAppear { if draft.phrase.isEmpty { focus = .phrase } }
    }

    private var band: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Text("Cancel")
                        .font(.lm(.subheadline, .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(height: 36)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                Spacer()
                Button(action: save) {
                    Text(isNew ? "Add" : "Save")
                        .font(.lm(.subheadline, .semibold))
                        .foregroundStyle(LM.ink)
                        .padding(.horizontal, 18)
                        .frame(height: 36)
                        .lit(lift: 0.6)
                }
                .buttonStyle(BrinkPressStyle())
                .opacity(ready ? 1 : 0.3)
                .disabled(!ready)
            }
            .padding(.horizontal, 20)

            Text("When you say")
                .font(.lm(.footnote, .medium))
                .foregroundStyle(.white.opacity(0.5))
                .padding(.horizontal, 20)
                .padding(.top, 20)
            TextField("", text: $draft.phrase,
                      prompt: Text("A word or a name").foregroundStyle(.white.opacity(0.3)))
                .font(.display(30))
                .tracking(-0.8)
                .foregroundStyle(.white)
                .tint(.white)
                .focused($focus, equals: .phrase)
                .submitLabel(.next)
                .onSubmit { focus = .action }
                .autocorrectionDisabled()
                .padding(.horizontal, 20)
                .padding(.top, 4)

            TriggerCard(action: draft.action.isEmpty ? "What it does" : draft.action)
                .opacity(draft.action.isEmpty ? 0.5 : 1)
                .padding(.horizontal, 12)
                .padding(.top, 16)
                .accessibilityHidden(true)
        }
        .padding(.top, 18)
        .padding(.bottom, 14)
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                label("Do this")
                TextField("", text: $draft.action,
                          prompt: Text("Add a reminder, hold a slot").foregroundStyle(LM.ink3))
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink)
                    .tint(LM.ink)
                    .focused($focus, equals: .action)
                    .submitLabel(.done)
                    .onSubmit { focus = nil }
                    .padding(.horizontal, 18)
                    .frame(height: 58)
                    .softCard(radius: 22)
                    .padding(.top, 10)

                label("With")
                    .padding(.top, 28)
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(Trigger.ways, id: \.self) { way in
                            let on = draft.with == way
                            Button {
                                Haptics.selection()
                                withAnimation(.snappy(duration: 0.2)) { draft.with = way }
                            } label: {
                                HStack(spacing: 7) {
                                    Image(systemName: Trigger.symbol(for: way))
                                        .font(.system(size: 12, weight: .semibold))
                                    Text(way)
                                        .font(.lm(.subheadline, .medium))
                                }
                                .foregroundStyle(on ? .white : LM.ink)
                                .padding(.horizontal, 14)
                                .frame(height: 40)
                                .background(
                                    PickSurface(on: on)
                                        .shadow(color: .black.opacity(on ? 0 : 0.1), radius: 10, y: 5)
                                )
                            }
                            .buttonStyle(BrinkPressStyle())
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal, LM.page)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
                .padding(.horizontal, -LM.page)

                if let onDelete {
                    Button {
                        Haptics.rigid()
                        onDelete()
                        dismiss()
                    } label: {
                        Text("Delete this word")
                            .font(.lm(.callout, .medium))
                            .foregroundStyle(LM.ink2)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 8)
                }
            }
            .padding(.horizontal, LM.page)
            .padding(.top, 26)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .scrollBounceBehavior(.basedOnSize)
        .background(LM.paper)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: CaptureDock.cardRadius,
                                          topTrailingRadius: CaptureDock.cardRadius, style: .continuous))
        .ignoresSafeArea(.container, edges: .bottom)
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.lm(.title3, .semibold))
            .foregroundStyle(LM.ink)
    }

    private func save() {
        Haptics.success()
        var saved = draft
        saved.phrase = saved.phrase.trimmingCharacters(in: .whitespaces)
        saved.action = saved.action.trimmingCharacters(in: .whitespaces)
        onSave(saved)
        dismiss()
    }
}
