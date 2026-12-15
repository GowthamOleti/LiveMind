import SwiftUI

// MARK: - Model

/// Something in "Get more from LiveMind".
struct GetMore: Identifiable, Hashable {
    let id: String
    let symbol: String
    let title: String
    let blurb: String
    let cta: String
    /// Needs Pro. Shown with a crown on the free plan.
    var pro = false

    static let all = [
        GetMore(id: "desktop", symbol: "laptopcomputer", title: "LiveMind for Desktop",
                blurb: "Capture meetings on your Mac without a bot joining the call. Everything lands in the same Memory Lane.",
                cta: "Send me the link"),
        GetMore(id: "whatsapp", symbol: "message", title: "WhatsApp",
                blurb: "Forward a voice note or message to LiveMind on WhatsApp and it is captured like any other conversation.",
                cta: "Connect WhatsApp"),
        GetMore(id: "upload", symbol: "waveform", title: "Upload audio",
                blurb: "Bring in a recording you already have. LiveMind transcribes it and finds what needs you.",
                cta: "Choose a file", pro: true),
        GetMore(id: "calls", symbol: "phone", title: "Phone calls",
                blurb: "Capture both sides of a phone call through a LiveMind number, with a spoken notice to the other person.",
                cta: "Set up calls", pro: true),
        GetMore(id: "watch", symbol: "applewatch", title: "Apple Watch",
                blurb: "Start and stop a capture from your wrist, and get what LiveMind finds as a tap.",
                cta: "Install on Apple Watch"),
        GetMore(id: "ai", symbol: "link", title: "Connect AI apps",
                blurb: "Let Claude, ChatGPT and others read your memories when you ask them to, so Do it has the full picture.",
                cta: "Connect an app"),
        GetMore(id: "101", symbol: "graduationcap", title: "LiveMind 101",
                blurb: "A five-minute tour: capturing, the live card, Do it, and Memory Lane.",
                cta: "Start the tour")
    ]
}

/// The sheets the side panel and the header can open.
enum PanelSheet: Identifiable {
    case routines, connections, paywall, profile, gift
    case more(GetMore)

    var id: String {
        switch self {
        case .routines: "routines"
        case .connections: "connections"
        case .paywall: "paywall"
        case .profile: "profile"
        case .gift: "gift"
        case .more(let m): m.id
        }
    }
}

// MARK: - Panel

/// The menu: a page of its own that grows out of the menu button in the bar at the bottom.
struct SidePanel: View {
    var log: LiveLog
    var onGo: (AppTab) -> Void
    var onSheet: (PanelSheet) -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("livemind")
                    .font(.display(28, .semibold))
                    .tracking(-1.2)
                    .foregroundStyle(LM.ink)
                Spacer()
                Button { onSheet(.gift) } label: {
                    Image(systemName: "gift")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(LM.ink)
                        .frame(width: 44, height: 44)
                        .lit(in: Circle(), lift: 0.8)
                }
                .buttonStyle(BrinkPressStyle())
                .accessibilityLabel("Invite a friend")
                Button { Haptics.light(); onClose() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 44, height: 44)
                        .lit(in: Circle(), lift: 0.8)
                }
                .buttonStyle(BrinkPressStyle())
                .accessibilityLabel("Close the menu")
            }
            .padding(.bottom, 18)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    row("rectangle.stack", "Memory Lane") { onGo(.memories) }
                    row("person.2", "People") { onGo(.people) }
                    row("folder", "Projects") { onGo(.projects) }
                    row("clock.arrow.circlepath", "Routines") { onSheet(.routines) }
                    row("app.connected.to.app.below.fill", "Connections") { onSheet(.connections) }

                    Text("Get more from LiveMind")
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink2)
                        .padding(.top, 22)
                        .padding(.bottom, 6)

                    ForEach(GetMore.all) { m in
                        row(m.symbol, m.title, crown: m.pro && log.plan == .free) {
                            onSheet(m.pro && log.plan == .free ? .paywall : .more(m))
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)

            Rectangle().fill(LM.hairline).frame(height: 0.5)
            account.padding(.top, 14)
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 22)
        .padding(.bottom, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(LM.paper.ignoresSafeArea())
    }

    private func row(_ symbol: String, _ title: String, crown: Bool = false, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.light()
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(LM.ink)
                    .frame(width: 26)
                Text(title)
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink)
                Spacer(minLength: 0)
                if crown {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 26, height: 26)
                        .well(in: Circle())
                        .accessibilityLabel("Pro")
                }
            }
            .frame(height: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var account: some View {
        HStack(spacing: 12) {
            Text("G")
                .font(.lm(.subheadline, .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .lit(.ink, in: Circle(), lift: 0.6)
            Text("Gowtham")
                .font(.lm(.callout, .medium))
                .foregroundStyle(LM.ink)
            Text(log.plan == .pro ? "Pro" : "Free")
                .font(.lm(.caption, .semibold))
                .foregroundStyle(log.plan == .pro ? .white : LM.ink)
                .padding(.horizontal, 9)
                .frame(height: 22)
                .background(PickSurface(on: log.plan == .pro, off: .well))
            Spacer()
            Button { onSheet(.profile) } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(LM.ink)
                    .frame(width: 44, height: 44)
                    .lit(in: Circle(), lift: 0.8)
            }
            .buttonStyle(BrinkPressStyle())
            .accessibilityLabel("Settings")
        }
    }
}

// MARK: - Sheets

/// Shared chrome for the small sheets: a title, a close button, scrolling content.
private struct SheetFrame<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                content
                    .padding(.horizontal, LM.page)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            .background(.white)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.font(.lm(.subheadline, .semibold))
                }
            }
        }
        .tint(LM.ink)
    }
}

private struct ToggleRow: View {
    let symbol: String
    let title: String
    let note: String
    @State var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(LM.ink)
                    .frame(width: 40, height: 40)
                    .lit(in: Circle(), lift: 0.6)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.lm(.callout, .medium))
                        .foregroundStyle(LM.ink)
                    Text(note)
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink2)
                }
            }
        }
        .tint(LM.ink)
        .padding(.vertical, 12)
        .sensoryFeedback(.selection, trigger: isOn)
    }
}

private func group<V: View>(@ViewBuilder _ content: () -> V) -> some View {
    VStack(spacing: 0) { content() }
        .padding(.horizontal, 14)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(LM.surface))
}

/// Things LiveMind does on a schedule.
struct RoutinesSheet: View {
    var body: some View {
        SheetFrame(title: "Routines") {
            VStack(alignment: .leading, spacing: 16) {
                Text("Things LiveMind does on its own, on a schedule.")
                    .font(.lm(.callout))
                    .foregroundStyle(LM.ink2)
                group {
                    ToggleRow(symbol: "sun.max", title: "Daily digest", note: "Every morning at 8:00", isOn: true)
                    Divider()
                    ToggleRow(symbol: "envelope", title: "Inbox digest", note: "Mail that needs you, at 9:00 and 5:00", isOn: true)
                    Divider()
                    ToggleRow(symbol: "person.2", title: "Meeting prep", note: "10 minutes before each meeting", isOn: true)
                    Divider()
                    ToggleRow(symbol: "calendar", title: "Weekly review", note: "Fridays at 5:00 PM", isOn: false)
                }
            }
        }
    }
}

/// The apps LiveMind reads from and acts in. Direct mode runs through these.
struct ConnectionsSheet: View {
    var body: some View {
        SheetFrame(title: "Connections") {
            VStack(alignment: .leading, spacing: 16) {
                Text("What LiveMind may read, and where Do it can act for you in Direct mode.")
                    .font(.lm(.callout))
                    .foregroundStyle(LM.ink2)
                group {
                    ToggleRow(symbol: "envelope", title: "Mail", note: "Itineraries, bookings, replies", isOn: true)
                    Divider()
                    ToggleRow(symbol: "calendar", title: "Calendar", note: "What's coming up, and who with", isOn: true)
                    Divider()
                    ToggleRow(symbol: "message", title: "Messages", note: "Plans you make in chat", isOn: false)
                    Divider()
                    ToggleRow(symbol: "checklist", title: "Linear", note: "Issues you promise to file", isOn: false)
                    Divider()
                    ToggleRow(symbol: "number", title: "Slack", note: "Follow-ups you say you'll send", isOn: false)
                }
            }
        }
    }
}

/// One "Get more" entry, explained.
struct GetMoreSheet: View {
    let item: GetMore
    @Environment(\.dismiss) private var dismiss
    @State private var done = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(systemName: item.symbol)
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(LM.ink)
                .frame(width: 64, height: 64)
                .well(in: Circle(), tone: LM.surface)
            Text(item.title)
                .font(.display(24))
                .tracking(-0.6)
                .foregroundStyle(LM.ink)
                .padding(.top, 20)
            Text(item.blurb)
                .font(.lm(.callout))
                .foregroundStyle(LM.ink2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            Spacer(minLength: 20)
            Button {
                Haptics.success()
                withAnimation(.snappy) { done = true }
                Task {
                    try? await Task.sleep(for: .seconds(1))
                    dismiss()
                }
            } label: {
                Label(done ? "Done" : item.cta, systemImage: done ? "checkmark" : "arrow.right")
                    .labelStyle(.titleOnly)
                    .contentTransition(.opacity)
            }
            .buttonStyle(InkPillStyle())
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 28)
        .padding(.bottom, 16)
        .background(.white)
        .presentationDetents([.height(380)])
        .presentationBackground(Color.white)
        .presentationCornerRadius(40)
    }
}

/// Invite a friend.
struct GiftSheet: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(systemName: "gift")
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(LM.ink)
                .frame(width: 64, height: 64)
                .well(in: Circle(), tone: LM.surface)
            Text("Give a month of Pro")
                .font(.display(24))
                .tracking(-0.6)
                .foregroundStyle(LM.ink)
                .padding(.top, 20)
            Text("Invite a friend. When they make their first capture, you both get a month of LiveMind Pro.")
                .font(.lm(.callout))
                .foregroundStyle(LM.ink2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            Spacer(minLength: 20)
            ShareLink(item: "Try LiveMind with me. It turns conversations into things that are already handled.") {
                Text("Share your invite")
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .lit(.ink, lift: 0.6)
            }
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 28)
        .padding(.bottom, 16)
        .background(.white)
        .presentationDetents([.height(380)])
        .presentationBackground(Color.white)
        .presentationCornerRadius(40)
    }
}

/// LiveMind Pro. In this prototype the button only switches the plan.
struct PaywallSheet: View {
    var log: LiveLog
    @Environment(\.dismiss) private var dismiss

    private let perks: [(String, String, String)] = [
        ("infinity", "Unlimited capture", "All day, every day, with no monthly cap."),
        ("waveform", "Upload audio", "Bring in recordings you already have."),
        ("phone", "Phone calls", "Capture both sides of a call."),
        ("sparkle", "Direct mode", "Do it runs through your connected apps.")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Label("Pro", systemImage: "crown.fill")
                    .font(.lm(.footnote, .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 28)
                    .lit(.ink, lift: 0.6)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 36, height: 36)
                        .well(in: Circle(), tone: LM.surface)
                }
                .buttonStyle(BrinkPressStyle())
                .accessibilityLabel("Close")
            }

            Text("Never lose\nwhat was said")
                .font(.display(30))
                .tracking(-0.9)
                .foregroundStyle(LM.ink)
                .padding(.top, 22)

            VStack(alignment: .leading, spacing: 18) {
                ForEach(perks, id: \.1) { p in
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: p.0)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(LM.ink)
                            .frame(width: 40, height: 40)
                            .well(in: Circle(), tone: LM.surface)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.1)
                                .font(.lm(.callout, .medium))
                                .foregroundStyle(LM.ink)
                            Text(p.2)
                                .font(.lm(.subheadline))
                                .foregroundStyle(LM.ink2)
                        }
                    }
                }
            }
            .padding(.top, 26)

            Spacer(minLength: 20)

            Button {
                Haptics.success()
                log.plan = .pro
                dismiss()
            } label: {
                HStack(spacing: 8) {
                    Text("Try Pro free")
                    Text("7 days").foregroundStyle(.white.opacity(0.55))
                }
            }
            .buttonStyle(InkPillStyle())
            Text("Then ₹799 a month. Cancel any time.")
                .font(.lm(.footnote))
                .foregroundStyle(LM.ink2)
                .frame(maxWidth: .infinity)
                .padding(.top, 10)
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 20)
        .padding(.bottom, 12)
        .background(.white)
        .presentationDetents([.large])
        .presentationCornerRadius(40)
    }
}

// MARK: - Projects

struct Project: Identifiable {
    let id = UUID()
    let title: String
    let note: String
    let art: Illo
    let memories: Int
    let people: [Person]

    static let all = [
        Project(title: "Home PRD", note: "Leadership review Monday.",
                art: .focus, memories: 5, people: [People.daniel, People.aradhana]),
        Project(title: "Memory Lane launch", note: "Ships in January.",
                art: .meeting, memories: 6, people: [People.anmol, People.daniel]),
        Project(title: "Onboarding copy", note: "Kunal is waiting on your notes.",
                art: .mail, memories: 3, people: [People.kunal]),
        Project(title: "Kochi trip", note: "You fly Sunday at 2:15 PM.",
                art: .kochi, memories: 3, people: [People.rahul, People.meera])
    ]
}

/// Everything LiveMind has heard, gathered by what it was about: a folder for
/// each project (ProjectFolders). Open one and its memories fan out; while it is
/// open, a pill at the bottom opens that project's own page.
struct ProjectsView: View {
    var onBack: () -> Void

    /// Opened over the app from the menu, not as one of its pages: there is no
    /// Ask pill under it then, so nothing to keep clear of.
    @Environment(\.isPresented) private var presented
    /// The project whose page is pushed.
    @State private var open: Project?
    /// The project whose folder is open.
    @State private var folder: Project?
    @State private var link = WebLink()
    /// Starting a project of your own.
    @State private var making = false
    @Environment(LiveLog.self) private var log

    /// How far the pill sits above the bottom safe area.
    private var lift: CGFloat { presented ? 8 : CaptureDock.clearance }

    var body: some View {
        NavigationStack {
            ProjectFolders(projects: log.projects, open: $folder, link: link, clearance: lift + 64)
                // A project you make gets a folder: the desk is laid out again.
                .id(log.projects.map(\.id))
                .ignoresSafeArea(.container, edges: .bottom)
                // Folders dissolve as they scroll up under the title.
                .overlay(alignment: .top) {
                    LinearGradient(colors: [LM.paper, LM.paper.opacity(0)], startPoint: .top, endPoint: .bottom)
                        .frame(height: 12)
                        .allowsHitTesting(false)
                }
                .overlay(alignment: .bottom) {
                    if let project = folder {
                        Button { show(project) } label: {
                            HStack(spacing: 6) {
                                Text("Open \(project.title)")
                                    .font(.lm(.subheadline, .medium))
                                    .lineLimit(1)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(LM.ink3)
                            }
                            .foregroundStyle(LM.ink)
                            .padding(.horizontal, 20)
                            .frame(height: 48)
                            .contentShape(Capsule())
                        }
                        .buttonStyle(BrinkPressStyle())
                        .glassEffect(.regular.tint(.white.opacity(0.7)).interactive(), in: .capsule)
                        .padding(.bottom, lift)
                        .id(project.id)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .background(LM.paper.ignoresSafeArea())
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    BackItem(title: "Projects", action: onBack)
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Haptics.light()
                            making = true
                        } label: {
                            Image(systemName: "plus")
                        }
                        .tint(LM.ink)
                        .accessibilityLabel("New project")
                    }
                }
                .navigationDestination(item: $open) { ProjectPage(project: $0) }
                .sheet(isPresented: $making) {
                    NewProjectSheet { name, rule in
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.9)) { folder = nil }
                        log.makeProject(named: name, rule: rule)
                    }
                }
        }
    }

    /// Pushes the project's page. Its folder shuts behind it, so it is closed
    /// on the way back.
    private func show(_ project: Project) {
        Haptics.light()
        link.run("window.folders && window.folders.close()")
        withAnimation(.spring(response: 0.34, dampingFraction: 0.9)) { folder = nil }
        open = project
    }
}

/// Home owns the scroll view. Only a project detail needs a new destination.
struct ProjectCards: View {
    @Environment(LiveLog.self) private var log
    @State private var making = false

    var body: some View {
        VStack(spacing: LM.gap) {
            ForEach(log.projects) { project in
                NavigationLink {
                    ProjectPage(project: project)
                        .toolbar(.visible, for: .navigationBar)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "folder")
                            .font(.system(size: 20, weight: .medium))
                            .frame(width: 42, height: 42)
                            .background(LM.surface, in: .rect(cornerRadius: 13))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(project.title).font(.lm(.headline, .medium))
                            if !project.note.isEmpty {
                                Text(project.note)
                                    .font(.lm(.subheadline))
                                    .foregroundStyle(LM.ink2)
                                    .lineLimit(2)
                            }
                        }
                        .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(LM.ink3)
                    }
                    .padding(16)
                    .softCard(radius: 24)
                }
                .buttonStyle(BrinkPressStyle())
            }
            Button { making = true } label: {
                Label("New project", systemImage: "plus")
                    .font(.lm(.callout, .medium))
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .softCard(radius: 24)
            }
            .buttonStyle(BrinkPressStyle())
        }
        .foregroundStyle(LM.ink)
        .sheet(isPresented: $making) {
            NewProjectSheet { name, rule in log.makeProject(named: name, rule: rule) }
        }
    }
}

/// The way back to Home from a page opened out of the side panel.
struct BackItem: ToolbarContent {
    var title: String
    var action: () -> Void
    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button(action: action) { Image(systemName: "chevron.left") }
                .tint(LM.ink)
                .accessibilityLabel("Back to Home")
        }
        ToolbarItem(placement: .topBarLeading) {
            Text(title)
                .font(.display(24))
                .tracking(-0.6)
                .foregroundStyle(LM.ink)
                .fixedSize()
                .padding(.leading, 4)
                .accessibilityAddTraits(.isHeader)
        }
        .sharedBackgroundVisibility(.hidden)
    }
}

// MARK: - Search

/// Search across memories, the inbox and people.
struct SearchSheet: View {
    let days: [DayDigest]
    let items: [Actionable]
    @Environment(\.dismiss) private var dismiss
    @Environment(LiveLog.self) private var log
    @State private var query = ""
    @State private var open: Memory?
    @FocusState private var focused: Bool

    private var q: String { query.trimmingCharacters(in: .whitespaces).lowercased() }

    private var memories: [(day: DayDigest, memory: Memory)] {
        days.reversed().flatMap { d in d.memories.map { (d, $0) } }.filter {
            q.isEmpty || $0.memory.title.lowercased().contains(q) || $0.memory.summary.lowercased().contains(q)
                || $0.memory.people.contains { $0.name.lowercased().contains(q) }
        }
    }
    private var inbox: [Actionable] {
        q.isEmpty ? [] : items.filter { $0.title.lowercased().contains(q) || $0.detail.lowercased().contains(q) }
    }
    private var people: [Person] {
        q.isEmpty ? [] : People.all.filter { $0.name.lowercased().contains(q) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if !people.isEmpty {
                        title("People")
                        ForEach(people) { p in
                            Button {
                                dismiss()
                                log.ask = AskRequest(question: "What's the latest with \(p.name.components(separatedBy: " ").first ?? p.name)?",
                                                     qa: AskQA(answer: p.relation + " You have \(p.memories) memories with them this week."))
                            } label: {
                                row(p.name, p.relation) { Avatar(person: p, size: 44) }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if !inbox.isEmpty {
                        title("Important")
                        ForEach(inbox) { a in
                            row(a.title, a.when) { thumb(a.art) }
                        }
                    }
                    title(q.isEmpty ? "Recent memories" : "Memories")
                    if memories.isEmpty {
                        Text("Nothing matches “\(query)”.")
                            .font(.lm(.callout))
                            .foregroundStyle(LM.ink2)
                            .padding(.vertical, 12)
                    }
                    ForEach(memories.prefix(q.isEmpty ? 6 : 30), id: \.memory.id) { day, m in
                        Button { open = m } label: {
                            row(m.title, "\(day.title) · \(m.start)") { thumb(m.art) }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, LM.page)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(.white)
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Memories, people, things to do")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.font(.lm(.subheadline, .semibold))
                }
            }
            .sheet(item: $open) { m in RecordingView(memory: m) }
            .onChange(of: log.handoff?.id) { _, id in if id != nil { dismiss() } }
        }
        .tint(LM.ink)
    }

    private func title(_ s: String) -> some View {
        Text(s)
            .font(.lm(.footnote, .medium))
            .foregroundStyle(LM.ink2)
            .padding(.top, 18)
            .padding(.bottom, 4)
    }

    private func thumb(_ art: Illo) -> some View {
        SceneImage(illo: art)
            .frame(width: 44, height: 44)
            .tile(radius: 12)
    }

    private func row<Lead: View>(_ title: String, _ note: String, @ViewBuilder lead: () -> Lead) -> some View {
        HStack(spacing: 14) {
            lead()
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink)
                    .lineLimit(1)
                Text(note)
                    .font(.lm(.footnote))
                    .foregroundStyle(LM.ink2)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }
}
