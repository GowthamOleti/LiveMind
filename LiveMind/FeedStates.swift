import SwiftUI

// MARK: - Sky

/// The light behind the top of Home: a sky blue that drifts very slightly,
/// like light moving over brushed metal. It ends in the page colour.
struct Sky: View {
    let hour: Int

    private static let deep = Color(red: 0.10, green: 0.45, blue: 0.94)

    /// The colour at the very top, for the space above the content when it is pulled down.
    var top: Color { Self.deep }

    private static let colors: [Color] = [
        deep, deep, deep,
        Color(red: 0.15, green: 0.52, blue: 0.96), Color(red: 0.30, green: 0.63, blue: 0.99), Color(red: 0.13, green: 0.50, blue: 0.95),
        Color(red: 0.58, green: 0.80, blue: 1.00), Color(red: 0.78, green: 0.90, blue: 1.00), Color(red: 0.52, green: 0.76, blue: 0.99),
        LM.paper, LM.paper, LM.paper
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { tl in
            MeshGradient(width: 3, height: 4, points: Self.points(tl.date.timeIntervalSinceReferenceDate),
                         colors: Self.colors, smoothsColors: true)
        }
    }

    /// The inner points wander a few percent, slowly. The edges stay put.
    nonisolated private static func points(_ t: Double) -> [SIMD2<Float>] {
        func f(_ x: Double) -> Float { Float(x) }
        return [
            [0, 0], [0.5, 0], [1, 0],
            [0, f(0.44 + 0.025 * sin(t * 0.31))],
            [f(0.50 + 0.10 * sin(t * 0.23)), f(0.46 + 0.045 * cos(t * 0.27))],
            [1, f(0.45 + 0.03 * sin(t * 0.19 + 1.3))],
            [0, f(0.77 + 0.03 * cos(t * 0.25))],
            [f(0.50 + 0.12 * cos(t * 0.17 + 2.1)), f(0.79 + 0.035 * sin(t * 0.29))],
            [1, f(0.78 + 0.03 * sin(t * 0.21 + 3.0))],
            [0, 1], [0.5, 1], [1, 1]
        ]
    }

    /// "3:24 PM" as an hour of the day.
    static func hour(of clock: String) -> Int {
        let parts = clock.split(separator: " ")
        guard let h = parts.first?.split(separator: ":").first.flatMap({ Int($0) }) else { return 12 }
        return (h % 12) + (parts.last == "PM" ? 12 : 0)
    }
}

// MARK: - First open

/// Home before anything has been captured. The headline already says there is
/// nothing yet, so this is a picture and the one thing to do about it.
struct FirstOpenPrompt: View {
    var onStart: () -> Void
    var onConnect: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Image("scene-coffee")
                .resizable()
                .scaledToFill()
                .frame(width: 200, height: 200)
                .clipShape(.circle)
                .shadow(color: .black.opacity(0.10), radius: 30, y: 10)
                .accessibilityHidden(true)

            Button(action: onStart) {
                HStack(spacing: 8) {
                    Image(systemName: "waveform")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Start capturing")
                        .font(.lm(.subheadline, .medium))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .frame(height: 50)
                .background(Capsule().fill(LM.ink).shadow(color: .black.opacity(0.2), radius: 20, y: 8))
            }
            .buttonStyle(BrinkPressStyle())
            .padding(.top, 34)

            Button(action: onConnect) {
                Text("or connect Gmail and Calendar")
                    .font(.lm(.footnote))
                    .foregroundStyle(LM.ink3)
                    .frame(height: 44)
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 36)
    }
}

/// The first version of that invitation, with drifting chips. Kept to compare.
struct FirstOpenChips: View {
    private let chips: [(String, CGFloat, CGFloat, Double)] = [
        ("Meetings", -70, -40, -8),
        ("Voice notes", 78, -62, 6),
        ("Conversations", -40, 22, 4),
        ("Journaling", 92, 10, -10),
        ("All day", 10, 84, 3)
    ]

    var body: some View {
        VStack(spacing: 0) {
            Text("Capture your day")
                .font(.display(30))
                .tracking(-0.9)
                .foregroundStyle(LM.ink)
            Text("LiveMind listens, then hands you what needs doing.")
                .font(.lm(.callout))
                .foregroundStyle(LM.ink2)
                .multilineTextAlignment(.center)
                .padding(.top, 8)

            TimelineView(.animation(minimumInterval: 1 / 30)) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate
                ZStack {
                    ForEach(Array(chips.enumerated()), id: \.offset) { i, c in
                        Text(c.0)
                            .font(.lm(.subheadline, .medium))
                            .foregroundStyle(LM.ink)
                            .padding(.horizontal, 18)
                            .frame(height: 42)
                            .background(
                                Capsule().fill(.white)
                                    .shadow(color: .black.opacity(0.09), radius: 12, y: 6)
                            )
                            .rotationEffect(.degrees(c.3 + sin(t * 0.7 + Double(i)) * 2))
                            .offset(x: c.1, y: c.2 + CGFloat(sin(t * 0.9 + Double(i) * 1.7)) * 6)
                    }
                }
                .frame(height: 250)
            }
            .padding(.top, 34)
            .accessibilityHidden(true)

            Image(systemName: "arrow.down")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(LM.ink3)
                .padding(.top, 8)
            Text("Tap Capture to begin")
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink3)
                .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }
}

// MARK: - Loading and failure

/// Three placeholder cards while memories load.
struct FeedSkeleton: View {
    var body: some View {
        VStack(spacing: 16) {
            ForEach(0..<3, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color(white: 0.90))
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .shimmer()
            }
        }
        .accessibilityLabel("Loading your memories")
    }
}

struct FeedError: View {
    var onRetry: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(LM.ink)
                .frame(width: 64, height: 64)
                .lit(in: Circle())
            Text("Couldn't load your memories")
                .font(.display(22))
                .tracking(-0.5)
                .foregroundStyle(LM.ink)
                .padding(.top, 18)
            Text("Check your connection, then pull down or try again.")
                .font(.lm(.subheadline))
                .foregroundStyle(LM.ink2)
                .multilineTextAlignment(.center)
                .padding(.top, 6)
            Button("Retry", action: onRetry)
                .buttonStyle(InkPillStyle(height: 48, wide: false))
                .padding(.top, 20)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}

// MARK: - Inbox digest

/// The mail that needs you, gathered into one card in the day's feed.
struct InboxDigestCard: View {
    @Environment(LiveLog.self) private var log

    private let mails = [
        ("IndiGo", "Web check-in opens tomorrow at 2:15 PM"),
        ("Kunal Rao", "Any notes on the onboarding copy?")
    ]

    var body: some View {
        Button {
            Haptics.light()
            log.ask = AskRequest(
                question: "What's in my inbox digest?",
                qa: AskQA(answer: "12 new emails since this morning, and two need you.\n\n• IndiGo: web check-in for Sunday's flight opens tomorrow at 2:15 PM\n• Kunal Rao: he's waiting on your notes for the onboarding copy\n\nThe other ten are newsletters and receipts.",
                          steps: ["Reading today's mail", "Sorting what needs a reply", "Checking it against your week"],
                          citations: [AskCitation(art: .mail, title: "Inbox digest", when: "Today, 9:00 AM")]))
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "envelope")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Inbox digest")
                        .font(.lm(.footnote, .semibold))
                    Spacer()
                    Text("12 new · 2 need you")
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink2)
                }
                .foregroundStyle(LM.ink)
                ForEach(mails, id: \.0) { m in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(m.0)
                            .font(.lm(.subheadline, .medium))
                            .foregroundStyle(LM.ink)
                            .fixedSize()
                        Text(m.1)
                            .font(.lm(.subheadline))
                            .foregroundStyle(LM.ink2)
                            .lineLimit(1)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
        }
        .buttonStyle(BrinkPressStyle())
    }
}

// MARK: - Lock screen

/// The capture as it shows on the Lock Screen: the time it has been running,
/// the newest task with its button, and a way to stop.
///
/// A preview drawn in the app. A real Live Activity needs a widget extension.
struct LockScreenPreview: View {
    var log: LiveLog
    let date: String
    let clock: String
    var onDoIt: (LiveItem) -> Void
    var onNew: () -> Void
    @Environment(\.dismiss) private var dismiss

    private var task: LiveItem? { log.current.last { !$0.done && $0.kind == .task } ?? log.current.last { !$0.done } }

    var body: some View {
        ZStack {
            Sky(hour: 22).ignoresSafeArea()
            Color.black.opacity(0.35).ignoresSafeArea()

            VStack(spacing: 0) {
                island.padding(.top, 2)
                Text(date)
                    .font(.lm(.title3, .medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.top, 40)
                Text(clock.components(separatedBy: " ").first ?? clock)
                    .font(.display(104, .semibold))
                    .tracking(-4)
                    .foregroundStyle(.white)
                    .padding(.top, -8)

                Spacer()

                activity
                    .padding(.horizontal, 12)

                Button { dismiss() } label: {
                    VStack(spacing: 8) {
                        Text("Swipe up to open")
                            .font(.lm(.footnote, .medium))
                            .foregroundStyle(.white.opacity(0.6))
                        Capsule().fill(.white).frame(width: 140, height: 5)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 22)
                    .padding(.bottom, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open LiveMind")
            }
        }
        .gesture(DragGesture(minimumDistance: 30).onEnded { v in
            if v.translation.height < -60 { dismiss() }
        })
        .statusBarHidden()
        .preferredColorScheme(.dark)
    }

    /// The Dynamic Island while a capture runs.
    private var island: some View {
        HStack(spacing: 8) {
            LevelBars(active: log.capture == .capturing, bars: 4)
                .frame(width: 18, height: 14)
                .foregroundStyle(.white)
            Spacer()
            TimelineView(.periodic(from: .now, by: 1)) { tl in
                Ticker(LiveLog.time(log.seconds(at: tl.date)))
                    .font(.lm(.footnote, .semibold))
                    .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 16)
        .frame(width: 190, height: 37)
        .background(Capsule().fill(.black))
    }

    private var activity: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("LiveMind")
                        .font(.lm(.callout, .semibold))
                        .foregroundStyle(.white)
                    TimelineView(.periodic(from: .now, by: 1)) { tl in
                        Ticker(log.capture == .paused ? "Paused" : LiveLog.time(log.seconds(at: tl.date)))
                            .font(.lm(.footnote))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                Spacer()
                chip("New") {
                    dismiss()
                    onNew()
                }
                chip("Stop") {
                    log.stop()
                    dismiss()
                }
            }

            if let task {
                HStack(spacing: 10) {
                    Image(systemName: task.symbol(direct: log.mode == .direct))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 28, height: 28)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.white))
                    Text(task.title)
                        .font(.lm(.subheadline, .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Button(task.button) {
                        dismiss()
                        onDoIt(task)
                    }
                    .font(.lm(.footnote, .semibold))
                    .foregroundStyle(LM.ink)
                    .padding(.horizontal, 14)
                    .frame(height: 32)
                    .lit(lift: 0.6)
                    .buttonStyle(BrinkPressStyle())
                }
            } else {
                Text(log.active ? "Listening. Anything that needs you shows up here." : "No capture running.")
                    .font(.lm(.subheadline))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(16)
        .glassEffect(.regular.tint(.black.opacity(0.35)), in: .rect(cornerRadius: 30, style: .continuous))
    }

    private func chip(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title) {
            Haptics.light()
            action()
        }
        .font(.lm(.footnote, .semibold))
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .frame(height: 34)
        .background(Capsule().fill(.white.opacity(0.16)))
        .buttonStyle(BrinkPressStyle())
    }
}
