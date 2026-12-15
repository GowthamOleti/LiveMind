import SwiftUI

/// Settings: the account and plan, then everything about how LiveMind captures,
/// what it tells you, how "Do it" behaves, what it is connected to, and privacy.
///
/// "Keep audio" and "Direct mode" change the app. The rest are remembered between
/// launches, and stand in for the real thing in this prototype.
struct ProfileSheet: View {
    @Bindable var log: LiveLog
    /// Where Upgrade goes once this page has closed. Without it, the plans come
    /// up over this page.
    var onUpgrade: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var sheet: Sheet?
    @State private var deleting = false
    @State private var leaving = false

    @AppStorage("set.listening") private var listening = true
    @AppStorage("set.speakers") private var speakers = true
    @AppStorage("set.language") private var language = "English"
    @AppStorage("set.notify") private var notify = true
    @AppStorage("set.digest") private var digest = "8:00 AM"
    @AppStorage("set.nudges") private var nudges = true
    @AppStorage("set.handoff") private var handoff = "Claude"
    @AppStorage("set.confirm") private var confirm = true
    @AppStorage("set.keep") private var keep = "Forever"
    @AppStorage("set.lock") private var lock = false
    @AppStorage("set.haptics") private var haptics = true

    /// What Settings can bring up over itself.
    private enum Sheet: Identifiable {
        case plans, routines, connections, gift, triggers
        case more(GetMore)

        var id: String {
            switch self {
            case .triggers: "triggers"
            case .plans: "plans"
            case .routines: "routines"
            case .connections: "connections"
            case .gift: "gift"
            case .more(let m): m.id
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    account

                    SettingsGroup("Capture") {
                        SettingsToggle("waveform", "Always listening", isOn: $listening)
                        SettingsToggle("play.circle", "Keep audio", isOn: $log.keepAudio)
                        SettingsToggle("person.wave.2", "Name who is speaking", isOn: $speakers)
                        SettingsLink("bolt", "Trigger words", value: "\(log.triggers.filter(\.on).count) on") { sheet = .triggers }
                        SettingsChoice("globe", "Language", ["English", "Hindi", "Telugu", "Malayalam"], pick: $language)
                    }

                    SettingsGroup("Important") {
                        SettingsToggle("bell", "Notifications", isOn: $notify)
                        SettingsChoice("newspaper", "Daily digest", ["7:00 AM", "8:00 AM", "9:00 AM", "8:00 PM", "Off"], pick: $digest)
                        SettingsToggle("clock.arrow.circlepath", "Nudge what is waiting", isOn: $nudges)
                    }

                    SettingsGroup("Do it") {
                        SettingsToggle("bolt", "Direct mode",
                                       isOn: Binding(get: { log.mode == .direct },
                                                     set: { log.mode = $0 ? .direct : .deepLink }))
                        SettingsChoice("arrow.up.right", "Hand off to", ["Claude", "ChatGPT", "Gemini"], pick: $handoff)
                        SettingsToggle("checkmark.shield", "Ask before sending", isOn: $confirm)
                    }

                    SettingsGroup("Connected") {
                        SettingsLink("link", "Connections", value: "Mail, Calendar") { sheet = .connections }
                        SettingsLink("repeat", "Routines", value: "3 on") { sheet = .routines }
                        ForEach(GetMore.all.filter { ["desktop", "watch", "whatsapp"].contains($0.id) }) { item in
                            SettingsLink(item.symbol, item.title) { sheet = .more(item) }
                        }
                    }

                    SettingsGroup("Privacy") {
                        SettingsChoice("clock", "Keep memories", ["30 days", "1 year", "Forever"], pick: $keep)
                        SettingsToggle("faceid", "Lock with Face ID", isOn: $lock)
                        SettingsLink("square.and.arrow.up", "Export my data") { Haptics.success() }
                        SettingsLink("trash", "Delete all memories", chevron: false) { deleting = true }
                    }

                    SettingsGroup("App") {
                        SettingsToggle("hand.tap", "Haptics", isOn: $haptics)
                        SettingsLink("gift", "Invite a friend") { sheet = .gift }
                        SettingsLink("graduationcap", "LiveMind 101") {
                            if let tour = GetMore.all.first(where: { $0.id == "101" }) { sheet = .more(tour) }
                        }
                        SettingsLink("questionmark.circle", "Help") {}
                        SettingsLink("hand.raised", "Privacy policy") {}
                    }

                    VStack(spacing: 14) {
                        Button("Sign out") { leaving = true }
                            .font(.lm(.callout, .medium))
                            .foregroundStyle(LM.ink)
                        Text("LiveMind 1.0")
                            .font(.lm(.footnote))
                            .foregroundStyle(LM.ink3)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 2)
                }
                .padding(.horizontal, LM.page)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(.white)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.lm(.subheadline, .semibold))
                }
            }
            .sheet(item: $sheet) { s in
                switch s {
                case .triggers: TriggersSheet(log: log)
                case .plans: PaywallSheet(log: log)
                case .routines: RoutinesSheet()
                case .connections: ConnectionsSheet()
                case .gift: GiftSheet()
                case .more(let m): GetMoreSheet(item: m)
                }
            }
            .confirmationDialog("Delete every memory LiveMind has kept?", isPresented: $deleting, titleVisibility: .visible) {
                Button("Delete all memories", role: .destructive) { Haptics.rigid() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This is a prototype, so nothing is deleted.")
            }
            .confirmationDialog("Sign out of LiveMind?", isPresented: $leaving, titleVisibility: .visible) {
                Button("Sign out", role: .destructive) { Haptics.rigid() }
                Button("Cancel", role: .cancel) {}
            }
        }
        .tint(LM.ink)
    }

    /// Who is signed in, and the plan.
    private var account: some View {
        HStack(spacing: 14) {
            Text("G")
                .font(.lm(.title3, .semibold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .lit(.ink, in: Circle(), lift: 0.6)
            VStack(alignment: .leading, spacing: 2) {
                Text("Gowtham")
                    .font(.lm(.headline, .medium))
                    .foregroundStyle(LM.ink)
                Text(log.plan == .pro ? "LiveMind Pro" : "Free plan · 14 this week")
                    .font(.lm(.subheadline))
                    .foregroundStyle(LM.ink2)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if log.plan == .free {
                Button("Upgrade") {
                    guard let onUpgrade else { sheet = .plans; return }
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: onUpgrade)
                }
                .buttonStyle(InkPillStyle(height: 38, wide: false))
            }
        }
    }
}

// MARK: - Rows

/// A titled card of settings. A hairline goes between its rows.
private struct SettingsGroup<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // The title starts where the rows start, not at the card's edge.
            Text(title)
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)
                .padding(.leading, LM.page)
            VStack(spacing: 0) {
                Group(subviews: content) { rows in
                    ForEach(rows) { row in
                        row
                        if row.id != rows.last?.id {
                            Rectangle()
                                .fill(LM.hairline)
                                .frame(height: 0.5)
                                .padding(.leading, SettingsLabel.lead)
                        }
                    }
                }
            }
            .padding(.horizontal, LM.page)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
        }
    }
}

/// What every row starts with: its symbol and its name, on one line.
private struct SettingsLabel: View {
    let symbol: String
    let title: String

    /// How far in the name starts: the symbol's column and the gap after it.
    /// The symbols stay plain, so a long list of rows reads quietly.
    static let lead: CGFloat = 24 + 14

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(LM.ink)
                .frame(width: 24)
            // Regular weight: a long list of names with nothing under them
            // reads flat and heavy when every one is medium.
            Text(title)
                .font(.lm(.callout))
                .foregroundStyle(LM.ink)
                .lineLimit(1)
        }
    }
}

/// On or off.
private struct SettingsToggle: View {
    let symbol: String
    let title: String
    @Binding var isOn: Bool

    init(_ symbol: String, _ title: String, isOn: Binding<Bool>) {
        self.symbol = symbol
        self.title = title
        _isOn = isOn
    }

    var body: some View {
        Toggle(isOn: $isOn) { SettingsLabel(symbol: symbol, title: title) }
            .tint(LM.ink)
            .frame(height: 56)
            .sensoryFeedback(.selection, trigger: isOn)
    }
}

/// One of a few. The choice shows on the right, and a tap opens the list.
private struct SettingsChoice: View {
    let symbol: String
    let title: String
    let options: [String]
    @Binding var pick: String

    init(_ symbol: String, _ title: String, _ options: [String], pick: Binding<String>) {
        self.symbol = symbol
        self.title = title
        self.options = options
        _pick = pick
    }

    var body: some View {
        HStack(spacing: 8) {
            SettingsLabel(symbol: symbol, title: title)
            Spacer(minLength: 8)
            Menu {
                Picker(title, selection: $pick) {
                    ForEach(options, id: \.self) { Text($0).tag($0) }
                }
            } label: {
                HStack(spacing: 5) {
                    Text(pick)
                        .font(.lm(.callout))
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(LM.ink2)
                .frame(height: 56)
                .contentShape(.rect)
            }
        }
        .frame(height: 56)
        .sensoryFeedback(.selection, trigger: pick)
    }
}

/// Goes somewhere, or does one thing.
private struct SettingsLink: View {
    let symbol: String
    let title: String
    var value: String?
    var chevron = true
    let action: () -> Void

    init(_ symbol: String, _ title: String, value: String? = nil, chevron: Bool = true, action: @escaping () -> Void) {
        self.symbol = symbol
        self.title = title
        self.value = value
        self.chevron = chevron
        self.action = action
    }

    var body: some View {
        Button {
            Haptics.light()
            action()
        } label: {
            HStack(spacing: 8) {
                SettingsLabel(symbol: symbol, title: title)
                Spacer(minLength: 8)
                if let value {
                    Text(value)
                        .font(.lm(.callout))
                        .foregroundStyle(LM.ink2)
                        .lineLimit(1)
                }
                if chevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(LM.ink3)
                }
            }
            .frame(height: 56)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
