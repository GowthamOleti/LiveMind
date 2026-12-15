import SwiftUI
import UIKit

// MARK: - Right now

/// One thing the sheet offers.
struct NowAction: Identifiable {
    enum Kind { case catchUp, mark, followUp, pause, resume, start, due, search, ask }

    let kind: Kind
    let symbol: String
    let title: String
    let note: String

    var id: Kind { kind }
}

/// Hold Ask: what can be done right now.
///
/// In a capture it is about the room you are in: catch up, mark the moment, draft
/// the follow-up, pause. Otherwise it is the few ways to start something.
struct RightNowSheet: View {
    var log: LiveLog
    /// For the things that open something else. Called as the sheet leaves.
    var onPick: (NowAction.Kind) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The tiles come up one after another once the sheet is there.
    @State private var shown = false
    /// When the moment was marked, once it has been.
    @State private var marked: String?
    @State private var burst = MFBurst()

    private static let tileRadius: CGFloat = 28

    private var inCapture: Bool {
        log.session != nil && (log.capture == .capturing || log.capture == .paused || log.capture == .interrupted)
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let time = LiveLog.time(log.seconds())
            VStack(alignment: .leading, spacing: 0) {
                bar
                heading(time)
                    .padding(.top, 18)
                grid(time)
                    .padding(.top, 20)
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 20)
        .background(.white)
        .presentationDetents([.height(388)])
        .presentationBackground(Color.white)
        .presentationCornerRadius(40)
        .onAppear { shown = true }
    }

    private var bar: some View {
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
            Text("Right now")
                .font(.lm(.callout, .medium))
                .foregroundStyle(LM.ink2)
            Spacer()
            Color.clear.frame(width: 36, height: 36)
        }
    }

    /// Where you are: the capture and who is in it, or that nothing is running.
    @ViewBuilder private func heading(_ time: String) -> some View {
        if inCapture, let session = log.session {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.title)
                        .font(.display(24))
                        .tracking(-0.6)
                        .foregroundStyle(LM.ink)
                        .lineLimit(1)
                    HStack(spacing: 7) {
                        LevelBars(active: log.capture == .capturing)
                            .frame(width: 14, height: 11)
                        Text("\(state) · \(time)")
                    }
                    .font(.lm(.subheadline))
                    .foregroundStyle(LM.ink2)
                }
                Spacer(minLength: 0)
                AvatarStack(people: session.people, size: 32)
            }
            .accessibilityElement(children: .combine)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text("Nothing is being captured")
                    .font(.display(24))
                    .tracking(-0.6)
                    .foregroundStyle(LM.ink)
                Text("Start one, or ask about what you've heard.")
                    .font(.lm(.subheadline))
                    .foregroundStyle(LM.ink2)
            }
        }
    }

    private var state: String {
        switch log.capture {
        case .paused: "Paused"
        case .interrupted: "Interrupted"
        default: "Capturing"
        }
    }

    private func actions(_ time: String) -> [NowAction] {
        guard inCapture else {
            return [
                NowAction(kind: .start, symbol: "waveform", title: "Start capturing", note: "A note to yourself"),
                NowAction(kind: .due, symbol: "checklist", title: "What's due today", note: "Ask LiveMind"),
                NowAction(kind: .search, symbol: "magnifyingglass", title: "Search memories", note: "Anything you've heard"),
                NowAction(kind: .ask, symbol: "sparkle", title: "Ask anything", note: "Type or talk")
            ]
        }
        return [
            NowAction(kind: .catchUp, symbol: "clock.arrow.circlepath", title: "Catch me up", note: "The last 5 minutes"),
            NowAction(kind: .mark, symbol: "bookmark", title: "Mark this moment", note: "At \(time)"),
            NowAction(kind: .followUp, symbol: "envelope", title: "Draft the follow-up", note: "For \(log.room)"),
            log.capture == .capturing
                ? NowAction(kind: .pause, symbol: "pause", title: "Pause capturing", note: "Until you resume")
                : NowAction(kind: .resume, symbol: "play", title: "Resume capturing", note: "From where it stopped")
        ]
    }

    private func grid(_ time: String) -> some View {
        let all = actions(time)
        return VStack(spacing: 12) {
            ForEach(0..<2, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(0..<2, id: \.self) { column in
                        tile(all[row * 2 + column], index: row * 2 + column)
                    }
                }
            }
        }
    }

    /// The first tile is the likeliest thing to want, and the one black thing here.
    private func tile(_ action: NowAction, index: Int) -> some View {
        let lead = index == 0
        let done = action.kind == .mark && marked != nil
        let shape = RoundedRectangle(cornerRadius: Self.tileRadius, style: .continuous)

        return Button { pick(action) } label: {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .leading) {
                    Image(systemName: action.symbol)
                        .font(.system(size: 20, weight: .medium))
                        .opacity(done ? 0 : 1)
                    if action.kind == .mark {
                        MFCheck(on: done, t: .liveMind, fill: LM.ink, ink: .white, size: 24)
                            .opacity(done ? 1 : 0)
                    }
                }
                .frame(height: 26, alignment: .leading)

                Spacer(minLength: 0)

                Text(done ? "Marked" : action.title)
                    .font(.lm(.callout, .medium))
                    .tracking(-0.2)
                    .lineLimit(1)
                    // The words change at once; the tick carries the moment.
                    .contentTransition(.identity)
                Text(done ? "At \(marked ?? "")" : action.note)
                    .font(.lm(.footnote))
                    .foregroundStyle(lead ? Color.white.opacity(0.62) : LM.ink2)
                    .lineLimit(1)
                    .padding(.top, 2)
            }
            .foregroundStyle(lead ? Color.white : LM.ink)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 112)
            .background {
                if lead {
                    // Lit from inside its edge, like the Ask pill.
                    shape
                        .fill(Color.black
                            .shadow(.inner(color: .white.opacity(0.5), radius: 6, x: 0, y: 2))
                            .shadow(.inner(color: .white.opacity(0.2), radius: 1.5, x: 0, y: -1)))
                        .shadow(color: .black.opacity(0.18), radius: 14, y: 8)
                } else {
                    shape
                        .fill(.white)
                        .shadow(color: .black.opacity(0.07), radius: 22, y: 10)
                        .shadow(color: .black.opacity(0.03), radius: 1, y: 1)
                }
            }
            .background {
                // Sparks off the tile when the moment is marked.
                if action.kind == .mark {
                    MFFlourishLayer(burst: burst, t: .liveMind, outer: true, radius: Self.tileRadius)
                        .padding(-MFFlourish.reach)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(BrinkPressStyle())
        .opacity(shown ? 1 : 0)
        .offset(y: shown || reduceMotion ? 0 : 16)
        .animation(.spring(response: 0.46, dampingFraction: 0.82).delay(0.06 + Double(index) * 0.045), value: shown)
        .accessibilityLabel("\(action.title). \(action.note)")
    }

    private func pick(_ action: NowAction) {
        switch action.kind {
        case .mark:
            // Stays to show it landed, then leaves on its own.
            guard marked == nil else { return }
            Haptics.success()
            log.mark()
            withAnimation(.snappy) { marked = LiveLog.time(log.seconds()) }
            burst.done()
            Task {
                try? await Task.sleep(for: .seconds(1.3))
                dismiss()
            }
        case .pause:
            log.pause()
            dismiss()
        case .resume:
            log.resume()
            dismiss()
        default:
            Haptics.light()
            dismiss()
            onPick(action.kind)
        }
    }
}
