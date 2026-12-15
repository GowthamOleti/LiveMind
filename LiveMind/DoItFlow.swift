import SwiftUI

// MARK: - Who does it

/// One agent in the row: its mark over its name, on a soft white tile.
struct AgentTile: View {
    let agent: Agent
    var picked = false
    /// It is being opened: a spinner stands in for its mark.
    var busy = false
    var dim = false

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 28, style: .continuous) }

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                if busy {
                    ProgressView().tint(LM.ink)
                } else if let logo = agent.logo {
                    Image(logo)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(agent.tint)
                        .frame(width: 34, height: 34)
                } else {
                    Image(systemName: "waveform")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(agent.tint)
                }
            }
            .frame(height: 36)
            Text(agent.name)
                .font(.lm(.subheadline, .medium))
                .foregroundStyle(LM.ink)
                .lineLimit(1)
        }
        .frame(width: 104, height: 112)
        .softCard(radius: 28)
        .overlay(shape.strokeBorder(LM.ink, lineWidth: picked ? 2 : 0))
        .opacity(dim ? 0.4 : 1)
    }
}

/// The agents as one row you scroll sideways. It runs edge to edge: the row
/// itself never cuts a tile, only the edge of the sheet does, so a tile that
/// does not fit shows there is more.
struct AgentRow: View {
    let agents: [Agent]
    var picked: Agent.ID? = nil
    var busy: Agent.ID? = nil
    var onTap: (Agent) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(agents) { agent in
                        Button {
                            withAnimation(.snappy) { proxy.scrollTo(agent.id, anchor: .center) }
                            onTap(agent)
                        } label: {
                            AgentTile(agent: agent, picked: agent.id == picked, busy: agent.id == busy,
                                      dim: busy != nil && agent.id != busy)
                        }
                        .buttonStyle(BrinkPressStyle())
                        .id(agent.id)
                        .accessibilityLabel(agent.name)
                        .accessibilityHint(agent.strength)
                        .accessibilityAddTraits(agent.id == picked ? .isSelected : [])
                    }
                }
                // The first tile rests on the sheet's margin, and the last one stops there.
                .padding(.horizontal, LM.page)
            }
            .scrollIndicators(.hidden)
            // The row does not clip: tiles, their rings and their shadows draw past it,
            // whatever margin or inset the sheet puts around its content.
            .scrollClipDisabled()
        }
        // Out to the sheet's edges, so a drag can start anywhere across it.
        .padding(.horizontal, -LM.page)
    }
}

/// Who gets the task: the sheet every "Do it" opens, built like the app's other
/// sheets. The agents are one row; the chosen one is ringed and says what it is
/// good at, and the black key hands the task over.
struct AgentPickSheet: View {
    let task: String
    /// The card the task came from.
    var from: String? = nil
    var onPick: (Agent) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var picked = Agents.all[0]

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
                Text("Do it with")
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink2)
                Spacer()
                Color.clear.frame(width: 36, height: 36)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(task)
                    .font(.display(24))
                    .tracking(-0.6)
                    .foregroundStyle(LM.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let from {
                    Text("From “\(from)”")
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink2)
                        .lineLimit(1)
                }
            }
            .padding(.top, 18)

            AgentRow(agents: Agents.all, picked: picked.id) { agent in
                guard agent.id != picked.id else { return }
                Haptics.selection()
                withAnimation(.snappy) { picked = agent }
            }
            .padding(.top, 20)

            Text(picked.strength)
                .font(.lm(.subheadline))
                .foregroundStyle(LM.ink2)
                .contentTransition(.opacity)
                .padding(.top, 14)

            Spacer(minLength: 16)

            Button {
                Haptics.medium()
                onPick(picked)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Hand off to \(picked.name)")
                        .contentTransition(.opacity)
                }
                .font(.lm(.headline))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .lit(.ink, lift: 0.6)
            }
            .buttonStyle(DetailPressStyle())
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 20)
        .padding(.bottom, 6)
        .background(.white)
        .presentationDetents([.height(416)])
        .presentationBackground(Color.white)
        .presentationCornerRadius(40)
    }
}

/// "Do it" from anywhere: the sheet to pick who does it, and once that has
/// gone, the agent at work on the whole screen.
private struct DoItPresenter<Job: Identifiable>: ViewModifier {
    @Binding var job: Job?
    let item: (Job) -> Actionable
    var onApprove: (Job) -> Void

    private struct Run: Identifiable {
        let id = UUID()
        let job: Job
        let agent: Agent
    }

    /// Picked, and waiting for the sheet to leave.
    @State private var next: Run?
    @State private var run: Run?

    func body(content: Content) -> some View {
        content
            .sheet(item: $job, onDismiss: {
                if let n = next {
                    next = nil
                    run = n
                }
            }) { j in
                let it = item(j)
                AgentPickSheet(task: it.plan?.task ?? it.primary, from: it.title) { agent in
                    next = Run(job: j, agent: agent)
                    job = nil
                }
            }
            .fullScreenCover(item: $run) { r in
                DoItFlow(item: item(r.job), agent: r.agent, onApprove: { onApprove(r.job) })
            }
    }
}

extension View {
    /// Opens "Do it" for the item in `job`: who does it, then the work.
    func doIt(_ job: Binding<Actionable?>, onApprove: @escaping (Actionable) -> Void) -> some View {
        modifier(DoItPresenter(job: job, item: { $0 }, onApprove: onApprove))
    }

    /// The same, for something that carries the item with more of its own.
    func doIt<Job: Identifiable>(_ job: Binding<Job?>, item: @escaping (Job) -> Actionable,
                                 onApprove: @escaping (Job) -> Void) -> some View {
        modifier(DoItPresenter(job: job, item: item, onApprove: onApprove))
    }
}

// MARK: - The agent at work

/// "Do it", once someone has it: the agent an item was handed to.
///
/// 1. Hand off: every action the agent takes lights up as a node in a
///    constellation around it, while a live card types out what it is doing.
/// 2. Review: the result comes back for your OK, with a trail of what it did.
struct DoItFlow: View {
    let item: Actionable
    /// Who was picked on the sheet before this.
    let agent: Agent
    var onApprove: () -> Void
    @Environment(\.dismiss) private var dismiss

    enum Phase { case working, review }

    @State private var phase: Phase = .working
    @State private var handedOff = false
    /// The action the agent is on (-1 before it starts).
    @State private var current = -1
    /// How many characters of the current action's detail are showing.
    @State private var typed = 0
    @State private var finished = false
    @State private var appeared = false
    @State private var approved = false

    private let stage: CGFloat = 340

    private var plan: AgentPlan {
        item.plan ?? AgentPlan(task: item.primary,
                               actions: [AgentAction(.recall, "Reading what you heard", "Going back over today's conversations"),
                                         AgentAction(.draft, "Working on it", "Putting it together for you"),
                                         AgentAction(.check, "Checking the details", "Making sure nothing is missing")],
                               result: "Done. Have a look before it goes out.")
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            title
                .padding(.top, 20)
                .padding(.horizontal, 28)
            Spacer(minLength: 0)
            stageView
            Spacer(minLength: 0)
            footer
                .padding(.horizontal, LM.page)
                .padding(.bottom, 8)
        }
        .background(Color.white.ignoresSafeArea())
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.72).delay(0.15)) { appeared = true }
            start()
        }
    }

    // MARK: Header and title

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(LM.ink)
                    .frame(width: 44, height: 44)
                    // The whole disc takes the tap, not only the glyph.
                    .contentShape(.circle)
            }
            .glassEffect(.regular.interactive(), in: .circle)
            .accessibilityLabel("Close")
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var title: some View {
        VStack(spacing: 8) {
            Text(phase == .working ? "\(agent.name) is on it" : "Ready for your OK")
                .font(.display(24))
                .tracking(-0.6)
                .foregroundStyle(LM.ink)
            Text(plan.task)
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .transition(.opacity)
        .id(phase)
    }

    // MARK: Stage

    private var stageView: some View {
        ZStack {
            switch phase {
            case .working:
                orbit
                Constellation(actions: plan.actions, current: current, finished: finished)
                    .transition(.opacity)
            case .review:
                reviewCard
                    .padding(.horizontal, LM.page)
                    .transition(.asymmetric(insertion: .scale(scale: 0.92).combined(with: .opacity),
                                            removal: .opacity))
            }
        }
        .frame(height: stage)
    }

    /// The agent, in the centre. It keeps still while it works, so the
    /// constellation's threads stay attached.
    private var orbit: some View {
        Orb(agent: agent, size: 104)
            .scaleEffect(appeared ? 1 : 0.6)
            .opacity(appeared ? 1 : 0)
            .overlay {
                ZStack {
                    if finished {
                        Circle().stroke(LM.ink, lineWidth: 2)
                            .transition(.scale(scale: 0.8).combined(with: .opacity))
                    } else {
                        WorkingRing().transition(.opacity)
                    }
                }
                .frame(width: 124, height: 124)
            }
            .frame(width: stage, height: stage)
    }

    // MARK: Footer

    @ViewBuilder private var footer: some View {
        switch phase {
        case .working:
            liveCard
                .padding(.bottom, 12)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
        case .review:
            HStack(spacing: 10) {
                Button(action: approve) {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .bold))
                        Text(approved ? "Approved" : "Approve")
                            .contentTransition(.opacity)
                    }
                    .font(.lm(.headline))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .lit(.ink, lift: 0.6)
                }
                .buttonStyle(DetailPressStyle())

                Button { dismiss() } label: {
                    Text("Not now")
                        .font(.lm(.headline))
                        .foregroundStyle(LM.ink)
                        .padding(.horizontal, 22)
                        .frame(height: 58)
                }
                .glassEffect(.regular.interactive(), in: .capsule)
            }
            .transition(.opacity.combined(with: .move(edge: .bottom)))
        }
    }

    /// What the agent is doing right now, typed out as it happens.
    private var liveCard: some View {
        let actions = plan.actions
        let i = min(max(current, 0), actions.count - 1)
        let action = actions[i]
        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(finished ? "ALL \(actions.count) DONE" : "ACTION \(i + 1) OF \(actions.count)")
                    .font(.lm(.caption, .semibold))
                    .tracking(1.2)
                    .foregroundStyle(LM.ink3)
                    .contentTransition(.numericText())
                Spacer()
                Text(action.kind.label)
                    .font(.lm(.caption, .medium))
                    .foregroundStyle(LM.ink3)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    Image(systemName: action.kind.symbol)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .lit(.ink, in: Circle(), lift: 0.6)
                    Text(action.title)
                        .font(.lm(.headline))
                        .foregroundStyle(LM.ink)
                        .lineLimit(1)
                }
                // The untyped rest is laid out but clear, so lines never reflow.
                Text(typedDetail(action.detail))
                    .font(.lm(.subheadline))
                    .lineLimit(2, reservesSpace: true)
                    .padding(.leading, 42)
            }
            .id(i)
            .transition(.asymmetric(insertion: .offset(y: 14).combined(with: .opacity),
                                    removal: .offset(y: -14).combined(with: .opacity)))

            SegmentedProgress(count: actions.count, current: current, finished: finished)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                // A second card peeks out behind, like a deck being dealt.
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(LM.surface.opacity(0.7))
                    .scaleEffect(x: 0.92, y: 1)
                    .offset(y: -9)
                    .opacity(current > 0 ? 1 : 0)
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(LM.surface)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func typedDetail(_ detail: String) -> AttributedString {
        let cut = detail.index(detail.startIndex, offsetBy: min(typed, detail.count))
        var shown = AttributedString(detail[..<cut])
        shown.foregroundColor = LM.ink2
        var rest = AttributedString(detail[cut...])
        rest.foregroundColor = .clear
        return shown + rest
    }

    // MARK: Review

    private var reviewCard: some View {
        VStack(spacing: 0) {
            Orb(agent: agent, size: 92)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .lit(.ink, in: Circle(), lift: 0.6)
                        .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                        .offset(x: 4, y: 4)
                }
                .padding(.bottom, -30)
                .zIndex(1)

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(agent.name)
                        .font(.lm(.subheadline, .semibold))
                        .foregroundStyle(LM.ink)
                    Spacer()
                    Text("\(plan.actions.count) actions · just now")
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink3)
                }
                Text(plan.result)
                    .font(.lm(.title3, .medium))
                    .tracking(-0.3)
                    .lineSpacing(3)
                    .foregroundStyle(LM.ink)
                    .fixedSize(horizontal: false, vertical: true)

                Rectangle().fill(LM.ink.opacity(0.08)).frame(height: 1)
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 10) {
                    Text("What \(agent.name) did")
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink2)
                    HStack(spacing: 5) {
                        ForEach(plan.actions.indices, id: \.self) { k in
                            Image(systemName: plan.actions[k].kind.symbol)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(LM.ink)
                                .frame(width: 25, height: 25)
                                .lit(in: Circle(), lift: 0.6)
                                .overlay(Circle().strokeBorder(.black.opacity(0.06), lineWidth: 1))
                        }
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(agent.name) did \(plan.actions.count) things: " + plan.actions.map(\.title).joined(separator: ", "))
            }
            .padding(.horizontal, 22)
            .padding(.top, 44)
            .padding(.bottom, 22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(LM.surface))
        }
    }

    // MARK: Flow

    /// The agent starts as the screen arrives: it was handed the task on the sheet.
    private func start() {
        guard !handedOff else { return }
        handedOff = true
        let actions = plan.actions
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(650))
            for (i, action) in actions.enumerated() {
                typed = 0
                withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) { current = i }
                Haptics.soft()
                try? await Task.sleep(for: .milliseconds(260))
                // Type the detail out, a few characters per tick.
                let count = action.detail.count
                while typed < count {
                    try? await Task.sleep(for: .milliseconds(22))
                    typed = min(count, typed + 2)
                }
                try? await Task.sleep(for: .milliseconds(480))
            }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                current = actions.count
                finished = true
            }
            Haptics.success()
            try? await Task.sleep(for: .milliseconds(1100))
            withAnimation(.spring(response: 0.6, dampingFraction: 0.82)) { phase = .review }
        }
    }

    private func approve() {
        guard !approved else { return }
        Haptics.success()
        withAnimation(.snappy) { approved = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            dismiss()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onApprove() }
        }
    }
}

// MARK: - Pieces

/// An agent as a floating white disc carrying its real logo.
struct Orb: View {
    let agent: Agent
    var size: CGFloat

    var body: some View {
        Circle()
            .fill(.white)
            .frame(width: size, height: size)
            .overlay {
                if let logo = agent.logo {
                    Image(logo)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(agent.tint)
                        .frame(width: size * 0.46, height: size * 0.46)
                } else {
                    Image(systemName: "waveform")
                        .font(.system(size: size * 0.4, weight: .semibold))
                        .foregroundStyle(agent.tint)
                }
            }
            .overlay(Circle().strokeBorder(.black.opacity(0.06), lineWidth: 1))
            .shadow(color: .black.opacity(0.10), radius: size * 0.16, y: size * 0.1)
            .accessibilityHidden(true)
    }
}

/// Every action the agent takes, as a node on a ring around it. Nodes light
/// up one by one and stay, joined to the agent by fine threads; the active
/// one pulses while little sparks carry what it found back to the centre.
struct Constellation: View {
    let actions: [AgentAction]
    let current: Int
    let finished: Bool

    private let size: CGFloat = 340
    private let radius: CGFloat = 138
    private let inner: CGFloat = 64
    private let node: CGFloat = 40

    private func angle(_ i: Int) -> Double {
        (-90 + Double(i) * 360 / Double(actions.count)) * .pi / 180
    }
    private func point(_ i: Int, _ r: CGFloat) -> CGPoint {
        CGPoint(x: size / 2 + CGFloat(cos(angle(i))) * r, y: size / 2 + CGFloat(sin(angle(i))) * r)
    }

    var body: some View {
        ZStack {
            // A faint track the nodes sit on, turning slowly.
            TimelineView(.animation) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                Circle()
                    .stroke(LM.ink.opacity(0.10), style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [1, 6]))
                    .frame(width: radius * 2, height: radius * 2)
                    .rotationEffect(.degrees((t * 4).truncatingRemainder(dividingBy: 360)))
            }

            // Threads from the agent to every action it has started.
            ForEach(actions.indices, id: \.self) { i in
                if i <= current {
                    Thread(from: point(i, inner), to: point(i, radius - node / 2 - 4),
                           active: i == current && !finished)
                }
            }

            if current >= 0 && current < actions.count && !finished {
                Sparks(from: point(current, radius - node / 2 - 4), to: point(current, inner))
            }

            // The nodes themselves.
            ForEach(actions.indices, id: \.self) { i in
                let p = point(i, radius)
                ZStack {
                    if i <= current {
                        ActionNode(kind: actions[i].kind, active: i == current && !finished, size: node)
                            .transition(.scale(scale: 0.3).combined(with: .opacity))
                    } else {
                        // Still to come: a quiet seed where the node will grow.
                        Circle().fill(LM.ink.opacity(0.14)).frame(width: 5, height: 5)
                            .transition(.opacity)
                    }
                }
                .position(p)
            }
        }
        .frame(width: size, height: size)
        .scaleEffect(finished ? 1.03 : 1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// One action, as a small disc carrying its icon.
private struct ActionNode: View {
    let kind: AgentAction.Kind
    let active: Bool
    let size: CGFloat

    var body: some View {
        ZStack {
            if active {
                TimelineView(.animation) { tl in
                    let p = (tl.date.timeIntervalSinceReferenceDate / 1.4).truncatingRemainder(dividingBy: 1)
                    Circle()
                        .stroke(LM.ink.opacity(0.35 * (1 - p)), lineWidth: 1)
                        .frame(width: size + p * 30, height: size + p * 30)
                }
            }
            Circle()
                .fill(active ? LM.ink : .white)
                .frame(width: size, height: size)
                .overlay(Circle().strokeBorder(.black.opacity(active ? 0 : 0.07), lineWidth: 1))
                .shadow(color: .black.opacity(active ? 0.22 : 0.07), radius: active ? 10 : 6, y: active ? 5 : 3)
            Image(systemName: kind.symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(active ? .white : LM.ink)
        }
        .scaleEffect(active ? 1.12 : 1)
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: active)
    }
}

/// A fine line that draws itself from the agent out to a node.
private struct Thread: View {
    let from: CGPoint
    let to: CGPoint
    let active: Bool
    @State private var drawn: CGFloat = 0

    var body: some View {
        Line2(from: from, to: to)
            .trim(from: 0, to: drawn)
            .stroke(LM.ink.opacity(active ? 0.32 : 0.14), style: StrokeStyle(lineWidth: active ? 1.5 : 1, lineCap: .round))
            .animation(.easeOut(duration: 0.3), value: active)
            .onAppear { withAnimation(.easeOut(duration: 0.4)) { drawn = 1 } }
    }
}

private struct Line2: Shape {
    let from: CGPoint
    let to: CGPoint
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: from)
        p.addLine(to: to)
        return p
    }
}

/// Small sparks running down the active thread, back to the agent.
private struct Sparks: View {
    let from: CGPoint
    let to: CGPoint

    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, _ in
                for k in 0..<3 {
                    let f = (t / 0.9 + Double(k) / 3).truncatingRemainder(dividingBy: 1)
                    let x = from.x + (to.x - from.x) * f
                    let y = from.y + (to.y - from.y) * f
                    let r = 2.2 * (1 - f * 0.4)
                    let fade = sin(f * .pi)
                    ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                             with: .color(LM.ink.opacity(0.75 * fade)))
                }
            }
        }
    }
}

/// One segment per action: filled as each is done.
private struct SegmentedProgress: View {
    let count: Int
    let current: Int
    let finished: Bool

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i < current || finished ? LM.ink : (i == current ? LM.ink.opacity(0.35) : LM.fill))
                    .frame(height: 4)
            }
        }
        .animation(.snappy, value: current)
    }
}

extension AgentAction.Kind {
    /// Where the action happens, in a word.
    var label: String {
        switch self {
        case .recall: "Memory"
        case .calendar: "Calendar"
        case .search: "Web"
        case .open: "App"
        case .compare: "Compare"
        case .hold: "Booking"
        case .draft: "Writing"
        case .message: "Messages"
        case .map: "Maps"
        case .check: "Check"
        }
    }
}

/// A short arc circling the orb, like a quiet spinner.
struct WorkingRing: View {
    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            Circle()
                .trim(from: 0, to: 0.18)
                .stroke(LM.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .rotationEffect(.degrees((t * 220).truncatingRemainder(dividingBy: 360)))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
