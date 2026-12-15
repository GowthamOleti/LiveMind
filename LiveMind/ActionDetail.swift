import SwiftUI

/// Full detail for one inbox item: a full-bleed hero, the key facts (a
/// boarding pass for travel), where LiveMind heard it, the steps, and the
/// people involved. Actions float at the bottom.
struct ActionDetail: View {
    let item: Actionable
    var onComplete: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var steps: [ActionStep]
    @State private var done = false
    /// True once the hero has scrolled away; shows a compact header.
    @State private var collapsed = false
    /// Handed to "Do it": the sheet to pick who does it, then the agent at work.
    @State private var doing: Actionable?
    /// What this page has beyond its card: its own part, and where it came from.
    private let extras: ActionExtras
    /// Who is on it. People can be added and taken off.
    @State private var people: [Person]
    @State private var editPeople = 0
    /// Counts up as the people pill opens, so the page can bring it into view.
    @State private var makeRoom = 0
    @State private var talk: Talk?
    @State private var project: Project?
    /// Ask, about this task alone.
    @State private var asking: AskScope?
    /// The prepared step that is open, ready to be done.
    @State private var opened: ChainStep?
    @Environment(LiveLog.self) private var log: LiveLog?

    private let heroHeight: CGFloat = 400
    private let sheetRadius: CGFloat = 32

    init(item: Actionable, onComplete: @escaping () -> Void) {
        self.item = item
        self.onComplete = onComplete
        let extras = item.extras
        self.extras = extras
        _steps = State(initialValue: item.steps)
        _people = State(initialValue: item.people + extras.contacts.filter { !item.people.contains($0) })
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    hero
                    content
                        .padding(.horizontal, LM.page)
                        .padding(.top, 28)
                        .padding(.bottom, 32)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.white, in: UnevenRoundedRectangle(
                            topLeadingRadius: sheetRadius, topTrailingRadius: sheetRadius, style: .continuous))
                        .padding(.top, -sheetRadius)
                }
            }
            .onChange(of: makeRoom) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) {
                    proxy.scrollTo("people", anchor: UnitPoint(x: 0.5, y: 0.12))
                }
            }
        }
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: Bool.self) { geo in
            geo.contentOffset.y + geo.contentInsets.top > heroHeight - 110
        } action: { _, isCollapsed in
            withAnimation(.snappy(duration: 0.25)) { collapsed = isCollapsed }
        }
        .ignoresSafeArea(edges: .top)
        .background(.white)
        .overlay(alignment: .top) { topBar }
        .safeAreaBar(edge: .bottom) { actionBar }
        .doIt($doing) { _ in complete(quiet: true) }
        .sheet(item: $asking) { scope in
            if let log { AskView(log: log, onBack: { asking = nil }, scope: scope) }
        }
        .sheet(item: $opened) { step in
            ReadySheet(step: step, count: item.chain.count,
                       done: log?.stepsDone[item.title]?.contains(step.id) == true) {
                log?.tick(step, key: item.title, of: item.chain)
            }
        }
        .sheet(item: $talk) { t in RecordingView(memory: t.memory, dayLabel: t.day.date) }
        .sheet(item: $project) { p in
            NavigationStack {
                ProjectPage(project: p)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") { project = nil }
                                .font(.lm(.subheadline, .semibold))
                        }
                    }
            }
            .tint(LM.ink)
        }
    }

    // MARK: Hero

    private var hero: some View {
        GeometryReader { g in
            let pull = max(0, g.frame(in: .scrollView).minY)
            SceneImage(illo: item.art, set: "card", anchor: .top)
                .frame(width: g.size.width, height: heroHeight + pull)
                .offset(y: -pull)
                .overlay(alignment: .bottomLeading) {
                    whenChip
                        .padding(.leading, LM.page)
                        .padding(.bottom, sheetRadius + 14)
                }
        }
        .frame(height: heroHeight)
    }

    private var whenChip: some View {
        HStack(spacing: 6) {
            Image(systemName: item.source.symbol)
                .font(.lm(.caption, .semibold))
            Text(item.when)
                .font(.lm(.footnote, .semibold))
        }
        .foregroundStyle(LM.ink)
        .padding(.horizontal, 12)
        .frame(height: 32)
        .glassEffect(.regular.tint(.white.opacity(0.7)), in: .capsule)
    }

    private var topBar: some View {
        ZStack(alignment: .top) {
            if collapsed {
                VStack(spacing: 0) {
                    Color.white
                    Rectangle().fill(LM.hairline).frame(height: 0.5)
                }
                .frame(height: 76)
                .overlay(alignment: .leading) {
                    Text(item.title)
                        .font(.lm(.headline))
                        .foregroundStyle(LM.ink)
                        .lineLimit(1)
                        .padding(.leading, LM.page)
                        .padding(.trailing, 130)
                        .padding(.top, 2)
                }
                .transition(.opacity)
            }
            buttons
        }
    }

    private var buttons: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                Spacer()
                Menu {
                    Button("Remind me tonight", systemImage: "moon") { Haptics.light() }
                    Button("Share", systemImage: "square.and.arrow.up") { Haptics.light() }
                    Button("Mark as done", systemImage: "checkmark") { complete() }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 44, height: 44)
                }
                .glassEffect(.regular.tint(.white.opacity(0.6)).interactive(), in: .circle)
                .accessibilityLabel("More")

                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 44, height: 44)
                }
                .glassEffect(.regular.tint(.white.opacity(0.6)).interactive(), in: .circle)
                .accessibilityLabel("Close")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }

    // MARK: Content

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(item.source.rawValue.uppercased())
                .font(.lm(.caption, .semibold))
                .tracking(0.8)
                .foregroundStyle(LM.ink3)

            Text(item.title)
                .font(.display(30))
                .tracking(-0.9)
                .foregroundStyle(LM.ink)
                .padding(.top, 8)

            Text(item.detail)
                .font(.lm(.body))
                .foregroundStyle(LM.ink2)
                .lineSpacing(3)
                .padding(.top, 10)

            own.padding(.top, 24)

            heard.padding(.top, 16)

            Group {
                // Steps that are already prepared are each their own thing to do.
                if item.chain.isEmpty { stepsSection } else { readySection }
            }
            .padding(.top, 32)

            peopleSection
                .padding(.top, 32)
                // Above what follows, so the pill's open tray is not covered.
                .zIndex(2)
                .id("people")

            let talks = Talk.named(extras.talks)
            if !talks.isEmpty {
                section("Conversations") {
                    TalkRows(talks: talks) { talk = $0 }
                }
            }

            if let p = Project.all.first(where: { $0.title == extras.project }) {
                section("Project") {
                    ProjectLink(project: p) { project = p }
                }
            }
        }
    }

    /// The part of the page that is this item's own. A flight gets its boarding
    /// pass, when to leave and the weather where it lands; an evening out gets
    /// the table and what to wear; the rest get their facts and what is theirs.
    @ViewBuilder private var own: some View {
        VStack(spacing: 16) {
            switch extras.module {
            case .trip(let trip):
                if let route = item.route { FlightTicket(route: route, facts: item.facts) }
                LeaveByCard(trip: trip)
                LandingWeather(trip: trip)
            case .evening(let evening):
                TableCard(evening: evening)
                OutfitCard(evening: evening)
            case .stays(let stays):
                StayCompare(stays: stays)
                facts
            case .outline(let title, let rows):
                facts
                OutlineCard(title: title, rows: rows)
            case .none:
                if let route = item.route { FlightTicket(route: route, facts: item.facts) } else { facts }
            }
        }
    }

    @ViewBuilder private var facts: some View {
        if !item.facts.isEmpty {
            FactGrid(facts: item.facts)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.lm(.title3, .semibold))
                .tracking(-0.3)
                .foregroundStyle(LM.ink)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .padding(.top, 32)
    }

    /// Where LiveMind picked this up: the exact words if it was heard, else the source.
    @ViewBuilder private var heard: some View {
        if let quote = item.quote {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    if let p = item.people.first {
                        Avatar(person: p, size: 36)
                    } else {
                        sourceIcon
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.people.first?.name.components(separatedBy: " ").first ?? "You")
                            .font(.lm(.subheadline, .semibold))
                            .foregroundStyle(LM.ink)
                        Text(item.sourceLine)
                            .font(.lm(.footnote))
                            .foregroundStyle(LM.ink2)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                Text("“\(quote)”")
                    .font(.lm(.title3, .medium))
                    .tracking(-0.3)
                    .lineSpacing(3)
                    .foregroundStyle(LM.ink)
            }
            .padding(LM.page)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
        } else {
            HStack(spacing: 12) {
                sourceIcon
                VStack(alignment: .leading, spacing: 1) {
                    Text("Found in your \(item.source == .mail ? "inbox" : "day")")
                        .font(.lm(.subheadline, .semibold))
                        .foregroundStyle(LM.ink)
                    Text(item.sourceLine)
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink2)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(LM.ink3)
            }
            .padding(.horizontal, LM.page)
            .padding(.vertical, 16)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
        }
    }

    private var sourceIcon: some View {
        Image(systemName: item.source.symbol)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(LM.ink)
            .frame(width: 36, height: 36)
            .lit(in: Circle(), lift: 0.6)
    }

    private var stepsSection: some View {
        let completed = steps.filter(\.done).count
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(extras.stepsTitle)
                    .font(.lm(.title3, .semibold))
                    .tracking(-0.3)
                    .foregroundStyle(LM.ink)
                Spacer()
                Text("\(completed) of \(steps.count)")
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink2)
                    .contentTransition(.numericText())
            }

            GeometryReader { g in
                Capsule().fill(LM.fill)
                    .overlay(alignment: .leading) {
                        Capsule().fill(LM.ink)
                            .frame(width: steps.isEmpty ? 0 : g.size.width * CGFloat(completed) / CGFloat(steps.count))
                    }
            }
            .frame(height: 4)
            .padding(.top, 12)
            .padding(.bottom, 16)

            VStack(spacing: 0) {
                ForEach($steps) { $step in
                    Button {
                        Haptics.selection()
                        withAnimation(.snappy) { step.done.toggle() }
                    } label: {
                        HStack(spacing: 14) {
                            CheckDot(on: step.done)
                            Text(step.title)
                                .font(.lm(.body))
                                .foregroundStyle(step.done ? LM.ink3 : LM.ink)
                                .strikethrough(step.done, color: LM.ink3)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, LM.page)
                        .padding(.vertical, 16)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if step.id != steps.last?.id {
                        Rectangle().fill(LM.hairline).frame(height: 0.5)
                            .padding(.leading, LM.page + CheckDot.size + 14)
                            .padding(.trailing, LM.page)
                    }
                }
            }
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
        }
    }

    /// The steps, when each one is already prepared: the email is written, the
    /// task has its owner, the event is filled in. Each row has its own button.
    private var readySection: some View {
        let ticks = log?.stepsDone[item.title] ?? []
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(extras.stepsTitle)
                    .font(.lm(.title3, .semibold))
                    .tracking(-0.3)
                    .foregroundStyle(LM.ink)
                Spacer()
                Text("\(ticks.count) of \(item.chain.count)")
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink2)
                    .contentTransition(.numericText())
            }
            ReadyList(steps: item.chain, done: ticks) { opened = $0 }
                .padding(.vertical, 8)
                .padding(.horizontal, 16)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
                .padding(.top, 16)
        }
    }

    /// Who is on it, and the pill that adds or takes people off.
    private var peopleSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("People")
                .font(.lm(.title3, .semibold))
                .tracking(-0.3)
                .foregroundStyle(LM.ink)
            ForEach(people) { p in
                HStack(spacing: 14) {
                    Avatar(person: p, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.name)
                            .font(.lm(.headline))
                            .foregroundStyle(LM.ink)
                        Text(p.relation)
                            .font(.lm(.footnote))
                            .foregroundStyle(LM.ink2)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "message")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 38, height: 38)
                        .well(in: Circle())
                        .accessibilityLabel("Message \(p.name)")
                }
                .transition(.mfBlur(.liveMind, radius: 6, scale: 0.9))
            }
            AddPeople(choices: People.all.filter { !people.contains($0) }.prefix(4).map { AddPeople.Choice(person: $0) },
                      people: people, editRequests: editPeople,
                      onOpen: { makeRoom += 1 },
                      onAdd: { new in
                          withAnimation(MFTheme.liveMind.spring(.pop)) { people += new }
                      },
                      onRemove: { gone in
                          withAnimation(MFTheme.liveMind.spring(.snap)) { people.removeAll { gone.contains($0) } }
                      })
        }
    }

    // MARK: Actions

    private var actionBar: some View {
        HStack(spacing: 10) {
            Button {
                Haptics.medium()
                doing = item
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: done ? "checkmark" : "sparkle")
                        .font(.system(size: 15, weight: .semibold))
                        .contentTransition(.symbolEffect(.replace))
                    Text(done ? "Done" : "Do it")
                        .contentTransition(.opacity)
                }
                .font(.lm(.headline))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .lit(.ink, lift: 0.6)
            }
            .buttonStyle(DetailPressStyle())

            Button { complete() } label: {
                // Same width and height as "Do it": the two share the row equally.
                Label("Mark done", systemImage: "checkmark")
                    .font(.lm(.headline))
                    .foregroundStyle(LM.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
            }
            .glassEffect(.regular.tint(.white.opacity(0.6)).interactive(), in: .capsule)

            // Ask, about this task: the same height as the two beside it.
            AskRound {
                Haptics.light()
                asking = .task(item, steps: steps, people: people)
            }
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    private func complete(quiet: Bool = false) {
        guard !done else { return }
        if !quiet { Haptics.success() }
        withAnimation(.snappy) { done = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            dismiss()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { onComplete() }
        }
    }
}

// MARK: - Pieces

/// The flight as a ticket: a white ticket with the route set into it on a
/// sky-blue panel, where the plane flies out to the middle as the page opens,
/// and what you need at the airport under the tear.
///
/// Everything keeps the page's 20pt margin. The panel sits 6pt inside the
/// ticket, so the tear and its two notches are on white, clear of the blue.
struct BoardingPass: View {
    let route: Route
    let facts: [Fact]

    /// How far along the route the plane is, 0 to 1. It comes to rest half way.
    @State private var flown: CGFloat = 0
    /// How far down the panel ends, which sets where the ticket tears.
    @State private var panelEnd: CGFloat = 126
    @Environment(\.accessibilityReduceMotion) private var still

    /// The white rim around the panel.
    private static let rim: CGFloat = 6
    /// The air above and below the tear.
    private static let air: CGFloat = 14
    private static let hole: CGFloat = 2.5

    private var shape: TicketShape {
        TicketShape(notchY: panelEnd + Self.air + Self.hole / 2, radius: 28)
    }

    /// What is printed under the tear.
    private var strip: [Fact] { route.stub.isEmpty ? Array(facts.prefix(4)) : route.stub }

    var body: some View {
        VStack(spacing: 0) {
            panel
                .padding([.horizontal, .top], Self.rim)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { panelEnd = $0 }

            // The tear, from margin to margin between the two notches.
            Perforation(dot: Self.hole)
                .fill(LM.ink.opacity(0.2))
                .frame(height: Self.hole)
                .padding(.horizontal, LM.page)
                .padding(.vertical, Self.air)

            HStack(alignment: .top, spacing: 0) {
                ForEach(strip.indices, id: \.self) { i in
                    if i > 0 { Spacer(minLength: 8) }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(strip[i].label)
                            .font(.lm(.footnote, .medium))
                            .foregroundStyle(LM.ink2)
                        Text(strip[i].value)
                            .font(.lm(.headline))
                            .foregroundStyle(LM.ink)
                    }
                    .lineLimit(1)
                    .fixedSize()
                }
            }
            .padding(.horizontal, LM.page)
            .padding(.bottom, 20)
        }
        .background {
            // The same edge and shadow the white cards have, cut as a ticket.
            shape.fill(.white)
                .overlay(shape.stroke(LinearGradient(colors: [.white, .black.opacity(0.055)],
                                                     startPoint: .top, endPoint: .bottom), lineWidth: 2)
                    .clipShape(shape))
                .shadow(color: .black.opacity(0.07), radius: 22, y: 10)
                .shadow(color: .black.opacity(0.045), radius: 1.5, y: 1)
        }
        .onAppear {
            if still {
                flown = 0.5
            } else {
                withAnimation(.easeInOut(duration: 1.5).delay(0.4)) { flown = 0.5 }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The route: who flies it, the two airports and the way between them.
    private var panel: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text([route.airline, route.flight].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.lm(.footnote, .semibold))
                    .foregroundStyle(.white.opacity(0.86))
                    .lineLimit(1)
                Spacer(minLength: 8)
                HStack(spacing: 6) {
                    Circle().fill(Color(tideHex: 0x5BE3A0)).frame(width: 6, height: 6)
                    Text("On time")
                }
                .font(.lm(.footnote, .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(Capsule().fill(.white.opacity(0.16)))
                .overlay(Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 1))
            }

            // The codes at their own width, so the way between them starts and
            // ends the same distance from each. The cities and the flight time
            // hang under them on one line.
            HStack(spacing: 14) {
                code(route.from)
                    .overlay(alignment: .bottomLeading) { under(route.fromCity) }
                way
                    .overlay(alignment: .bottom) { under(route.duration, weight: .semibold) }
                code(route.to)
                    .overlay(alignment: .bottomTrailing) { under(route.toCity) }
            }
            .padding(.top, 10)

            // Room for the line that hangs under the codes.
            small(" ").hidden().padding(.top, 2)
        }
        .padding(.horizontal, LM.page - Self.rim)
        .padding(.top, LM.page - Self.rim)
        // The cities carry less air under them than the top line has above it.
        .padding(.bottom, 18)
        .background { sky }
    }

    /// The way between the airports: a dotted arc from one to the other, which
    /// parts around the plane.
    private var way: some View {
        GeometryReader { g in
            let arc = FlightArc()
            let ends = arc.ends(in: g.size)
            // How much of the arc the plane covers, either side of its middle.
            let gap = min(0.2, 13 / max(g.size.width, 1))
            let dots = StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [0.01, 5])
            ZStack {
                arc.trim(from: 0, to: max(0, flown - gap))
                    .stroke(.white.opacity(0.7), style: dots)
                arc.trim(from: min(1, flown + gap), to: 1)
                    .stroke(.white.opacity(0.7), style: dots)
                Circle().fill(.white).frame(width: 5, height: 5).position(ends.from)
                Circle().fill(.white).frame(width: 5, height: 5).position(ends.to)
                Image(systemName: "airplane")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .modifier(OnFlightArc(t: flown, arc: arc, size: g.size))
            }
        }
        .accessibilityHidden(true)
    }

    /// The sky the route is printed on: the Tide's blues, and light along the top edge.
    private var sky: some View {
        let panel = RoundedRectangle(cornerRadius: 28 - Self.rim, style: .continuous)
        return panel
            .fill(LinearGradient(colors: [Color(tideHex: 0x4046C2), Color(tideHex: 0x3466C8), Color(tideHex: 0x1A8CEB)],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(panel.strokeBorder(LinearGradient(colors: [.white.opacity(0.3), .white.opacity(0)],
                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1))
    }

    private func code(_ text: String) -> some View {
        Text(text)
            .font(.lm(.largeTitle, .semibold))
            .tracking(-1)
            .foregroundStyle(.white)
            .lineLimit(1)
            .fixedSize()
    }

    /// A small line hung 2pt under whatever it is laid over, without changing its width.
    private func under(_ text: String, weight: Font.Weight = .medium) -> some View {
        small(text, weight: weight)
            .fixedSize()
            .alignmentGuide(.bottom) { _ in -2 }
    }

    private func small(_ text: String, weight: Font.Weight = .medium) -> some View {
        Text(text)
            .font(.lm(.footnote, weight))
            .foregroundStyle(.white.opacity(0.86))
            .lineLimit(1)
    }
}

/// A rounded card with a half-round bite out of each side, where a ticket tears.
struct TicketShape: Shape {
    var notchY: CGFloat
    var radius: CGFloat
    var notch: CGFloat = 9

    func path(in rect: CGRect) -> Path {
        var bites = Path()
        bites.addEllipse(in: CGRect(x: rect.minX - notch, y: notchY - notch, width: notch * 2, height: notch * 2))
        bites.addEllipse(in: CGRect(x: rect.maxX - notch, y: notchY - notch, width: notch * 2, height: notch * 2))
        return Path(roundedRect: rect, cornerRadius: radius, style: .continuous).subtracting(bites)
    }
}

/// A row of round holes from one end to the other, spaced so both ends land on a hole.
struct Perforation: Shape {
    var dot: CGFloat = 2.5
    var pitch: CGFloat = 7

    func path(in rect: CGRect) -> Path {
        let run = max(rect.width - dot, 0)
        let gaps = max(1, (run / pitch).rounded())
        let step = run / gaps
        var p = Path()
        for i in 0...Int(gaps) {
            p.addEllipse(in: CGRect(x: rect.minX + CGFloat(i) * step, y: rect.midY - dot / 2, width: dot, height: dot))
        }
        return p
    }
}

/// The way a flight goes: up from one end and down to the other. The ends sit
/// a little under the middle of the box and the top `rise` above them.
struct FlightArc: Shape {
    /// Half an end dot, so the dots stay inside the box.
    var inset: CGFloat = 2.5
    var drop: CGFloat = 5
    var rise: CGFloat = 14

    func ends(in size: CGSize) -> (from: CGPoint, to: CGPoint) {
        let y = size.height / 2 + drop
        return (CGPoint(x: inset, y: y), CGPoint(x: size.width - inset, y: y))
    }

    /// The point that pulls the curve up: twice the rise above the ends.
    func control(in size: CGSize) -> CGPoint {
        CGPoint(x: size.width / 2, y: size.height / 2 + drop - 2 * rise)
    }

    func path(in rect: CGRect) -> Path {
        let e = ends(in: rect.size), c = control(in: rect.size)
        return Path { p in
            p.move(to: CGPoint(x: rect.minX + e.from.x, y: rect.minY + e.from.y))
            p.addQuadCurve(to: CGPoint(x: rect.minX + e.to.x, y: rect.minY + e.to.y),
                           control: CGPoint(x: rect.minX + c.x, y: rect.minY + c.y))
        }
    }
}

/// Puts a view on the flight arc, `t` of the way along and pointing the way it goes.
struct OnFlightArc: ViewModifier, Animatable {
    var t: CGFloat
    var arc: FlightArc
    var size: CGSize

    var animatableData: CGFloat {
        get { t }
        set { t = newValue }
    }

    func body(content: Content) -> some View {
        let e = arc.ends(in: size), control = arc.control(in: size)
        let start = e.from, end = e.to
        let u = 1 - t
        let x = u * u * start.x + 2 * u * t * control.x + t * t * end.x
        let y = u * u * start.y + 2 * u * t * control.y + t * t * end.y
        let dx = 2 * u * (control.x - start.x) + 2 * t * (end.x - control.x)
        let dy = 2 * u * (control.y - start.y) + 2 * t * (end.y - control.y)
        return content
            .rotationEffect(.radians(atan2(dy, dx)))
            .position(x: x, y: y)
    }
}

/// Two columns of label / value pairs. The columns share the card's 20pt
/// margin and a 20pt gutter; one hairline, inset the same, parts the rows.
struct FactGrid: View {
    let facts: [Fact]

    var body: some View {
        let rows = stride(from: 0, to: facts.count, by: 2).map { Array(facts[$0..<min($0 + 2, facts.count)]) }
        VStack(spacing: 0) {
            ForEach(rows.indices, id: \.self) { r in
                HStack(alignment: .top, spacing: LM.page) {
                    ForEach(rows[r], id: \.self) { f in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(f.label)
                                .font(.lm(.footnote, .medium))
                                .foregroundStyle(LM.ink2)
                            Text(f.value)
                                .font(.lm(.headline))
                                .foregroundStyle(LM.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, LM.page)
                .padding(.vertical, 16)
                if r < rows.count - 1 {
                    Rectangle().fill(LM.hairline).frame(height: 0.5).padding(.horizontal, LM.page)
                }
            }
        }
    }
}

struct CheckDot: View {
    var on: Bool
    static let size: CGFloat = 24
    var body: some View {
        ZStack {
            // Empty, it is a socket pressed into the card, waiting for its tick.
            WellSurface(shape: Circle(), tone: LM.surface)
                .overlay(Circle().strokeBorder(LM.ink3.opacity(0.5), lineWidth: 1))
                .opacity(on ? 0 : 1)
            if on {
                LitSurface(kind: .ink, shape: Circle(), lift: 0.4)
                    .overlay(
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    )
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            }
        }
        .frame(width: Self.size, height: Self.size)
    }
}

struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.minX, y: rect.midY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}

struct DetailPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}
