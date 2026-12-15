import SwiftUI

struct CueSwipe: ViewModifier {
    let item: LiveItem
    let log: LiveLog
    @Binding var openID: String?
    @State private var side: CGFloat = 0
    @State private var translation: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduced
    private let width: CGFloat = 108

    private enum Action: String, CaseIterable {
        case done = "Mark as done", archive = "Archive", up = "Relevant", down = "Irrelevant"
        var icon: String {
            switch self {
            case .done: "checkmark"
            case .archive: "archivebox.fill"
            case .up: "hand.thumbsup.fill"
            case .down: "hand.thumbsdown.fill"
            }
        }
        var color: Color {
            switch self {
            case .done: .green
            case .archive: .indigo
            case .up: .blue
            case .down: .orange
            }
        }
    }

    private func perform(_ action: Action) {
        Haptics.selection()
        withAnimation(reduced ? nil : .snappy) {
            openID = nil
            side = 0
            switch action {
            case .done: log.setDone(item.id)
            case .archive: log.archiveCue(item.id)
            case .up, .down: log.rateCue(item.id, relevant: action == .up)
            }
        }
    }

    private var menu: some View {
        ForEach(Action.allCases, id: \.self) { action in
            Button(action.rawValue, systemImage: action.icon) { perform(action) }
        }
    }

    func body(content: Content) -> some View {
        let base = openID == item.id ? side * width : 0
        let x = max(-width, min(width, base + translation))
        content
            .contextMenu { menu }
            .accessibilityActions { menu }
            .offset(x: x)
            .overlay(alignment: x > 0 ? .leading : .trailing) {
                if x != 0 {
                    HStack(spacing: 8) {
                        ForEach(x > 0 ? [Action.done, .archive] : [.up, .down], id: \.self) { action in
                            Button { perform(action) } label: {
                                Image(systemName: action.icon)
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 46, height: 46)
                                    .background(action.color.gradient, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(action.rawValue)
                        }
                    }
                    .offset(x: x > 0 ? x - width : x + width)
                    .transition(.opacity)
                }
            }
            .clipped()
            .contentShape(Rectangle())
            .gesture(CuePan { pan in
                let dx = pan.translation(in: pan.view).x
                switch pan.state {
                case .began:
                    if openID != item.id { side = 0 }
                    openID = item.id
                    translation = dx
                case .changed:
                    translation = dx
                default:
                    let end = side * width + dx + pan.velocity(in: pan.view).x * 0.08
                    withAnimation(reduced ? nil : .snappy(duration: 0.24)) {
                        translation = 0
                        side = pan.state == .ended && abs(end) > 42 ? (end > 0 ? 1 : -1) : 0
                        openID = side == 0 ? nil : item.id
                    }
                }
            })
    }
}

private struct CuePan: UIGestureRecognizerRepresentable {
    let handle: (UIPanGestureRecognizer) -> Void
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }
    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        handle(recognizer)
    }
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            let v = pan.velocity(in: pan.view)
            return abs(v.x) > abs(v.y) * 1.3
        }
    }
}
