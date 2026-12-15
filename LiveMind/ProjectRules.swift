import SwiftUI

// MARK: - What makes a project

/// What lands in a project: where you were, who was there and the words that
/// mark it. LiveMind starts projects itself from what it keeps hearing. You
/// can change what it guessed, or start a project of your own.
struct ProjectRule: Hashable {
    enum Place: String, CaseIterable, Identifiable {
        case anywhere = "Anywhere", office = "Office", home = "Home"

        var id: String { rawValue }
        var symbol: String {
            switch self {
            case .anywhere: "globe.asia.australia"
            case .office: "building.2"
            case .home: "house"
            }
        }
        /// As the rule says it. Anywhere is not said.
        var phrase: String? {
            switch self {
            case .anywhere: nil
            case .office: "at the office"
            case .home: "at home"
            }
        }
    }

    var place: Place = .anywhere
    var people: [Person] = []
    var words: [String] = []
    /// LiveMind started it, not you.
    var auto = false

    /// The rule as a sentence, with the parts you set in the stronger colour.
    func line(quiet: Color = LM.ink2, strong: Color = LM.ink) -> AttributedString {
        var out = AttributedString()
        func add(_ text: String, _ colour: Color) {
            var piece = AttributedString(text)
            piece.foregroundColor = colour
            out += piece
        }
        let who = people.map { $0.name.components(separatedBy: " ").first ?? $0.name }
        let said = place.phrase != nil || !who.isEmpty
        guard said || !words.isEmpty else {
            add("Nothing lands here on its own yet. Pick a place, a person or a word.", quiet)
            return out
        }
        add("Anything ", quiet)
        if said {
            add("said ", quiet)
            if let phrase = place.phrase {
                add(phrase, strong)
                if !who.isEmpty { add(" ", quiet) }
            }
            if !who.isEmpty {
                add("with ", quiet)
                add(Self.list(who), strong)
            }
            if !words.isEmpty { add(", or ", quiet) }
        }
        if !words.isEmpty {
            add("that mentions ", quiet)
            add(Self.list(words), strong)
            if said { add(",", quiet) }
        }
        add(" lands here.", quiet)
        return out
    }

    /// "A", "A or B", "A, B or C".
    private static func list(_ items: [String]) -> String {
        guard items.count > 1 else { return items.first ?? "" }
        return items.dropLast().joined(separator: ", ") + " or " + items[items.count - 1]
    }
}

extension Project {
    /// What LiveMind worked out for the projects it started.
    var startingRule: ProjectRule {
        switch title {
        case "Home PRD":
            ProjectRule(place: .office, people: people, words: ["one-pager", "pillars", "leadership"], auto: true)
        case "Memory Lane launch":
            ProjectRule(place: .office, people: people, words: ["Memory Lane", "search", "transcript"], auto: true)
        case "Onboarding copy":
            ProjectRule(place: .office, people: people, words: ["onboarding", "headline"], auto: true)
        case "Kochi trip":
            ProjectRule(place: .anywhere, people: people, words: ["Kochi", "flight", "homestay"], auto: true)
        default:
            ProjectRule(people: people)
        }
    }
}

extension LiveLog {
    /// Every project: the ones you made, newest first, then the ones LiveMind started.
    var projects: [Project] { madeProjects + Project.all }

    func rule(for project: Project) -> ProjectRule {
        projectRules[project.id] ?? project.startingRule
    }

    /// Start a project of your own. It is empty until something lands in it.
    func makeProject(named name: String, rule: ProjectRule) {
        let art: Illo = switch rule.place {
        case .office: .meeting
        case .home: .coffee
        case .anywhere: .focus
        }
        let project = Project(title: name, note: "Nothing has landed here yet.", art: art, memories: 0, people: rule.people)
        var mine = rule
        mine.auto = false
        projectRules[project.id] = mine
        madeProjects.insert(project, at: 0)
    }
}

// MARK: - Setting a rule

/// The three things a rule is made of: where, who and which words. People are
/// added and taken off with the pill that opens into a tray, like everywhere else.
struct RuleFields: View {
    @Binding var rule: ProjectRule

    @State private var editPeople = 0
    @State private var addingWord = false
    @State private var word = ""

    private var names: String {
        let first = rule.people.map { $0.name.components(separatedBy: " ").first ?? $0.name }
        return first.count > 3 ? "\(first.prefix(2).joined(separator: ", ")) and \(first.count - 2) more"
            : first.joined(separator: ", ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            field("Where") {
                HStack(spacing: 6) {
                    ForEach(ProjectRule.Place.allCases) { place in
                        let on = rule.place == place
                        Button {
                            Haptics.selection()
                            withAnimation(.snappy(duration: 0.2)) { rule.place = place }
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: place.symbol)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(place.rawValue)
                                    .font(.lm(.subheadline, .medium))
                                    // All three stay on one line, in the card as in the sheet.
                                    .lineLimit(1)
                                    .fixedSize()
                            }
                            .foregroundStyle(on ? .white : LM.ink)
                            .padding(.horizontal, 12)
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
            }

            field("Who") {
                VStack(alignment: .leading, spacing: 0) {
                    if !rule.people.isEmpty {
                        // The faces open the pill on who is here, to take people off.
                        Button {
                            editPeople += 1
                        } label: {
                            HStack(spacing: 10) {
                                HStack(spacing: -26 * 0.22) {
                                    ForEach(rule.people) { p in
                                        Avatar(person: p, size: 26)
                                            .transition(.mfBlur(.liveMind, radius: 6, scale: 0.3))
                                    }
                                }
                                Text(names)
                                    .font(.lm(.subheadline))
                                    .foregroundStyle(LM.ink2)
                                    .lineLimit(1)
                                    .contentTransition(.opacity)
                            }
                            .padding(.vertical, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(BrinkPressStyle())
                        .padding(.vertical, -6)
                        .padding(.bottom, 14)
                        .transition(.mfBlur(.liveMind, radius: 6, scale: 0.9))
                        .accessibilityLabel(names)
                        .accessibilityHint("Edit who is in this project")
                    }
                    AddPeople(choices: People.all.filter { !rule.people.contains($0) }.prefix(4).map { AddPeople.Choice(person: $0) },
                              people: rule.people, editRequests: editPeople,
                              onAdd: { new in
                                  withAnimation(MFTheme.liveMind.spring(.pop)) { rule.people += new }
                              },
                              onRemove: { gone in
                                  withAnimation(MFTheme.liveMind.spring(.snap)) { rule.people.removeAll { gone.contains($0) } }
                              })
                }
            }
            // Above the words, so the open tray and its sparks are not covered.
            .zIndex(2)

            field("Words") {
                ChipFlow(spacing: 8) {
                    ForEach(rule.words, id: \.self) { w in
                        Button {
                            Haptics.light()
                            withAnimation(.snappy(duration: 0.22)) { rule.words.removeAll { $0 == w } }
                        } label: {
                            HStack(spacing: 6) {
                                Text(w)
                                    .font(.lm(.subheadline, .medium))
                                    .foregroundStyle(LM.ink)
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(LM.ink3)
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 38)
                            .background(Capsule().fill(LM.ink.opacity(0.05)))
                        }
                        .buttonStyle(BrinkPressStyle())
                        .accessibilityLabel("\(w). Remove")
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                    }
                    Button {
                        Haptics.light()
                        word = ""
                        addingWord = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus").font(.system(size: 11, weight: .bold))
                            Text("Word")
                        }
                    }
                    .buttonStyle(SoftPillStyle(height: 38, padding: 14))
                }
            }
        }
        .alert("Add a word", isPresented: $addingWord) {
            TextField("A word or a name", text: $word)
                .autocorrectionDisabled()
                // Names keep the capital you give them; nothing is capitalised for you.
                .textInputAutocapitalization(.never)
            Button("Add") { addWord() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Conversations that mention it land in this project.")
        }
    }

    private func addWord() {
        let new = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !new.isEmpty, !rule.words.contains(where: { $0.caseInsensitiveCompare(new) == .orderedSame }) else { return }
        Haptics.success()
        withAnimation(.snappy(duration: 0.22)) { rule.words.append(new) }
    }

    private func field<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.lm(.subheadline, .semibold))
                .foregroundStyle(LM.ink)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// What lands in a project, on its page: the rule as a sentence, and under it
/// the place, the people and the words to change it with.
struct ProjectRuleCard: View {
    let project: Project
    @Environment(LiveLog.self) private var log
    /// At rest the card is only the sentence. The fields open under it.
    @State private var editing = false

    var body: some View {
        let rule = log.rule(for: project)
        VStack(alignment: .leading, spacing: 0) {
            Text(rule.line())
                .font(.lm(.callout, .medium))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
                .animation(.snappy(duration: 0.22), value: rule)

            if editing {
                Rectangle().fill(LM.hairline).frame(height: 0.5)
                    .padding(.top, 16)
                RuleFields(rule: Binding(get: { log.rule(for: project) },
                                         set: { log.projectRules[project.id] = $0 }))
                    .padding(.top, 20)
                    .transition(.opacity)
            }

            HStack(spacing: 6) {
                Image(systemName: rule.auto ? "sparkles" : "hand.draw")
                    .font(.system(size: 11, weight: .semibold))
                Text(rule.auto ? "Started from what LiveMind heard" : "You made this project")
                    .font(.lm(.footnote))
                    .lineLimit(1)
                Spacer(minLength: 8)
                Button {
                    Haptics.light()
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) { editing.toggle() }
                } label: {
                    HStack(spacing: 5) {
                        Text(editing ? "Done" : "Edit")
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .bold))
                            .rotationEffect(.degrees(editing ? 180 : 0))
                    }
                    .font(.lm(.footnote, .semibold))
                    .foregroundStyle(LM.ink)
                    .frame(height: 32)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(editing ? "Done editing what lands here" : "Edit what lands here")
            }
            .foregroundStyle(LM.ink3)
            .padding(.top, editing ? 16 : 8)
        }
        .padding(.horizontal, LM.page)
        .padding(.top, LM.page)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .softCard(radius: 24)
    }
}

// MARK: - A project of your own

/// Start a project yourself: name it, then say what lands in it. The rule
/// reads back as a sentence while you set it.
struct NewProjectSheet: View {
    var onCreate: (String, ProjectRule) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var rule = ProjectRule()
    @FocusState private var naming: Bool

    private var title: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 0) {
            band
            page
        }
        .background(Color.black.ignoresSafeArea())
        .presentationDragIndicator(.hidden)
        .onAppear { naming = true }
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
                Button {
                    Haptics.success()
                    onCreate(title, rule)
                    dismiss()
                } label: {
                    Text("Create")
                        .font(.lm(.subheadline, .semibold))
                        .foregroundStyle(LM.ink)
                        .padding(.horizontal, 18)
                        .frame(height: 36)
                        .lit(lift: 0.6)
                }
                .buttonStyle(BrinkPressStyle())
                .opacity(title.isEmpty ? 0.3 : 1)
                .disabled(title.isEmpty)
            }

            Text("New project")
                .font(.lm(.footnote, .medium))
                .foregroundStyle(.white.opacity(0.5))
                .padding(.top, 20)
            TextField("", text: $name, prompt: Text("Name it").foregroundStyle(.white.opacity(0.3)))
                .font(.display(30))
                .tracking(-0.8)
                .foregroundStyle(.white)
                .tint(.white)
                .focused($naming)
                // A project's name is yours: "crit" stays "crit".
                .autocorrectionDisabled()
                .submitLabel(.done)
                .onSubmit { naming = false }
                .padding(.top, 4)

            Text(rule.line(quiet: .white.opacity(0.5), strong: .white))
                .font(.lm(.callout, .medium))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
                .animation(.snappy(duration: 0.22), value: rule)
                .padding(.top, 14)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 20)
    }

    private var page: some View {
        ScrollView {
            RuleFields(rule: $rule)
                .padding(.horizontal, LM.page)
                .padding(.top, 26)
                .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(LM.paper)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: CaptureDock.cardRadius,
                                          topTrailingRadius: CaptureDock.cardRadius, style: .continuous))
        .ignoresSafeArea(edges: .bottom)
    }
}
