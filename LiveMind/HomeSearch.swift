import SwiftUI

/// How Home's search is pulled open. These are ESBar's own sums: 200 points of
/// pull is all the way, a little more stretches it, and a flick counts too.
struct SearchPull {
    static let animation: Animation = .snappy(duration: 0.35, extraBounce: 0.1)

    /// How open the bar is while the finger is still down.
    static func progress(_ translation: CGPoint) -> CGFloat {
        let distance: CGFloat = 200
        let progress = max(min(translation.y / distance, 1), 0)
        let springProgress = min(max(translation.y - distance, 0) / 720, 1) * 0.2
        return progress + springProgress
    }

    /// Whether letting go here opens it.
    static func opens(_ translation: CGPoint, _ velocity: CGPoint) -> Bool {
        let distance: CGFloat = 200
        let progress = max(min(translation.y / distance, 1), 0)
        let velocityProgress = max(min((velocity.y / 10) / distance, 1), 0)
        return (progress + velocityProgress) > 0.5
    }
}

/// Home's search. Pull the page down past its top and the bar comes in; let go
/// and it opens into what it found.
///
/// This is ESBar's ExpandableSearchBar with its sizes and motion kept. What is
/// different: it is not there until the page is pulled, and where the sample had
/// placeholder rows it has LiveMind's memories, things to do and people.
struct HomeSearchBar: View {
    @Binding var progress: CGFloat
    @Binding var isExpanded: Bool
    let days: [DayDigest]
    let items: [Actionable]
    var onMemory: (Memory) -> Void
    var onItem: (Actionable) -> Void
    var onPerson: (Person) -> Void

    @State private var searchText: String = ""
    @FocusState private var isFocused: Bool
    /// Where the results are scrolled to, so they can be put back under the field.
    @State private var scroll = ScrollPosition(edge: .top)
    /// A finger is on the results, or they are still coasting.
    @State private var moving = false
    /// The results sit lower than their own top.
    @State private var adrift = false

    private let searchBarHeight: CGFloat = 45
    private let contentHeight: CGFloat = 330

    /// One thing the search found.
    private enum Hit: Identifiable {
        case person(Person)
        case item(Actionable)
        case memory(DayDigest, Memory)

        var id: String {
            switch self {
            case .person(let p): "p-\(p.id)"
            case .item(let a): "a-\(a.id)"
            case .memory(_, let m): "m-\(m.id)"
            }
        }
    }

    private var q: String { searchText.trimmingCharacters(in: .whitespaces).lowercased() }

    /// With nothing typed: the most recent memories. Otherwise people, then
    /// what is important, then memories.
    private var hits: [Hit] {
        let all = days.reversed().flatMap { d in d.memories.map { (d, $0) } }
        guard !q.isEmpty else { return all.prefix(6).map { .memory($0.0, $0.1) } }
        let people = People.all.filter { $0.name.lowercased().contains(q) }
        let inbox = items.filter { $0.title.lowercased().contains(q) || $0.detail.lowercased().contains(q) }
        let memories = all.filter { _, m in
            m.title.lowercased().contains(q) || m.summary.lowercased().contains(q)
                || m.people.contains { $0.name.lowercased().contains(q) }
        }
        return people.map { .person($0) } + inbox.map { .item($0) } + memories.prefix(20).map { .memory($0.0, $0.1) }
    }

    var body: some View {
        let height: CGFloat = searchBarHeight + (contentHeight - searchBarHeight) * progress

        ScrollView(.vertical) {
            LazyVStack(spacing: 12) {
                results
            }
            /// Only showing after it's expanded!
            .opacity(isExpanded ? 1 : 0)
            .padding(15)
        }
        .safeAreaBar(edge: .top, spacing: 0) {
            searchBar
        }
        .scrollIndicators(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .top)
        // The keyboard hides the band, and the panel moves up by the band's height.
        // A scroll view that is moved can leave its rows where they were on screen,
        // which opens a gap under the field. Anything that leaves the rows below
        // their own top, with no finger on them, puts them back.
        .scrollPosition($scroll)
        .onScrollGeometryChange(for: Bool.self) { geo in
            geo.contentOffset.y < -geo.contentInsets.top - 0.5
        } action: { _, low in
            adrift = low
            if low, !moving { settle() }
        }
        .onScrollPhaseChange { _, phase in
            moving = phase != .idle
            if phase == .idle, adrift { settle() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in settle() }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in settle() }
        .frame(height: height)
        .allowsHitTesting(isExpanded)
        .clipShape(.rect(cornerRadius: 30))
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 30))
        /// Max Button size on both sides is 60!
        .padding(.horizontal, 60 * (1 - progress))
        .padding(.horizontal, 15)
        // Not there until the page is pulled.
        .opacity(min(1, progress * 4))
        .offset(y: -10 * (1 - min(1, progress * 3)))
        .onChange(of: isExpanded) { _, open in
            // Closed: the next search starts clean.
            if !open { DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { if !isExpanded { searchText = "" } } }
        }
    }

    /// Puts the first result back under the field.
    private func settle() {
        guard isExpanded else { return }
        withAnimation(SearchPull.animation) { scroll.scrollTo(edge: .top) }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(LM.ink2)

            TextField("", text: $searchText, prompt: Text("Search your notes").foregroundStyle(LM.ink3))
                .font(.lm(.body))
                .foregroundStyle(LM.ink)
                .focused($isFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                // Closed, the field cannot take the keyboard. Left able to, it took
                // it back at the next tap on the page, in the middle of the Ask lift.
                .disabled(!isExpanded)
        }
        .geometryGroup()
        .padding(.horizontal, 15)
        .frame(height: searchBarHeight)
        /// Slight Top Padding (As it's too rounded!)
        .padding(.top, 5 * progress)
        /// Enabling Search Textfield!
        .onChange(of: isExpanded) { oldValue, newValue in
            /// Little delay to not to interfere with the animation!
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                isFocused = newValue
            }
        }
    }

    @ViewBuilder private var results: some View {
        if hits.isEmpty {
            Text("Nothing matches “\(searchText)”.")
                .font(.lm(.callout))
                .foregroundStyle(LM.ink2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
        }
        ForEach(hits) { hit in
            Button { pick(hit) } label: {
                switch hit {
                case .person(let p):
                    row(p.name, p.relation) { Avatar(person: p, size: 40) }
                case .item(let a):
                    row(a.title, a.when) { thumb(a.art) }
                case .memory(let day, let m):
                    row(m.title, "\(day.title) · \(m.start)") { thumb(m.art) }
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func pick(_ hit: Hit) {
        Haptics.light()
        withAnimation(SearchPull.animation) {
            progress = 0
            isExpanded = false
        }
        // The bar closes and the keyboard leaves, then what was picked opens.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            switch hit {
            case .person(let p): onPerson(p)
            case .item(let a): onItem(a)
            case .memory(_, let m): onMemory(m)
            }
        }
    }

    private func thumb(_ art: Illo) -> some View {
        SceneImage(illo: art)
            .frame(width: 40, height: 40)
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
        .contentShape(Rectangle())
    }
}
