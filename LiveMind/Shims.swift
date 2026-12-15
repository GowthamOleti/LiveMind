import SwiftUI
// PeelSticker.swift is also in the project exactly as given. Its controller is
// an ObservableObject, which lives in Combine; the file does not import it, so
// it is imported here for the whole app.
@_exported import Combine

// MorphingMenu.swift and PullDownGesture.swift are in the project exactly as
// they were given. They use two names this SDK does not have; these lines point
// those names at what it does have, so the files themselves stay untouched.

/// The builder those files mark their view-building closures with.
typealias ContentBuilder = ViewBuilder

/// MorphingMenu's preview shows its sample's ContentView. Here that is the app.
typealias ContentView = RootView
