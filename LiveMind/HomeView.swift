import SwiftUI

/// The app's shell. Home fills the screen; the capture dock floats at the
/// bottom instead of a tab bar, and the menu lives behind Home in a side panel.
struct RootView: View {
    @State private var tab: AppTab = .today
    @State private var items: [Actionable] = Mock.actionables.sorted { $0.priority > $1.priority }
    @State private var opened: Actionable?
    @State private var moment: Moment = Moments.meeting
    @State private var keyboardUp = false
    /// The capture in progress and what it has found, shared by every screen.
    @State private var log = LiveLog()

    /// The recording being played. It outlives the page it was started from.
    @State private var playback = Playback()
    /// Which of the two the strip shows when a capture and a recording are both going.
    @State private var showing: StripMode = .capture
    /// The lift: pull the strip up and Ask opens.
    @State private var tide = TideEngine()
    @GestureState private var lifting = false

    /// The side panel.
    @State private var panel = false
    /// Ties the bar's buttons to what they open, so each grows out of its button.
    @Namespace private var bar
    @State private var menu = false
    @State private var sheet: PanelSheet?
    @State private var addText = false
    @State private var lock = false
    @State private var search = false
    /// Ask was opened with a tap, so it comes up ready to type.
    @State private var askTyping = false
    /// Ask was tapped and the lift is still playing. The keyboard waits until the
    /// page is back on screen: coming up early would cover the animation, and a
    /// keyboard that lands in the very pass that brings the page back makes UIKit
    /// draw the glass under Ask's field for the first time mid-keyboard, which
    /// it does not survive (CALayer position NaN).
    @State private var askTapped = false
    /// Every tap on Ask sends Brink's ripple through the page, out from the pill.
    @State private var ripple: RippleShot?
    /// Track the Home scroll position for the header fade and day navigation.
    @State private var bandScroll = BandScroll()
    /// The quick action in view, and the one whose page of steps is open.
    @State private var quickAt: LiveItem.ID?
    @State private var chainPage: LiveItem?
    /// Opened from the Home header.
    @State private var notifications = false
    @State private var calendar = false
    /// Hold Ask: what can be done right now.
    @State private var rightNow = false
    /// Ask was held, not tapped. Letting go of that hold is not a tap on Ask.
    @State private var heldAsk = false
    /// The capture strip is on screen, at the bottom.
    private var strip: Bool { tab != .ask && !keyboardUp }
    /// Room pages leave at the bottom for the strip when it is down there.
    private var lowRoom: CGFloat { strip ? CaptureDock.height + quickRoom + (quicks.isEmpty ? Self.lowTop : 12) - Self.lowDrop : 0 }
    /// Room between the page's foot and the strip when it is down there.
    private static let lowTop: CGFloat = 10
    /// How far the strip drops into the bottom safe area when it is down there.
    private static let lowDrop: CGFloat = 12
    /// How far Ask is lifted to sit above the strip when the strip is at the bottom.
    private var askLift: CGFloat { lowRoom > 0 ? lowRoom + 8 : 0 }

    /// Tasks the running capture has found that nobody has dealt with, newest
    /// first. Each gets a small card under the strip.
    private var quicks: [LiveItem] {
        guard strip, log.active, log.capture != .summarizing,
              showing == .capture || playback.memory == nil else { return [] }
        // Highest priority first. Within a priority, work an agent can do for you
        // leads (a message to send, something for the calendar), then a word of
        // yours, then a new voice; and within those, the newest first.
        let open = Array(log.current.filter { $0.kind == .task && !$0.done }.reversed())
        return open.enumerated()
            .sorted { ($0.element.priority.rawValue, $0.element.rank, $0.offset) < ($1.element.priority.rawValue, $1.element.rank, $1.offset) }
            .map(\.element)
    }
    /// Room the band keeps for those cards: as tall as the one in view.
    private var quickRoom: CGFloat { QuickActions.room(quicks, at: quickAt) }


    var body: some View {
        ZStack(alignment: .leading) {
            LM.paper.ignoresSafeArea()

            main
        }
        .tint(LM.ink)
        .sheet(isPresented: $panel) {
            SidePanel(log: log,
                      onGo: { t in closePanel(); go(t) },
                      // One sheet at a time: the menu leaves, then the next one comes up.
                      onSheet: { s in closePanel(); after(0.5) { sheet = s } },
                      onClose: closePanel)
                .navigationTransition(.zoom(sourceID: "menu", in: bar))
        }
        .sheet(isPresented: $calendar) {
            CalendarSheet(moment: moment)
                .navigationTransition(.zoom(sourceID: "calendar", in: bar))
        }
        .sheet(item: $sheet) { s in
            switch s {
            case .routines: RoutinesSheet()
            case .connections: ConnectionsSheet()
            case .paywall: PaywallSheet(log: log)
            case .profile: ProfileSheet(log: log, onUpgrade: { sheet = .paywall })
            case .gift: GiftSheet()
            case .more(let m): GetMoreSheet(item: m)
            }
        }
        .sheet(isPresented: $addText) { AddTextSheet(log: log) }
        .sheet(isPresented: $rightNow) { RightNowSheet(log: log, onPick: pickNow) }
        .sheet(isPresented: $search) { SearchSheet(days: log.days(Mock.days), items: items) }
        .sheet(item: Binding(get: { log.handoff }, set: { log.handoff = $0 })) { item in
            DoItWithSheet(item: item, log: log)
        }
        .sheet(item: $chainPage) { item in ChainPage(item: item, log: log) }
        .fullScreenCover(isPresented: $lock) {
            LockScreenPreview(log: log, date: "\(moment.day), December \(moment.date.split(separator: " ").dropFirst().first ?? "11")",
                              clock: moment.clock,
                              onDoIt: { item in after(0.45) { log.act(on: item) } },
                              onNew: { after(0.45) { addText = true } })
        }
        .environment(log)
        .environment(playback)
        .environment(\.colorScheme, .light)
        .preferredColorScheme(.light)
        .onChange(of: log.ask?.id) { _, id in
            guard id != nil else { return }
            search = false
            closePanel()
            go(.ask)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            withAnimation(.easeOut(duration: 0.2)) { keyboardUp = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(.easeOut(duration: 0.25)) { keyboardUp = false }
        }
    }

    /// What hangs off the strip: the open capture card, or the quick actions.
    @ViewBuilder private var underStrip: some View {
        if menu {
            StripPanel(log: log, playback: playback, showing: $showing,
                       onFile: file,
                       onClose: closeMenu)
                .padding(.horizontal, 12)
                .transition(.opacity.combined(with: .offset(y: 24)))
        } else if !quicks.isEmpty {
            QuickActions(items: quicks, log: log, at: $quickAt,
                         onAct: { log.act(on: $0) },
                         onOpen: { Haptics.light(); openMenu() },
                         onSteps: { chainPage = $0 })
                .transition(.opacity.combined(with: .offset(y: 10)))
        }
    }

    private var main: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                page(.today) {
                    HomeView(items: $items, opened: $opened, moment: $moment, band: bandScroll, log: log,
                             onGo: go,
                             onSheet: { sheet = $0 },
                             onSearch: { search = true },
                             onLockScreen: { lock = true },
                             onCalendar: { closeMenu(); Haptics.light(); calendar = true },
                             bar: bar,
                             notifications: $notifications)
                }
                page(.memories) { MemoriesView(days: log.days(Mock.days), onBack: { go(.today) }) }
                page(.people) { PeopleView(onBack: { go(.today) }) }
                page(.projects) { ProjectsView(onBack: { go(.today) }) }
                page(.ask) { AskView(log: log, typeOnOpen: askTyping, onBack: { askTyping = false; go(.today) }) }
            }
            // With the strip at the bottom, pages end above it.
            .padding(.bottom, lowRoom)
            // While a ripple runs, its picture of the page stands in for the page.
            .opacity(ripple == nil ? 1 : 0)
            .background(LM.paper.ignoresSafeArea())
            // The ripple from a tap on Ask, drawn over the page it is a picture of.
            .overlay {
                if let ripple { RippleLayer(shot: ripple).id(ripple.id) }
            }
            .modifier(TideLean(engine: tide))
            .background { PageBack(engine: tide, action: pageIsBack) }


            // The tide under the Ask pill. On Ask it is only there while it finishes arriving.
            if !keyboardUp, tab != .ask || tide.phase != .idle {
                TideBackdrop(engine: tide, stripCentre: AskPill.centre + askLift)
                    .transition(.opacity)
            }

            // Dims the page while the card is open. Always there, so that the moment
            // the card starts closing the page takes touches again.
            Color.black.opacity(menu ? 0.14 : 0)
                .ignoresSafeArea()
                .onTapGesture { closeMenu() }
                .allowsHitTesting(menu)

            if tab != .ask, !keyboardUp {
                VStack(spacing: 0) {
                    // At the bottom, what hangs off the strip sits on top of it.
                    underStrip
                    CaptureDock(log: log, playback: playback, showing: showing,
                                onPanel: { menu ? closeMenu() : openMenu() })
                }
                .padding(.top, menu || !quicks.isEmpty ? 12 : Self.lowTop)
                // Down there the strip sits a little into the bottom edge, so it
                // is not left high in the band.
                .padding(.bottom, -Self.lowDrop)
                // Down there it is the same strip: a black band across the bottom
                // of the screen, with the page ending in round corners above it.
                .background {
                    CaptureDock.chrome
                        .ignoresSafeArea(edges: .bottom)
                }
                // A voice being heard lights the screen's edge behind the strip.
                .overlay {
                    Color.clear
                        .overlay(alignment: .bottom) {
                            VoiceGlow(on: log.capture == .capturing && !menu, reach: 104, fromTop: false)
                        }
                        .ignoresSafeArea(edges: .bottom)
                        .allowsHitTesting(false)
                        .blendMode(.plusLighter)
                }
                .overlay(alignment: .top) {
                    PageFoot(radius: CaptureDock.cardRadius)
                        .fill(CaptureDock.chrome, style: FillStyle(eoFill: true))
                        .frame(height: CaptureDock.cardRadius)
                        .offset(y: -CaptureDock.cardRadius)
                        .allowsHitTesting(false)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                // The strip steps back while Ask is arriving, so nothing floats over it.
                .opacity(tide.phase == .sending || tide.phase == .success ? 0 : 1)
                .animation(.easeOut(duration: 0.22), value: tide.phase)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if tab != .ask {
                // Ask: tap it, or pull it up.
                // A tap plays the same lift a pull does. Ask opens where it lands.
                AskPill {
                    if heldAsk { heldAsk = false; return }
                    closeMenu()
                    if UIAccessibility.isReduceMotionEnabled {
                        askTyping = true
                        go(.ask)
                    } else if tide.phase != .idle {
                        // Already lifting. If the page is away, the keyboard
                        // waits for it here too.
                        if tide.bandOpacity > 0.5 { askTyping = true } else { askTapped = true }
                        go(.ask)
                    } else {
                        askTapped = true
                        // The lift needs the whole screen: no keyboard under it.
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        sendRipple()
                        tide.send()
                    }
                }
                .simultaneousGesture(LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                    heldAsk = true
                    openRightNow()
                    after(1) { heldAsk = false }
                })
                .highPriorityGesture(liftGesture)
                .modifier(TideLift(engine: tide))
                .accessibilityAction(named: "What can I do right now") { openRightNow() }
                .padding(.bottom, 6 + askLift)
                // The open capture card takes that place while it is up.
                .opacity(keyboardUp || menu ? 0 : 1)
                .allowsHitTesting(!menu)
                .animation(.spring(response: 0.42, dampingFraction: 0.86), value: askLift)
                .offset(y: keyboardUp ? 90 : 0)
                .allowsHitTesting(!keyboardUp)
                .accessibilityHidden(keyboardUp)
                .transition(.move(edge: .bottom).combined(with: .opacity))

                if !keyboardUp { TideFront(engine: tide) }
            }
        }
        .background(Color.white.ignoresSafeArea())
        .animation(.spring(response: 0.45, dampingFraction: 0.86), value: quicks.map(\.id))
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: quickRoom)
        // Where the tide rests follows Ask when the strip under it grows or goes.
        .onChange(of: askLift) { old, new in tide.knobRest += Double(new - old) }
        .onChange(of: quicks.count) { old, new in
            if new > old { Haptics.light() }
        }
        .onChange(of: log.active) { _, active in
            if active { showing = .capture } else if playback.memory == nil { closeMenu() }
        }
        .onChange(of: playback.playing) { _, playing in
            if playing { withAnimation(.snappy) { showing = .player } }
        }
        .onChange(of: playback.memory == nil) { _, gone in
            guard gone else { return }
            showing = .capture
            if !log.active { closeMenu() }
        }
        .onChange(of: lifting) { _, now in
            // A drag the system took away never ends; let the strip fall back.
            if !now { DispatchQueue.main.async { tide.cancelDrag() } }
        }
        .onChange(of: tide.phase) { _, phase in
            // The lift has landed: this is where Ask opens.
            guard phase == .success else { return }
            // The keyboard is not asked for here: see pageIsBack().
            go(.ask)
            after(0.5) { withAnimation(.easeOut(duration: 0.7)) { tide.settle() } }
        }
    }

    /// Pull the Ask pill up to open Ask. It follows the finger; past the mark it is
    /// armed, and letting go sends it.
    private var liftGesture: some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .global)
            .updating($lifting) { _, state, _ in state = true }
            .onChanged { v in
                // Only a pull upward lifts the strip, and it never follows the finger sideways.
                guard tide.phase == .dragging || v.translation.height < -10 else { return }
                closeMenu()
                tide.drag(CGSize(width: 0, height: v.translation.height))
            }
            .onEnded { v in
                guard tide.phase == .dragging else { return }
                tide.release(CGSize(width: 0, height: v.translation.height),
                             velocity: CGSize(width: 0, height: v.velocity.height))
            }
    }

    /// "Add to inbox" on something found live.
    private func file(_ item: LiveItem) {
        guard !items.contains(where: { $0.title == item.title }) else { return }
        Haptics.success()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { items.insert(item.filed, at: 0) }
        if item.id == "aradhana" { log.stage = .filed }
    }

    private func page<V: View>(_ t: AppTab, @ViewBuilder _ content: () -> V) -> some View {
        content()
            .opacity(tab == t ? 1 : 0)
            .allowsHitTesting(tab == t)
            .accessibilityHidden(tab != t)
    }

    /// Photographs the page and sends the ripple through it, from the Ask pill.
    private func sendRipple() {
        guard let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene }).flatMap(\.windows).first(where: \.isKeyWindow) else { return }
        let pill = CGPoint(x: window.bounds.midX,
                           y: window.bounds.height - window.safeAreaInsets.bottom - AskPill.centre - askLift)
        guard let shot = RippleShot.take(from: pill) else { return }
        ripple = shot
        after(shot.duration) { if ripple?.id == shot.id { ripple = nil } }
    }

    /// Hold Ask. Only one sheet is up at a time, and not over the keyboard.
    private func openRightNow() {
        guard !rightNow, !keyboardUp, !panel, !calendar, !notifications, sheet == nil, !addText, !search, !lock,
              log.handoff == nil, tide.phase == .idle else { return }
        closeMenu()
        Haptics.medium()
        rightNow = true
    }

    /// A tile that opens something else. The sheet leaves first.
    private func pickNow(_ kind: NowAction.Kind) {
        after(0.4) {
            switch kind {
            case .catchUp: log.ask = log.catchUp
            case .followUp: log.ask = log.followUp
            case .due: log.ask = AskRequest(question: "What else is due today?")
            case .start: log.start()
            case .search: search = true
            case .ask: askTyping = true; go(.ask)
            case .mark, .pause, .resume: break
            }
        }
    }

    private func go(_ t: AppTab) {
        // Leaving a page takes the keyboard with it. A field left as first
        // responder on a page that is out of sight gets the keyboard back at the
        // next tap, which hides the bar and the lift.
        if t != tab, t != .ask {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) { tab = t }
    }

    /// The page has faded back in after the lift. Only now does Ask's field ask
    /// for the keyboard, so the page is always drawn before the keyboard lands.
    private func pageIsBack() {
        if askTapped, tab == .ask { askTyping = true }
        askTapped = false
    }

    private func openPanel() {
        Haptics.light()
        panel = true
    }

    private func closePanel() {
        panel = false
    }

    private func openMenu() {
        let player = playback.memory != nil && (showing == .player || !log.active)
        guard player || (log.active && log.capture != .summarizing) else { return }
        withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) { menu = true }
    }

    private func closeMenu() {
        guard menu else { return }
        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) { menu = false }
    }

    private func after(_ seconds: Double, _ work: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }
}

// MARK: - Home

struct HomeView: View {
    @Binding var items: [Actionable]
    @Binding var opened: Actionable?
    @Binding var moment: Moment
    /// Tells the band how Home is scrolling.
    var band: BandScroll
    var log: LiveLog
    var onGo: (AppTab) -> Void
    var onSheet: (PanelSheet) -> Void
    var onSearch: () -> Void
    var onLockScreen: () -> Void
    var onCalendar: () -> Void = {}
    var bar: Namespace.ID
    @Binding var notifications: Bool

    @State private var lastTriage: (item: Actionable, kind: Triage, index: Int)?
    @State private var handled = 0
    @State private var doing: Actionable?
    @State private var openMemory: Memory?
    /// The people to get in touch with, and which of them have had a nudge.
    @State private var waiting = Mock.waiting
    @State private var nudged: Set<Waiting.ID> = []
    @State private var openWaiting: Waiting?
    /// A person picked in search.
    @State private var openPerson: Person?
    /// The whole inbox, on its own page.
    @State private var viewAll = false
    @State private var position = ScrollPosition()
    /// Search: pull the page down past its top and it comes in. 0 is away, 1 is open.
    @State private var searchPull: CGFloat = 0
    @State private var searching = false
    /// The day Memory Lane is on, for the week strip and the bar that floats over it.
    @State private var lane = LaneScroll()
    @Namespace private var zoom

    /// The inbox as it stands at the moment being shown.
    private var inbox: [Actionable] {
        log.fresh ? [] : Moments.inbox(items, at: moment)
    }
    private var days: [DayDigest] { log.days(Mock.days) }
    /// Nothing captured yet, nothing running: the invitation.
    private var showsPrompt: Bool {
        log.fresh && !log.active && log.finished.isEmpty && log.ready == nil && log.feed == .loaded
    }

    private var progress: Double {
        guard !log.fresh else { return 0 }
        let done = Double(2 + handled)
        return done / (done + Double(inbox.count))
    }

    private var line: String {
        if showsPrompt { return "Nothing captured yet." }
        if log.fresh { return "What this capture finds lands here." }
        return moment.line
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 0) {
                        MainMenu(log: log)
                        Spacer(minLength: 0)
                        BarButtons(items: [("calendar", "Calendar", onCalendar),
                                           ("bell", "Notifications", { Haptics.light(); notifications = true })])
                            .matchedTransitionSource(id: "calendar", in: bar)
                    }
                    .padding(.top, 8)
                    .modifier(FadesUnderEdge(scroll: band))
                    // Holding the headline brings up the prototype's controls.
                    // The sentence sums up Important, so a tap on it ("3 more
                    // tasks") opens the whole list.
                    MomentMenu(moment: $moment, log: log, onLockScreen: onLockScreen, onTap: {
                        guard log.feed == .loaded, !inbox.isEmpty else { return }
                        Haptics.light()
                        viewAll = true
                    }) {
                        showsPrompt ? HomeHeadline.firstOpen
                            : log.fresh ? HomeHeadline.listening
                            : HomeHeadline(moment: moment, inbox: inbox)
                    }
                        .padding(.top, 14)
                        .padding(.bottom, LM.section)
                        // Fade out before the text slides under the page's edge.
                        .modifier(FadesUnderEdge(scroll: band))

                    if showsPrompt {
                        FirstOpenPrompt(onStart: { log.start() },
                                        onConnect: { Haptics.light(); onSheet(.connections) })
                            .transition(.opacity)
                    } else {
                        feed
                    }
                }
                .padding(.horizontal, LM.page)
                .padding(.bottom, 24)
            }
            // Pulled down past the top, the page gives way to search.
            .pullDownGesture(allowOverScroll: true) { state, translation, velocity in
                if state == .began || state == .changed {
                    searchPull = SearchPull.progress(translation)
                } else {
                    let open = SearchPull.opens(translation, velocity)
                    withAnimation(SearchPull.animation) {
                        searchPull = open ? 1 : 0
                        searching = open
                    }
                }
            }
            .compositingGroup()
            .blur(radius: searchPull * 12)
            .overlay {
                // A tap on the page puts search away.
                Rectangle()
                    .foregroundStyle(.clear)
                    .contentShape(.rect)
                    .onTapGesture { closeSearch() }
                    .allowsHitTesting(searching)
            }
            .scrollIndicators(.hidden)
            .background(LM.paper.ignoresSafeArea())
            .scrollPosition($position)
            // Once the header has scrolled away, content dissolves under the page's edge.
            .overlay(alignment: .top) { EdgeDissolve(scroll: band, hold: lane.stuck ? LaneBar.lift : 0) }
            // Past the week strip, the week floats here and follows the day in view.
            .overlay(alignment: .top) {
                let on = lane.stuck && log.feed == .loaded && !showsPrompt
                LaneBar(days: days, selected: lane.picked(in: days)) { show($0) }
                    .padding(.horizontal, LM.page)
                    .padding(.top, LaneBar.lift)
                    .opacity(on ? 1 : 0)
                    .scaleEffect(on ? 1 : 0.92, anchor: .top)
                    .animation(.spring(response: 0.32, dampingFraction: 0.86), value: on)
                    .allowsHitTesting(on)
                    .accessibilityHidden(!on)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY.rounded() } action: { y in
                        lane.edge = y
                    }
            }
            .overlay(alignment: .top) {
                HomeSearchBar(progress: $searchPull, isExpanded: $searching,
                              days: days, items: inbox,
                              onMemory: { openMemory = $0 },
                              onItem: { opened = $0 },
                              onPerson: { openPerson = $0 })
                    .padding(.top, 10)
            }
            .sensoryFeedback(.selection, trigger: searching) { $1 }
            .onScrollGeometryChange(for: CGFloat.self) { geo in
                geo.contentOffset.y + geo.contentInsets.top
            } action: { _, y in
                band.update(y)
            }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { lane.jumping = false }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 10) {
                    if let last = lastTriage {
                        UndoBar(title: last.item.title, kind: last.kind, onUndo: undo)
                            .padding(.horizontal, LM.page)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                            .id(last.item.id)
                    }
                    Color.clear.frame(height: CaptureDock.clearance - 24)
                }
            }
            // And under the Ask pill, so it never sits on top of a row.
            .overlay(alignment: .bottom) {
                // Taller than it looks: the lower half is solid and runs off the screen.
                LinearGradient(stops: [.init(color: LM.paper.opacity(0), location: 0),
                                       .init(color: LM.paper.opacity(0.9), location: 0.29),
                                       .init(color: LM.paper, location: 0.58),
                                       .init(color: LM.paper, location: 1)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 130)
                    .offset(y: 40)
                    .allowsHitTesting(false)
            }
            .toolbar(.hidden, for: .navigationBar)
            .onChange(of: moment, initial: true) {
                log.ready = nil
                log.enter(moment.id == Moments.workday.id ? .before : moment.id == Moments.meeting.id ? .during : .after,
                          clock: moment.clock)
            }
            .onChange(of: log.items.filter(\.done).map(\.title)) { _, done in
                // Something done from the live card leaves the inbox too.
                withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
                    items.removeAll { done.contains($0.title) }
                }
            }
            .navigationDestination(isPresented: $viewAll) {
                InboxAllView(items: inbox,
                             onOpen: { opened = $0 },
                             onTriage: triage,
                             onDoIt: { doing = $0 },
                             onBack: { viewAll = false })
            }
            .sheet(item: $opened) { item in
                ActionDetail(item: item, onComplete: { triage(item, .done) })
                    .navigationTransition(.zoom(sourceID: item.id, in: zoom))
            }
            .sheet(item: $openMemory) { m in RecordingView(memory: m, dayLabel: "Today") }
            .sheet(item: $openPerson) { p in NavigationStack { PersonPage(person: p) } }
            .sheet(item: $openWaiting) { item in
                WaitingSheet(item: item, nudged: nudged.contains(item.id),
                             onNudge: { withAnimation(.snappy) { _ = nudged.insert(item.id) } },
                             onGotIt: {
                                 withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
                                     waiting.removeAll { $0.id == item.id }
                                 }
                             })
            }
            .sheet(isPresented: $notifications) {
                NotificationsSheet(items: inbox, log: log) { item in
                    notifications = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { opened = item }
                }
            }
            .doIt($doing) { item in triage(item, .done) }
        }
    }

    // What's under the header. The capture itself lives in the strip at the bottom.

    @ViewBuilder private var feed: some View {
        if let ready = log.ready, !log.active {
            ReadyCard(memory: ready, count: log.found(in: ready.title).count,
                      onOpen: { openMemory = ready },
                      onClose: { withAnimation(.snappy) { log.ready = nil } })
                .padding(.bottom, LM.section)
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
        }
        if log.onMac {
            OtherDeviceCard(log: log)
                .padding(.bottom, LM.section)
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
        }

        switch log.feed {
        case .loading:
            FeedSkeleton().transition(.opacity)
        case .failed:
            FeedError { Task { await reload() } }.transition(.opacity)
        case .loaded:
            if !log.fresh {
                SmartStack(items: inbox, style: log.important, namespace: zoom,
                           onOpen: { opened = $0 },
                           onTriage: triage,
                           onDoIt: { doing = $0 },
                           onViewAll: {
                               Haptics.light()
                               viewAll = true
                           })
                    .padding(.bottom, LM.section)
                // Important is the task. This is the person: someone to call, to
                // meet, or to chase. Ticking one off takes it away.
                if !waiting.isEmpty {
                    WaitingOnSection(items: waiting, nudged: nudged, onOpen: { item in
                        Haptics.soft()
                        openWaiting = item
                    }, onDone: { item in
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
                            waiting.removeAll { $0.id == item.id }
                        }
                    })
                    .padding(.bottom, LM.section)
                    .transition(.opacity)
                }
            }
            MemoryLaneSection(days: days, lane: lane,
                              onSeeAll: { onGo(.memories) }, onPick: show, week: true)
        }
    }

    private func show(_ day: DayDigest) {
        guard let top = lane.tops[day.id] else { return }
        Haptics.selection()
        // Today rests with the week strip in view above it.
        let first = day.id == days.last?.id
        let from = first ? lane.sectionTop : top
        // Clear of where content dissolves under the page's edge.
        let lead: CGFloat = first ? 52 : LaneBar.lift + LaneBar.height + 14
        let rest = lane.edge + lead
        lane.jumping = true
        lane.current = day.id
        withAnimation(.spring(response: 0.5, dampingFraction: 0.92)) {
            position.scrollTo(y: max(0, band.y + from - rest))
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
            lane.jumping = false
            lane.read(days: days, line: lane.edge)
        }
    }

    private func closeSearch() {
        withAnimation(SearchPull.animation) {
            searchPull = 0
            searching = false
        }
        dropKeyboard()
    }

    /// Nothing on Home keeps the keyboard once it is put away. A field that does
    /// gets it back at the next tap, which hides the bar and breaks the Ask lift.
    private func dropKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private func reload() async {
        withAnimation(.snappy) { log.feed = .loading }
        try? await Task.sleep(for: .seconds(1.6))
        withAnimation(.snappy) { log.feed = .loaded }
    }

    private func triage(_ item: Actionable, _ kind: Triage) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
            items.remove(at: index)
            handled += 1
            lastTriage = (item, kind, index)
        }
        if kind == .done, let live = log.items.first(where: { $0.title == item.title }) {
            log.setDone(live.id)
        }
        let id = item.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            if lastTriage?.item.id == id { withAnimation(.snappy) { lastTriage = nil } }
        }
    }

    private func undo() {
        guard let last = lastTriage else { return }
        Haptics.light()
        if let live = log.items.first(where: { $0.title == last.item.title }) {
            log.setDone(live.id, false)
            if live.id == "aradhana" { log.stage = .filed }
        }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
            items.insert(last.item, at: min(last.index, items.count))
            handled -= 1
            lastTriage = nil
        }
    }
}

struct UndoBar: View {
    let title: String
    let kind: Triage
    var onUndo: () -> Void

    /// Sparks fly off the bar's edge when something is done. Archiving stays quiet.
    @State private var burst = MFBurst()

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: kind == .done ? "checkmark.circle.fill" : "archivebox.fill")
                .foregroundStyle(.white)
            Text("\(kind == .done ? "Done" : "Archived") · \(title)")
                .font(.lm(.subheadline, .medium))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 8)
            Button("Undo", action: onUndo)
                .font(.lm(.subheadline, .semibold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 18)
        .frame(height: 50)
        .lit(.ink, lift: 0.6)
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .background {
            if kind == .done {
                MFFlourishLayer(burst: burst, t: .liveMind, outer: true, radius: 25)
                    .padding(-MFFlourish.reach)
            }
        }
        .onAppear { if kind == .done { burst.done() } }
    }
}

// MARK: - People

/// One person: who they are to you, and how many memories you share.
struct PersonRow: View {
    let person: Person

    var body: some View {
        HStack(spacing: 14) {
            Avatar(person: person, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(person.name)
                    .font(.lm(.headline, .medium))
                    .foregroundStyle(LM.ink)
                Text(person.relation)
                    .font(.lm(.subheadline))
                    .foregroundStyle(LM.ink2)
                    .lineLimit(1)
            }
            Spacer()
            Text("\(person.memories)")
                .font(.lm(.subheadline))
                .foregroundStyle(LM.ink3)
        }
    }
}

#Preview { RootView() }

/// Says when the page is back on screen after the lift. It reads the engine in
/// its own body, so the page around it is not redrawn on every tick.
private struct PageBack: View {
    let engine: TideEngine
    var action: () -> Void

    var body: some View {
        Color.clear
            .onChange(of: engine.bandOpacity > 0.35) { _, back in
                if back { action() }
            }
    }
}
