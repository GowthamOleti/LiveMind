import SwiftUI

extension MFTheme {
    /// The kit as a white tray that lifts off the page, for things that open
    /// out of a pill. Fewer sparks than the wide Done bar: a pill is small.
    static let liveMindTray: MFTheme = {
        var t = LiveMindLook().mfTheme
        t.tray = true
        t.shadow = 0.7
        t.fx.doneCount = 26
        return t
    }()
}

extension People {
    /// Who could be added to a memory: anyone it mentions first, then the
    /// others you know.
    static func toAdd(to memory: Memory, with people: [Person], heard: [String]) -> [AddPeople.Choice] {
        let there = Set(people.map(\.name))
        let text = ([memory.summary] + memory.transcript.map(\.text) + heard).joined(separator: " ").lowercased()
        let choices = [aradhana, kunal, daniel, anmol, meera, rahul]
            .filter { !there.contains($0.name) }
            .map { p in
                let first = p.name.components(separatedBy: " ").first ?? p.name
                return AddPeople.Choice(person: p, mentioned: text.contains(first.lowercased()))
            }
        // Someone taken off comes first, so they are easy to put back.
        let was = Set(memory.people.map(\.name))
        let back = choices.filter { was.contains($0.person.name) }
        let rest = choices.filter { !was.contains($0.person.name) }
        return Array((back + rest.filter(\.mentioned) + rest.filter { !$0.mentioned }).prefix(4))
    }
}

/// A pill that opens into people. Opened from the pill it lists who you could
/// add: pick some, and they are added. Opened from the faces it lists who is
/// on it already: untick some, and they are taken off.
///
/// It is the MF kit's flow: one tray that changes size, with what is in it
/// leaving, moving and arriving in turn. The keys, the ticks, the words that
/// change, the rolling count and the sparks are the kit's own, with nothing changed.
struct AddPeople: View {
    struct Choice: Identifiable, Hashable {
        let person: Person
        /// Their name came up in the memory itself.
        var mentioned = false
        var id: Person.ID { person.id }
    }

    /// Who could be added.
    let choices: [Choice]
    /// Who is on it now: what editing lists.
    let people: [Person]
    /// Counts up when something outside asks to edit: the faces being tapped.
    var editRequests = 0
    /// Called as it starts to open, so the page can make room.
    var onOpen: () -> Void = {}
    /// Called once it has closed again, with who was picked.
    var onAdd: ([Person]) -> Void
    /// Called once it has closed again, with who was unticked.
    var onRemove: ([Person]) -> Void
    /// Called as it starts to close, however it was closed.
    var onShut: () -> Void = {}

    private enum Stage { case choosing, working, finished }

    @State private var flow = AddPeople.start
    @State private var open = false
    /// Open to edit who is on it, not to add.
    @State private var editing = false
    /// The ticked rows. Adding: who to add. Editing: who stays.
    @State private var picked: Set<Person.ID> = []
    /// Bumps a row's tick each time it is tapped.
    @State private var ticks: [Person.ID: Int] = [:]
    @State private var stage: Stage = .choosing
    @State private var pressed = false
    @State private var burst = MFBurst()
    /// The width there is to open into.
    @State private var room: CGFloat = 0
    @State private var run: Task<Void, Never>?

    private let t = MFTheme.liveMindTray

    private static let adding = "Add people"
    private static let editingLabel = "Edit people"
    private static let pillHeight: CGFloat = 40
    private static let rowHeight: CGFloat = 56
    private static let keyHeight: CGFloat = 48
    private static let pad: CGFloat = 8

    /// The rows in the tray: who could be added, or who is on it.
    private var rows: [Choice] { editing ? people.map { Choice(person: $0) } : choices }
    /// How many would be added, or taken off.
    private var count: Int { editing ? people.filter { !picked.contains($0.id) }.count : picked.count }
    /// With nobody left to add, the pill is the way in to editing.
    private var editsOnly: Bool { choices.isEmpty }

    // MARK: Where everything sits

    /// Wide enough for either label, so the pill does not change size with its word.
    private static var pillWidth: CGFloat {
        let font = Geist.ui(15, .medium)
        let text = [adding, editingLabel].map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        return 14 + 18 + 7 + ceil(text) + 16
    }

    /// Closed: the pill, and only its label.
    private static var closed: MFTarget {
        MFTarget(W: pillWidth, H: pillHeight, P: 0,
                 nodes: ["head": MFBox(x: 0, y: 0, w: pillWidth, h: pillHeight)])
    }

    private static var start: MFFlowState {
        let c = closed
        return MFFlowState(W: c.W, H: c.H, P: c.P, boxes: c.nodes, shown: Set(c.nodes.keys))
    }

    private static func node(_ c: Choice) -> String { "row-\(c.id)" }

    /// Open: the label becomes the heading, then a row each and the key.
    private func opened(with rows: [Choice]) -> MFTarget {
        let W = min(room > 0 ? room : 340, 390)
        let P = Self.pad
        let inner = W - 2 * P
        var nodes: [String: MFBox] = [
            "head": MFBox(x: P, y: P, w: inner - 44, h: Self.pillHeight),
            "close": MFBox(x: W - P - 36, y: P + 2, w: 36, h: 36, d: 1)
        ]
        var y = P + Self.pillHeight + 4
        for (i, c) in rows.enumerated() {
            nodes[Self.node(c)] = MFBox(x: P, y: y, w: inner, h: Self.rowHeight, d: 20 + Double(i) * 34)
            y += Self.rowHeight
        }
        y += 6
        nodes["add"] = MFBox(x: P, y: y, w: inner, h: Self.keyHeight, d: 40 + Double(rows.count) * 34)
        return MFTarget(W: W, H: y + Self.keyHeight + P, P: P, nodes: nodes)
    }

    // MARK: Body

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // The width there is to open into: the column's, measured where it is laid out.
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: 0)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { room = $0 }

            MFFlowTray(t: t, flow: flow, burst: burst) {
                head.mfNode("head", flow, t)
                closeKey.mfNode("close", flow, t)
                ForEach(rows) { c in
                    row(c).mfNode(Self.node(c), flow, t, rise: 6)
                }
                key.mfNode("add", flow, t, rise: 8)
            }
            // Closed, the whole pill gives under a finger, as the kit's keys do.
            .scaleEffect(t.grow(pressed && !open, width: flow.W))
            .animation(pressed ? t.spring(.press) : t.spring(.pop), value: pressed)
            .mfOutside(open) { close() }
        }
        .onChange(of: editRequests) { expand(toEdit: true) }
        .onDisappear { run?.cancel() }
    }

    /// The pill's label. Open, it is the heading; its word and its sign say
    /// whether this is adding or editing.
    private var head: some View {
        let edits = open ? editing : editsOnly
        return Button {
            if open { close() } else { expand(toEdit: false) }
        } label: {
            HStack(spacing: 7) {
                MFIcon(name: edits ? "pencil" : open ? "group" : "plus", t: t)
                MFMorphText(edits ? Self.editingLabel : Self.adding, t: t, roll: .none, em: 15)
                    .font(.lm(.subheadline, .medium))
                Spacer(minLength: 0)
            }
            .foregroundStyle(LM.ink)
            .padding(.leading, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(MFPressWatch(pressed: $pressed))
        .disabled(stage != .choosing)
        .accessibilityLabel(open ? "Close" : edits ? Self.editingLabel : Self.adding)
    }

    private var closeKey: some View {
        Button { close() } label: {
            MFIconShape(name: "x")
                .stroke(style: StrokeStyle(lineWidth: 1.9, lineCap: .round, lineJoin: .round))
                .foregroundStyle(LM.ink2)
                .frame(width: 15, height: 15)
                .frame(width: 36, height: 36)
                .well(in: Circle(), tone: LM.surface)
                .contentShape(Circle())
        }
        .buttonStyle(MFPress(t: t))
        .disabled(stage != .choosing)
        .accessibilityLabel("Close")
    }

    private func row(_ c: Choice) -> some View {
        let on = picked.contains(c.id)
        return Button { toggle(c) } label: {
            HStack(spacing: 12) {
                Avatar(person: c.person, size: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text(c.person.name)
                        .font(.lm(.callout, .medium))
                        .foregroundStyle(LM.ink)
                        .lineLimit(1)
                    if c.mentioned {
                        Text("Mentioned")
                            .font(.lm(.footnote))
                            .foregroundStyle(LM.ink3)
                    }
                }
                Spacer(minLength: 8)
                MFCheck(on: on, t: t, fill: LM.ink, ink: .white, size: 24, trigger: ticks[c.id, default: 0])
            }
            .padding(.leading, 8)
            .padding(.trailing, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(MFRowHighlight(t: t, fill: LM.surface))
        .disabled(stage != .choosing)
        .accessibilityLabel(c.person.name + (c.mentioned ? ", mentioned" : ""))
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// The key at the bottom: it counts what is picked, then does it.
    private var key: some View {
        // Editing, it is always there to press: with nothing unticked it is Done.
        let live = editing || count > 0
        return Button { commit() } label: {
            HStack(spacing: 8) {
                MFIcon(name: keyIcon, t: t)
                MFMorphText(keyLabel, t: t, em: 16)
                    .font(.lm(.callout, .semibold))
            }
            .foregroundStyle(live ? Color.white : LM.ink3)
            .frame(maxWidth: .infinity)
            .mfPlate(t, fill: live ? LM.ink : LM.surface)
        }
        .buttonStyle(MFPress(t: t, enabled: live && stage == .choosing))
        .disabled(!live || stage != .choosing)
        .accessibilityLabel(keyLabel)
    }

    private var keyLabel: String {
        switch stage {
        case .working: editing ? "Removing" : "Adding"
        case .finished: editing ? "Removed" : "Added"
        case .choosing:
            if editing {
                count == 0 ? "Done" : "Remove \(count)"
            } else {
                count == 0 ? "Choose people" : "Add \(count)"
            }
        }
    }

    private var keyIcon: String {
        switch stage {
        case .working: "spinner"
        case .finished: "check"
        case .choosing: editing ? (count == 0 ? "check" : "minus") : "plus"
        }
    }

    // MARK: What it does

    /// Opens to add, or to edit. With nobody left to add it can only edit.
    private func expand(toEdit: Bool) {
        guard !open, stage == .choosing else { return }
        let edit = toEdit || editsOnly
        let list = edit ? people.map { Choice(person: $0) } : choices
        guard !list.isEmpty else { return }
        Haptics.light()
        editing = edit
        // Editing starts with everyone ticked: untick to take someone off.
        picked = edit ? Set(people.map(\.id)) : []
        open = true
        onOpen()
        let target = opened(with: list)
        run?.cancel()
        run = Task { @MainActor in await MFFlow.go($flow, target, t: t) }
    }

    private func close() {
        guard open, stage == .choosing else { return }
        Haptics.soft()
        open = false
        onShut()
        run?.cancel()
        run = Task { @MainActor in
            await MFFlow.go($flow, Self.closed, t: t)
            guard await t.wait(300) else { return }
            picked = []
        }
    }

    private func toggle(_ c: Choice) {
        Haptics.selection()
        ticks[c.id, default: 0] += 1
        withAnimation(t.spring(.snap)) {
            if picked.contains(c.id) { picked.remove(c.id) } else { picked.insert(c.id) }
        }
    }

    /// Does it: the key works, says so, the tray closes back to the pill, and as
    /// it lands the faces change. Adding throws the pill's sparks; removing is quiet.
    private func commit() {
        guard stage == .choosing else { return }
        if editing, count == 0 { close(); return }
        guard count > 0 else { return }
        Haptics.medium()
        let removing = editing
        let chosen = removing
            ? people.filter { !picked.contains($0.id) }
            : choices.map(\.person).filter { picked.contains($0.id) }
        run?.cancel()
        run = Task { @MainActor in
            withAnimation(t.spring(.snap)) { stage = .working }
            guard await t.wait(removing ? 450 : 700) else { return }
            withAnimation(t.spring(.snap)) { stage = .finished }
            guard await t.wait(520) else { return }
            open = false
            onShut()
            await MFFlow.go($flow, Self.closed, t: t)
            guard await t.wait(260) else { return }
            if removing {
                Haptics.soft()
                onRemove(chosen)
            } else {
                burst.done()
                Haptics.success()
                onAdd(chosen)
            }
            picked = []
            stage = .choosing
        }
    }
}
