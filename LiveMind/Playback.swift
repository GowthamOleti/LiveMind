import SwiftUI

/// The recording being played back.
///
/// It lives above the screens, so a recording keeps playing in the strip at the
/// bottom after its page is closed. Playback is simulated in this prototype:
/// the clock advances, and whatever is on screen follows it.
@Observable
final class Playback {
    private(set) var memory: Memory?
    var time: Double = 0
    private(set) var playing = false
    var speed: Double = 1

    @ObservationIgnored private var runner: Task<Void, Never>?

    var duration: Double { max(1, Double(memory?.seconds ?? 1)) }
    var progress: Double { min(1, max(0, time / duration)) }
    var lines: [Memory.Line] { memory?.lines ?? [] }
    /// The line being spoken right now.
    var activeLine: Int? { lines.lastIndex { Double($0.at) <= time } }

    /// A capture rebuilt from the log is a new value each time, so recordings
    /// are matched by what they are, not by id.
    func holds(_ m: Memory) -> Bool { memory?.title == m.title && memory?.start == m.start }

    func load(_ m: Memory) {
        guard !holds(m) else { return }
        pause()
        memory = m
        time = 0
    }

    func play() {
        guard memory != nil, !playing else { return }
        if time >= duration { time = 0 }
        playing = true
        runner = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard let self, self.playing, !Task.isCancelled else { return }
                self.time = min(self.duration, self.time + 0.1 * self.speed)
                if self.time >= self.duration { self.pause() }
            }
        }
    }

    func pause() {
        playing = false
        runner?.cancel()
        runner = nil
    }

    func toggle() { playing ? pause() : play() }
    func seek(to t: Double) { time = min(duration, max(0, t)) }
    func skip(_ by: Double) { seek(to: time + by) }
    func nextSpeed() { speed = speed == 1 ? 1.5 : speed == 1.5 ? 2 : 1 }
    var speedLabel: String { speed == 1 ? "1×" : speed == 1.5 ? "1.5×" : "2×" }

    func close() {
        pause()
        memory = nil
        time = 0
    }

    static func clock(_ t: Double) -> String { LiveLog.time(Int(t.rounded(.down))) }
}
