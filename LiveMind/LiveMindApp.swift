import SwiftUI
import UIKit

@main
struct LiveMindApp: App {
    init() { Geist.register() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .font(.lm(.body))
        }
    }
}

/// Small haptics helper (trimmed from Brink's HapticManager).
enum Haptics {
    static func light() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func soft() { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    static func medium() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func rigid() { UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.7) }
    static func selection() { UISelectionFeedbackGenerator().selectionChanged() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}

enum Greeting {
    static func headline(for date: Date = .now) -> String {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<12: "Good morning"
        case 12..<17: "Good afternoon"
        case 17..<22: "Good evening"
        default: "Up late"
        }
    }

    static func eyebrow(for date: Date = .now) -> String {
        let day = date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        let mood: String
        switch Calendar.current.component(.weekday, from: date) {
        case 1: mood = "Slow Sunday"
        case 2: mood = "Fresh week"
        case 6: mood = "Almost the weekend"
        case 7: mood = "Weekend mode"
        default: mood = "Midweek"
        }
        return "\(day) · \(mood)"
    }
}
