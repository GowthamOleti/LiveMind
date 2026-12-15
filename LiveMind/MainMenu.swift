import SwiftUI

/// The menu on Home's bar. It is MorphingMenu, as given: the button opens out
/// into the list, and each row opens out into its page.
struct MainMenu: View {
    var log: LiveLog
    /// The menu was tapped.
    var onOpen: () -> Void = {}

    @State private var closer = MenuCloser()

    var body: some View {
        MorphingMenu(spacing: 6, padding: 14) {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(LM.ink)
                .frame(width: 32, height: 38)
        } contents: {
            MenuContent {
                MenuRow(symbol: "person.2", title: "People", closer: closer)
            } content: {
                MenuPage { close in PeopleView(onBack: close) }
            }
            MenuContent {
                MenuRow(symbol: "folder", title: "Projects", closer: closer)
            } content: {
                MenuPage { close in ProjectsView(onBack: close) }
            }
            MenuContent {
                MenuRow(symbol: "newspaper", title: "Digest", closer: closer)
            } content: {
                MenuPage { close in
                    DigestsView(days: log.days(Mock.days), onBack: close) { day in
                        // Out of the page, out of the menu, and then Ask.
                        close()
                        after(0.45) { closer.close() }
                        after(0.8) { log.ask = day.askRequest }
                    }
                }
            }
            MenuContent {
                MenuRow(symbol: "chart.bar", title: "My LiveMind", closer: closer)
            } content: {
                MenuPage { close in MyLiveMindView(onBack: close) }
            }
            MenuContent {
                MenuRow(symbol: "gearshape", title: "Settings", closer: closer)
            } content: {
                MenuPage { _ in ProfileSheet(log: log) }
            }
        }
        .buttonBorderShape(.circle)
        .simultaneousGesture(TapGesture().onEnded {
            Haptics.light()
            onOpen()
        })
        .accessibilityLabel("Menu")
    }

    private func after(_ seconds: Double, _ work: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }
}

/// Lets a page close the menu it was opened from. Each row sits inside the
/// menu, so each row knows how to close it.
@Observable private final class MenuCloser {
    @ObservationIgnored var close: () -> Void = {}
}

/// One line of the menu.
private struct MenuRow: View {
    let symbol: String
    let title: String
    var closer: MenuCloser
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .medium))
                .frame(width: 26)
            Text(title)
                .font(.lm(.body, .medium))
            Spacer(minLength: 0)
        }
        .foregroundStyle(LM.ink)
        .frame(width: 168, height: 44, alignment: .leading)
        .onAppear { closer.close = { dismiss() } }
        // The window is told "dark" while the black band is up. The menu is not.
        .preferredColorScheme(.light)
    }
}

/// A page opened from the menu. It hands the page the way back to the menu.
private struct MenuPage<Content: View>: View {
    /// The page starts with a picture under the status bar.
    var overPicture = false
    @ViewBuilder var content: (_ close: @escaping () -> Void) -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        content { dismiss() }
            .tint(LM.ink)
            .environment(\.colorScheme, .light)
            .preferredColorScheme(overPicture ? .dark : .light)
            .onAppear { Haptics.soft() }
    }
}

extension DayDigest {
    /// The day, handed to Ask.
    var askRequest: AskRequest {
        let when = title == "Today" ? "today" : title == "Yesterday" ? "yesterday" : "on \(title)"
        let summaries = memories.reversed().map { $0.live ? "\($0.title) is still going." : "\($0.title): \($0.summary)" }
        return AskRequest(
            question: "What happened \(when)?",
            qa: AskQA(answer: ([headline] + summaries).joined(separator: "\n\n"),
                      steps: ["Reading \(memories.count) memories from \(date)", "Pulling out what mattered", "Checking what's still open"],
                      citations: memories.prefix(3).map {
                          AskCitation(art: $0.art, title: $0.title, when: "\(title == "Today" ? "Today" : weekday), \($0.start)")
                      }))
    }
}
