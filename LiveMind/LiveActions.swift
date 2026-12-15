import SwiftUI

/// Only unfinished tasks from the active conversation belong on Home.
struct LiveActions: View {
    let log: LiveLog
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var beamVisible = false
    @Binding var showAll: Bool
    let folder: MemoryFolders.Folder?
    @State private var listSelection: LiveItem?
    @State private var selected: LiveItem?
    @State private var pending: LiveItem?
    @State private var openSwipe: String?

    private var tasks: [LiveItem] { log.pendingCues }

    var body: some View {
        let actions = tasks
        let visible = actions.prefix(folder == .tasks ? actions.count : 2)
        let motion: Animation = reduceMotion ? .easeOut(duration: 0.18) : .spring(response: 0.4, dampingFraction: 0.88)
        Group {
            if !actions.isEmpty && (folder == .tasks || folder == nil) {
                VStack(spacing: 0) {
                    ForEach(visible) { item in
                        if item.id != actions.first?.id {
                            Divider().padding(.leading, 46)
                        }
                        row(item)
                            .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: -8)))
                    }
                    if actions.count > visible.count {
                        Divider()
                        Button {
                            Haptics.selection()
                            showAll = true
                        } label: {
                            HStack(spacing: 4) {
                                Text("See all \(actions.count)")
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(LM.ink2)
                        .font(.lm(.footnote, .medium))
                    }
                }
                .foregroundStyle(LM.ink)
                .padding(.horizontal, 16)
                .padding(.top, 5)
                .padding(.bottom, actions.count > visible.count ? 0 : 5)
                .softCard(radius: 26)
                .borderBeam(border: .white, beam: [.green, .blue, .pink, .orange, .indigo],
                            beamBlur: 15, cornerRadius: 26, isEnabled: beamVisible && !reduceMotion)
                .task(id: actions.first?.id) {
                    // Remember the whole stack so revealing an older cue stays quiet.
                    let arrivals = Set(actions.map(\.id)).subtracting(log.shownCueIDs)
                    guard !arrivals.isEmpty else { return }
                    log.shownCueIDs.formUnion(arrivals)
                    guard !reduceMotion else { return }
                    beamVisible = true
                    do {
                        try await Task.sleep(for: .milliseconds(2250))
                        withAnimation(.easeOut(duration: 0.25)) { beamVisible = false }
                    } catch {
                        beamVisible = false
                    }
                }
                .padding(.bottom, LM.section)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
            }
        }
        .animation(motion, value: actions.map(\.id))
        .onChange(of: actions.isEmpty) { _, empty in
            if empty { showAll = false }
        }
        .onChange(of: showAll) { openSwipe = nil }
        .onChange(of: folder) { openSwipe = nil }
        .sheet(item: $selected, onDismiss: performPending) { detail($0) }
        .sheet(isPresented: $showAll, onDismiss: performPending) {
            VStack(spacing: 0) {
                HStack {
                    Text("All actions").font(.display(24)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button { showAll = false } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(width: 36, height: 36)
                            .background(LM.surface, in: Circle())
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Close")
                }
                .padding(.top, 18)
                .padding(.bottom, 8)
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(tasks) { item in
                            if item.id != tasks.first?.id { Divider().padding(.leading, 46) }
                            row(item)
                        }
                    }
                }
            }
            .foregroundStyle(LM.ink)
            .padding(.horizontal, LM.page)
            .presentationDetents([.medium, .large])
            .presentationBackground(Color.white)
            .presentationDragIndicator(.visible)
            .sheet(item: $listSelection, onDismiss: {
                if pending != nil { showAll = false }
            }) { detail($0) }
        }
    }

    private func performPending() {
        guard let item = pending else { return }
        pending = nil
        if tasks.contains(where: { $0.id == item.id }) { log.act(on: item) }
    }

    @ViewBuilder private func detail(_ item: LiveItem) -> some View {
        if !item.chain.isEmpty {
            ChainPage(item: item, log: log)
        } else {
            review(item)
        }
    }

    private func closeReview() {
        listSelection = nil
        selected = nil
    }

    private func row(_ item: LiveItem) -> some View {
        Button {
            if openSwipe != nil {
                withAnimation(.snappy) { openSwipe = nil }
                return
            }
            Haptics.soft()
            if showAll { listSelection = item } else { selected = item }
        } label: {
            HStack(spacing: 10) {
                ItemTile(item: item, dot: false)
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.lm(.callout, .medium))
                        .tracking(-0.25)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 5) {
                        Text(item.speaker?.name ?? "You")
                        if let positive = item.relevant {
                            Image(systemName: positive ? "hand.thumbsup.fill" : "hand.thumbsdown.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(positive ? Color.blue : .orange)
                                .accessibilityLabel(positive ? "Relevant" : "Irrelevant")
                        }
                    }
                    .font(.lm(.footnote))
                    .foregroundStyle(LM.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(item.chain.isEmpty ? "Review" : "\(item.chain.count) steps")
                    .font(.lm(.footnote, .semibold))
                    .fixedSize()
                    .padding(.horizontal, 12)
                    .frame(height: 34)
                    .background(LM.surface, in: Capsule())
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(BrinkPressStyle())
        .accessibilityHint("Review this suggestion")
        .modifier(CueSwipe(item: item, log: log, openID: $openSwipe))
    }

    private func review(_ item: LiveItem) -> some View {
        CueReview(item: item, chooseApp: log.mode == .deepLink, close: closeReview) {
            pending = item
            closeReview()
        } complete: {
            closeReview()
            log.setDone(item.id)
        }
    }
}
