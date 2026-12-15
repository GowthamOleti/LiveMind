import SwiftUI
import UIKit
import QuartzCore

public enum TideAppearance: String, CaseIterable { case auto, light, dark }

enum TideOutcome {
    case sent
    case failed(String?)
}

public struct TideWords {
    public var review = "Review payment"
    public var to = "To"
    public var lift = "Lift to pay"
    public var letGo = "Let go to pay"
    public var sending = "Sending"
    public var sendingTo = "to"
    public var slow = "Taking longer than usual…"
    public var paidTo = "Paid to"
    public var done = "Done"
    public var retry = "Lift to try again"
    public var failed = "Something went wrong. Nothing was sent."
    public init() {}
}

struct TideRow: Hashable {
    var label: String
    var value: String
}

struct TidePayment {
    var recipient: String
    var currency: String
    var amount: Double
    var note: String
    var rows: [TideRow]

    var firstName: String { recipient.split(separator: " ").first.map(String.init) ?? recipient }
    var initials: String {
        let parts = recipient.split(separator: " ").prefix(2)
        return parts.compactMap { $0.first.map { String($0).uppercased() } }.joined()
    }
    func whole(_ value: Double) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.numberStyle = .decimal
        f.usesGroupingSeparator = true
        f.groupingSeparator = ","
        f.maximumFractionDigits = 0
        f.roundingMode = .down
        return f.string(from: NSNumber(value: value)) ?? String(Int(value))
    }
    var cents: String { String(format: "%02d", Int((amount * 100).rounded()) % 100) }
}

public struct TideTwin {
    public var dark: Color
    public var light: Color
    public init(light: Color, dark: Color) {
        self.light = light
        self.dark = dark
    }
    public init(_ both: Color) {
        self.light = both
        self.dark = both
    }
    init(_ dark: UInt32, _ light: UInt32, _ darkAlpha: Double = 1, _ lightAlpha: Double = 1) {
        self.dark = Color(tideHex: dark, darkAlpha)
        self.light = Color(tideHex: light, lightAlpha)
    }
    func pick(_ isDark: Bool) -> Color { isDark ? dark : light }
}

public struct TideStyle {
    public var ground   = TideTwin(0x000000, 0xF3F3F6)
    public var ink      = TideTwin(0xEEF0F7, 0x15141C)
    public var dim      = TideTwin(0x9E9EA3, 0x8A8A90)
    public var cents    = TideTwin(0xA8ADB4, 0x9A9EA6)
    public var hairline = TideTwin(0xFFFFFF, 0x000000, 0.08, 0.08)
    public var disc     = TideTwin(0xFFFFFF, 0x15141C, 0.06, 0.05)
    public var card     = TideTwin(0x15141C, 0xFFFFFF, 0.45, 0.6)
    public var deep     = TideTwin(0x021553, 0x1B3C8F)
    public var indigo   = TideTwin(0x676BD4, 0x5A5ED0)
    public var cobalt   = TideTwin(0x3466C8, 0x2F62C8)
    public var cyan     = TideTwin(0x12AAEB, 0x0E9BDB)
    public var lavender = TideTwin(0xB3A5F5, 0x9D8CEB)
    public var rim      = TideTwin(0xE6EEF8, 0xFFFFFF)
    public var typing   = TideTwin(0xAFA3FF, 0x7C6CF0)
    public var knobFill  = TideTwin(0xE6EEF0, 0xFFFFFF)
    public var knobGlyph = TideTwin(0x3D3D42, 0x3D3D42)
    public var check     = TideTwin(0xD9C3F7, 0x8C74EC)
    public var checkEnd  = TideTwin(0x5AD8F7, 0x0E9BDB)
    public var error     = TideTwin(0xFF8FA6, 0xD23A5E)

    public var restRise = 0.17
    public var maxRise = 0.5
    public var travel = 0.36
    public var armAt = 0.62
    public var vanish = 0.17
    public var knobSize: CGFloat = 62
    public var knobAboveSafe = 58.0
    public var screenCorner: Double? = nil
    public var glow = 1.0
    public var pools = 1.0
    public var motes = 0.35
    public var flowSpeed = 1.0
    public var speed = 1.0
    public var border = 1.0
    public var borderWidth = 30.0
    public var cometSpeed = 0.75
    public var sinkAngle = 66.0
    public var tilt = 1.0
    public var hold = 1.4
    public var flyTime = 0.85
    public var returnResponse = 0.55, returnDamping = 0.56
    public var checkDraw = 0.65
    public var countUp = 0.9

    public init() {}
}

public enum TideTheme: String, CaseIterable, Identifiable {
    case aurora
    case ember
    case lagoon
    case pearl

    public var id: String { rawValue }
    public var name: String {
        switch self {
        case .aurora: return "Aurora"
        case .ember: return "Ember"
        case .lagoon: return "Lagoon"
        case .pearl: return "Pearl"
        }
    }
}

extension TideStyle {
    public init(theme: TideTheme) {
        self.init()
        apply(theme)
    }

    public mutating func apply(_ theme: TideTheme) {
        switch theme {
        case .aurora:
            deep     = TideTwin(0x021553, 0x1B3C8F)
            indigo   = TideTwin(0x676BD4, 0x5A5ED0)
            cobalt   = TideTwin(0x3466C8, 0x2F62C8)
            cyan     = TideTwin(0x12AAEB, 0x0E9BDB)
            lavender = TideTwin(0xB3A5F5, 0x9D8CEB)
            rim      = TideTwin(0xE6EEF8, 0xFFFFFF)
            typing   = TideTwin(0xAFA3FF, 0x7C6CF0)
            check    = TideTwin(0xD9C3F7, 0x8C74EC)
            checkEnd = TideTwin(0x5AD8F7, 0x0E9BDB)
        case .ember:
            deep     = TideTwin(0x3A0812, 0x5A1020)
            indigo   = TideTwin(0xE0457B, 0xD63A6E)
            cobalt   = TideTwin(0xF0602F, 0xE24E22)
            cyan     = TideTwin(0xFFB23F, 0xEE9414)
            lavender = TideTwin(0xFFB8C6, 0xF08AA0)
            rim      = TideTwin(0xFFF1E6, 0xFFFFFF)
            typing   = TideTwin(0xFF9E7A, 0xE0643A)
            check    = TideTwin(0xFFB8C6, 0xE0457B)
            checkEnd = TideTwin(0xFFC85A, 0xEE9414)
        case .lagoon:
            deep     = TideTwin(0x032B2E, 0x0B4A45)
            indigo   = TideTwin(0x13B3A4, 0x0FA393)
            cobalt   = TideTwin(0x0A8F72, 0x0A8A5E)
            cyan     = TideTwin(0x4FE3D2, 0x1FC4AE)
            lavender = TideTwin(0xB9F4DD, 0x6FD8B2)
            rim      = TideTwin(0xEFFFF9, 0xFFFFFF)
            typing   = TideTwin(0x7CF2D4, 0x10A58E)
            check    = TideTwin(0xB9F4DD, 0x0FA393)
            checkEnd = TideTwin(0x4FE3D2, 0x0A8A5E)
        case .pearl:
            deep     = TideTwin(0x15171D, 0x3A3F4B)
            indigo   = TideTwin(0x8A93A8, 0x6B7385)
            cobalt   = TideTwin(0x596276, 0x4A5263)
            cyan     = TideTwin(0xC5D0E4, 0x96A1B6)
            lavender = TideTwin(0xE6E2F0, 0xB9B4CC)
            rim      = TideTwin(0xFFFFFF, 0xFFFFFF)
            typing   = TideTwin(0xD5DCEA, 0x6B7385)
            check    = TideTwin(0xE6E2F0, 0x8A93A8)
            checkEnd = TideTwin(0xFFFFFF, 0x3A3F4B)
        }
    }

    public static func swatch(_ theme: TideTheme) -> [Color] {
        let s = TideStyle(theme: theme)
        return [s.lavender.dark, s.indigo.dark, s.cyan.dark]
    }
}

extension Color {
    init(tideHex h: UInt32, _ a: Double = 1) {
        self.init(.sRGB, red: Double((h >> 16) & 255) / 255, green: Double((h >> 8) & 255) / 255,
                  blue: Double(h & 255) / 255, opacity: a)
    }
}

nonisolated public struct TideCornerKey: EnvironmentKey { public static let defaultValue: CGFloat = 0 }
extension EnvironmentValues {
    public var tideCorner: CGFloat {
        get { self[TideCornerKey.self] }
        set { self[TideCornerKey.self] = newValue }
    }
}

@MainActor
public enum TideDevice {
    public static let model: String = {
        if let sim = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] { return sim }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
    }()

    static let corners: [String: Double] = {
        var t: [String: Double] = [:]
        func set(_ v: Double, _ ids: [String]) { for id in ids { t[id] = v } }
        func run(_ base: String, _ a: Int, _ b: Int) -> [String] { (a...b).map { "\(base),\($0)" } }
        set(39, ["iPhone10,3", "iPhone10,6", "iPhone11,2", "iPhone11,4", "iPhone11,6", "iPhone12,3", "iPhone12,5"])
        set(41.5, ["iPhone11,8", "iPhone12,1"])
        set(44, ["iPhone13,1", "iPhone14,4"])
        set(47.33, ["iPhone13,2", "iPhone13,3", "iPhone14,2", "iPhone14,5", "iPhone14,7", "iPhone17,5", "iPhone18,5"])
        set(53.33, ["iPhone13,4", "iPhone14,3", "iPhone14,8"])
        set(55, ["iPhone15,2", "iPhone15,3", "iPhone15,4", "iPhone15,5", "iPhone16,1", "iPhone16,2", "iPhone17,3", "iPhone17,4"])
        set(59, ["iPhone19,4"])
        set(62, ["iPhone17,1", "iPhone17,2", "iPhone18,1", "iPhone18,2", "iPhone18,3", "iPhone18,4",
                 "iPhone19,2", "iPhone19,3", "iPhone19,7"])
        set(18, run("iPad8", 1, 12) + ["iPad13,1", "iPad13,2"] + run("iPad13", 4, 11) + ["iPad13,16", "iPad13,17"]
                + run("iPad14", 3, 6) + run("iPad14", 8, 11) + run("iPad15", 3, 6) + run("iPad16", 8, 11))
        set(21.5, ["iPad14,1", "iPad14,2", "iPad16,1", "iPad16,2"])
        set(25, ["iPad13,18", "iPad13,19", "iPad15,7", "iPad15,8"])
        set(30, run("iPad16", 3, 6) + run("iPad17", 1, 4))
        return t
    }()

    public static func screenCorner(size: CGSize, bottomInset: CGFloat) -> Double {
        if let v = corners[model] { return v }
        if bottomInset < 1 { return 0 }
        if UIDevice.current.userInterfaceIdiom == .pad { return 30 }
        switch min(size.width, size.height) {
        case ..<381: return 44
        case ..<392: return 47.33
        case ..<400: return 55
        case 427..<429: return 53.33
        case 429..<432: return 55
        default: return 62
        }
    }
}

struct TideSpring {
    var value: Double
    var velocity = 0.0
    var target: Double
    var response: Double
    var damping: Double
    init(_ v: Double, response: Double = 0.4, damping: Double = 0.8) {
        value = v; target = v; self.response = response; self.damping = damping
    }
    mutating func go(_ to: Double, response r: Double? = nil, damping d: Double? = nil) {
        target = to
        if let r { response = r }
        if let d { damping = d }
    }
    mutating func step(_ dt: Double) {
        let w = 2 * Double.pi / max(response, 0.01)
        velocity += (-w * w * (value - target) - 2 * damping * w * velocity) * dt
        value += velocity * dt
    }
}

@MainActor
private final class TideLinkProxy: NSObject {
    weak var engine: TideEngine?
    init(_ e: TideEngine) { engine = e }
    @objc func tick(_ link: CADisplayLink) { engine?.tick(link.targetTimestamp) }
}

@MainActor
@Observable
final class TideEngine {
    enum Phase { case idle, dragging, sending, success, done }

    var phase: Phase = .idle
    var t = 0.0
    var flow = 0.0
    var size = CGSize(width: 402, height: 874)

    var rise = TideSpring(0.17, response: 0.35, damping: 0.8)
    var pull = TideSpring(0.3, response: 0.3, damping: 0.85)
    var sink = TideSpring(0, response: 0.7, damping: 1)
    var part = TideSpring(0, response: 0.6, damping: 1)
    var lift = TideSpring(0, response: 0.55, damping: 0.56)
    var knobX = TideSpring(201, response: 0.3, damping: 0.8)
    var knob = TideSpring(1, response: 0.35, damping: 0.7)
    var confirm = TideSpring(1, response: 0.3, damping: 1)
    var status = TideSpring(0, response: 0.4, damping: 1)
    var success = TideSpring(0, response: 0.5, damping: 1)
    var done = TideSpring(0, response: 0.45, damping: 0.85)
    var armK = TideSpring(0, response: 0.22, damping: 1)
    var errorK = TideSpring(0, response: 0.35, damping: 1)
    var climb = TideSpring(0.2, response: 0.5, damping: 0.85)
    var borderK = TideSpring(0.6, response: 0.6, damping: 1)
    var comet = TideSpring(0, response: 0.5, damping: 1)
    var tilt = TideSpring(0, response: 0.3, damping: 0.8)
    var check = 0.0
    var flash = 0.0
    var fly = -1.0
    var sendT = 0.0
    var successT = -1.0
    var armed = false
    var errorText: String?
    var slow = false
    var paidAt = Date()

    @ObservationIgnored var style = TideStyle()
    @ObservationIgnored var perform: (() async throws -> Void)?
    @ObservationIgnored private var outcome: TideOutcome?
    @ObservationIgnored private var sendID = 0
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var last: CFTimeInterval = 0
    @ObservationIgnored private var phaseAt = 0.0
    @ObservationIgnored private var flyAt: Double?
    @ObservationIgnored private var flashed = false
    @ObservationIgnored private var checkAt: Double?
    @ObservationIgnored private let soft = UIImpactFeedbackGenerator(style: .soft)
    @ObservationIgnored private let firm = UIImpactFeedbackGenerator(style: .medium)
    @ObservationIgnored private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    @ObservationIgnored private let note = UINotificationFeedbackGenerator()

    var H: Double { size.height }
    var W: Double { size.width }
    var travelPx: Double { style.travel * H }
    var progress: Double { max(0, lift.value) / max(travelPx, 1) }
    var vanishPoint: CGPoint { CGPoint(x: W / 2, y: H * style.vanish) }
    var knobRest = 92.0
    var knobFromBottom: Double {
        knobRest + lift.value + (phase == .idle ? 2.4 * sin(t * 1.6) : 0)
    }
    var knobPoint: CGPoint { CGPoint(x: knobX.value, y: H - knobFromBottom) }

    func start() {
        guard link == nil else { return }
        rise = TideSpring(style.restRise, response: 0.35, damping: 0.8)
        knobX = TideSpring(W / 2, response: 0.3, damping: 0.8)
        climb = TideSpring(restClimb(rise: style.restRise, progress: 0), response: 0.5, damping: 0.85)
        let l = CADisplayLink(target: TideLinkProxy(self), selector: #selector(TideLinkProxy.tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common)
        link = l
    }

    func stop() { link?.invalidate(); link = nil; last = 0 }

    private func restClimb(rise: Double, progress: Double) -> Double {
        (W / 2 + rise * H * 0.8 + 50 * progress) / max(W + H, 1)
    }

    func tick(_ ts: CFTimeInterval) {
        let dt = (last == 0 ? 1.0 / 60 : min(1.0 / 20, max(0, ts - last))) * style.speed
        last = ts

        var RI = rise, PU = pull, SK = sink, PA = part, F = lift, X = knobX, K = knob, C = confirm, S = status
        var U = success, D = done, A = armK, R = errorK, B = climb, BK = borderK, CM = comet, TL = tilt

        if phase == .idle || phase == .dragging {
            let p = phase == .dragging ? min(progress, 1.1) : 0
            RI.target = style.restRise + (style.maxRise - style.restRise) * min(p, 1)
            PU.target = 0.3 + 0.7 * min(p, 1)
            B.target = restClimb(rise: RI.value, progress: p)
            TL.target = p
        }
        if phase == .sending && sendT > 0.55 { CM.target = 1 }

        var rem = dt
        let h = 1.0 / 240
        while rem > 1e-6 {
            let s = min(h, rem)
            RI.step(s); PU.step(s); SK.step(s); PA.step(s); X.step(s); K.step(s); C.step(s); S.step(s)
            U.step(s); D.step(s); A.step(s); R.step(s); B.step(s); BK.step(s); CM.step(s); TL.step(s)
            if phase != .dragging { F.step(s) }
            rem -= s
        }

        t += dt
        flow += dt * style.flowSpeed * (1 + 1.2 * PU.value)
        flash *= exp(-dt / 0.32)
        rise = RI; pull = PU; sink = SK; part = PA; lift = F; knobX = X; knob = K; confirm = C; status = S
        success = U; done = D; armK = A; errorK = R; climb = B; borderK = BK; comet = CM; tilt = TL

        if let fa = flyAt {
            let f = min(1, max(0, (t - fa - 0.08) / style.flyTime))
            fly = f
            if f >= 1 && !flashed { flashed = true; flash = 1; rigid.impactOccurred(intensity: 0.8) }
        }

        switch phase {
        case .sending:
            sendT = t - phaseAt
            if sendT > style.hold {
                switch outcome {
                case .sent?: arrive()
                case .failed(let why)?: fail(why)
                case nil: if sendT > style.hold + 2.5 { slow = true }
                }
            }
        case .success:
            successT = t - phaseAt
            if successT > 0.95 { phase = .done; done.go(1) }
        case .done:
            successT = t - phaseAt
        default: break
        }
        if let c = checkAt { check = min(1, max(0, (t - c) / style.checkDraw)) }
    }

    func drag(_ tr: CGSize) {
        guard phase == .idle || phase == .dragging else { return }
        if phase == .idle { phase = .dragging; soft.prepare(); errorK.go(0) }
        let raw = max(0, -tr.height)
        let lifted = raw <= travelPx ? raw : travelPx + (raw - travelPx) * 0.28
        lift.value = lifted; lift.target = lifted; lift.velocity = 0
        knobX.go(W / 2 + max(-50, min(50, tr.width * 0.35)))
        let nowArmed = lifted / max(travelPx, 1) >= style.armAt
        if nowArmed != armed {
            armed = nowArmed
            armK.go(armed ? 1 : 0)
            soft.impactOccurred(intensity: armed ? 0.9 : 0.45)
        }
    }

    func release(_ tr: CGSize, velocity: CGSize) {
        guard phase == .idle || phase == .dragging else { return }
        knobX.go(W / 2)
        let flick = -velocity.height > 1100 && progress > style.armAt * 0.55
        if armed || flick { send(); return }
        phase = .idle
        lift.go(0, response: style.returnResponse, damping: style.returnDamping)
        lift.velocity = abs(tr.height) < 4 ? 300 : 0
        armed = false
        armK.go(0)
    }

    func send() {
        guard phase == .idle || phase == .dragging else { return }
        phase = .sending
        phaseAt = t
        sendT = 0
        armed = false
        armK.go(0)
        errorK.go(0)
        let toVanish = (H - Double(vanishPoint.y)) - knobRest
        lift.go(toVanish, response: 0.5, damping: 1)
        lift.velocity = -260
        knob.go(0, response: 0.55, damping: 1)
        sink.go(1, response: 0.75, damping: 1)
        part.go(1, response: 0.6, damping: 1)
        pull.go(0, response: 0.4, damping: 1)
        climb.go(1.0, response: 0.62, damping: 0.92)
        borderK.go(0.45, response: 0.6, damping: 1)
        confirm.go(0, response: 0.32, damping: 1)
        status.go(1, response: 0.45, damping: 1)
        tilt.go(2.4, response: 0.55, damping: 1)
        slow = false
        flyAt = t
        fly = 0
        flashed = false
        firm.impactOccurred()
        outcome = nil
        sendID += 1
        let id = sendID
        let perform = self.perform
        Task { @MainActor in
            let result: TideOutcome
            do {
                if let perform { try await perform() } else { try await Task.sleep(for: .seconds(1.2)) }
                result = .sent
            } catch {
                result = .failed((error as? LocalizedError)?.errorDescription)
            }
            if id == self.sendID { self.outcome = result }
        }
    }

    func cancelDrag() {
        guard phase == .dragging else { return }
        phase = .idle
        knobX.go(W / 2)
        lift.go(0, response: style.returnResponse, damping: style.returnDamping)
        armed = false
        armK.go(0)
    }

    private func arrive() {
        phase = .success
        phaseAt = t
        successT = 0
        status.go(0, response: 0.22)
        success.go(1, response: 0.5, damping: 1)
        comet.go(0, response: 0.35, damping: 1)
        borderK.value = max(borderK.value, 1.55)
        borderK.go(1, response: 0.8, damping: 0.55)
        checkAt = t + 0.1
        paidAt = Date()
        note.notificationOccurred(.success)
    }

    private func comeBack() {
        sink.go(0, response: 0.75, damping: 0.85)
        part.go(0, response: 0.7, damping: 1)
        confirm.go(1, response: 0.5, damping: 1)
        tilt.go(0, response: 0.55, damping: 0.85)
        comet.go(0, response: 0.35, damping: 1)
        borderK.go(0.6, response: 0.8, damping: 1)
        climb.response = 0.9; climb.damping = 0.9
        flyAt = nil
        fly = -1
        knob.value = 0
        knob.go(1, response: 0.5, damping: 0.62)
        lift = TideSpring(-46, response: 0.6, damping: 0.6)
        lift.go(0)
    }

    private func fail(_ why: String?) {
        phase = .idle
        slow = false
        errorText = why
        errorK.go(1)
        status.go(0, response: 0.25)
        comeBack()
        note.notificationOccurred(.error)
    }

    func reset() {
        guard phase == .done else { return }
        phase = .idle
        successT = -1
        done.go(0)
        success.go(0, response: 0.3)
        checkAt = nil
        check = 0
        comeBack()
    }
}

public struct TideSend: View {
    let payment: TidePayment
    let style: TideStyle
    let appearance: TideAppearance
    let words: TideWords
    let onPay: (() async throws -> Void)?

    @State private var engine = TideEngine()
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase

    public init(
        to recipient: String = "Marco Bellini",
        amount: Double = 680,
        currency: String = "€",
        note: String = "Rent · November",
        details: KeyValuePairs<String, String> = ["From": "Everyday ·· 4821", "Arrives": "In seconds", "Reference": "RENT-NOV"],
        theme: TideTheme = .aurora,
        appearance: TideAppearance = .auto,
        words: TideWords = TideWords(),
        style: TideStyle? = nil,
        onPay: (() async throws -> Void)? = nil
    ) {
        self.payment = TidePayment(recipient: recipient, currency: currency, amount: amount, note: note,
                                   rows: details.map { TideRow(label: $0.key, value: $0.value) })
        self.style = style ?? TideStyle(theme: theme)
        self.appearance = appearance
        self.words = words
        self.onPay = onPay
    }

    private var isDark: Bool { appearance == .auto ? scheme == .dark : appearance == .dark }

    public var body: some View {
        GeometryReader { geo in
            let ins = geo.safeAreaInsets
            let full = CGSize(width: geo.size.width + ins.leading + ins.trailing,
                              height: geo.size.height + ins.top + ins.bottom)
            TideScene(engine: engine, payment: payment, style: style, words: words, dark: isDark, size: full, insets: ins)
                .frame(width: full.width, height: full.height)
                .position(x: full.width / 2 - ins.leading, y: full.height / 2 - ins.top)
                .onAppear {
                    engine.style = style
                    engine.perform = onPay
                    engine.size = full
                    engine.start()
                }
                .onChange(of: full) { _, new in engine.size = new }
        }
        .onDisappear { engine.stop() }
        .onChange(of: scenePhase) { _, now in if now != .active { engine.cancelDrag() } }
    }
}

struct TideScene: View {
    let engine: TideEngine
    let payment: TidePayment
    let style: TideStyle
    let words: TideWords
    let dark: Bool
    let size: CGSize
    let insets: EdgeInsets
    @Environment(\.tideCorner) private var corner
    @Environment(\.dynamicTypeSize) private var typeSize
    @GestureState private var touching = false
    @State private var amountFrame: CGRect = .zero
    @State private var cardFrame: CGRect = .zero

    private var W: CGFloat { size.width }
    private var H: CGFloat { size.height }
    private var ink: Color { style.ink.pick(dark) }
    private var dim: Color { style.dim.pick(dark) }
    private var lav: Color { style.lavender.pick(dark) }

    private var wide: Bool { W > H * 1.15 }
    private var unit: CGFloat {
        wide ? max(0.75, min(1.2, min(W / 874, H / 402))) : max(0.82, min(1.2, min(W / 402, H / 874)))
    }
    private var typeScale: CGFloat {
        let ui = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(typeSize))
        return max(0.85, min(1.3, UIFontMetrics(forTextStyle: .body).scaledValue(for: 17, compatibleWith: ui) / 17))
    }
    private var fs: CGFloat { unit * typeScale }
    private var ks: CGFloat { style.knobSize * unit }
    private var contentW: CGFloat { wide ? min(W - 2 * max(insets.leading, insets.trailing, 24), 780 * unit) : min(W, 470 * unit) }
    private var knobRestPx: Double { Double(max(insets.bottom, 16) + CGFloat(style.knobAboveSafe) * unit) }
    private var rimCorner: Double {
        if let c = style.screenCorner { return c }
        let screen = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.size ?? size
        let fills = abs(screen.width - W) < 2 && abs(screen.height - H) < 2
        return fills ? TideDevice.screenCorner(size: size, bottomInset: insets.bottom) : 0
    }
    private var cyan: Color { style.cyan.pick(dark) }

    var body: some View {
        let e = engine
        let sk = e.sink.value
        ZStack(alignment: .topLeading) {
            style.ground.pick(dark)

            Rectangle()
                .colorEffect(glowShader(e))
                .opacity(1 - smooth(clamp01((sk - 0.35) / 0.65)))
                .allowsHitTesting(false)

            contentLayer(e)
                .frame(width: W, height: H)
                .allowsHitTesting(false)

            Rectangle()
                .colorEffect(borderShader(e))
                .blendMode(dark ? .plusLighter : .normal)
                .allowsHitTesting(false)

            cardRim(e)
            beacon(e)
            amountToken(e)
            flashView(e)
            knobView(e)
            doneButton(e)
            touchLayer(e)
        }
        .frame(width: W, height: H)
        .coordinateSpace(name: "tide")
        .onAppear { engine.knobRest = knobRestPx }
        .onChange(of: knobRestPx) { _, v in engine.knobRest = v }
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
    }

    private func glowShader(_ e: TideEngine) -> Shader {
        let args: [Shader.Argument] = [
            .float2(size), .float(e.t), .float(e.flow),
            .float(e.rise.value), .float2(e.knobPoint), .float(clamp01(e.pull.value)), .float(clamp01(e.part.value)), .float(W / 2),
            .float(style.glow), .float(style.pools), .float(style.motes),
            .float(style.sinkAngle * .pi / 180 * clamp01(e.sink.value)),
            .color(style.deep.pick(dark)), .color(style.indigo.pick(dark)), .color(style.cobalt.pick(dark)),
            .color(style.cyan.pick(dark)), .color(style.lavender.pick(dark)), .color(style.rim.pick(dark)),
        ]
        return Shader(function: ShaderFunction(library: .default, name: "tideGlow"), arguments: args)
    }

    private func borderShader(_ e: TideEngine) -> Shader {
        let head = min(1, abs(e.climb.velocity) * 1.4)
        let args: [Shader.Argument] = [
            .float2(size), .float(e.t), .float(rimCorner), .float(e.climb.value),
            .float(style.borderWidth * Double(unit)), .float(style.border * max(0, e.borderK.value)), .float(head),
            .float(style.border * clamp01(e.comet.value)), .float(style.cometSpeed),
            .color(style.cyan.pick(dark)), .color(style.lavender.pick(dark)), .color(style.indigo.pick(dark)),
            .color(style.rim.pick(dark)),
        ]
        return Shader(function: ShaderFunction(library: .default, name: "tideBorder"), arguments: args)
    }

    private var restKnobY: CGFloat { H - CGFloat(engine.knobRest) }

    @ViewBuilder
    private func contentLayer(_ e: TideEngine) -> some View {
        let confirm = clamp01(e.confirm.value) * (1 - clamp01(e.success.value))
        let lean = e.tilt.value * style.tilt
        ZStack(alignment: .topLeading) {
            confirmContent(e)
                .rotation3DEffect(.degrees(7 * lean), axis: (x: 1, y: 0, z: 0), anchor: .center, perspective: 0.55)
                .scaleEffect(1 - 0.035 * lean)
                .opacity(confirm)
            hints(e)
                .opacity(confirm)
            statusContent(e)
                .position(x: W / 2, y: H * 0.42)
                .opacity(clamp01(e.status.value))
            successContent(e)
                .position(x: W / 2, y: H * 0.36)
                .opacity(clamp01(e.success.value) * (1 - clamp01(e.status.value)))
        }
        .frame(width: W, height: H, alignment: .topLeading)
    }

    private var title: some View {
        Text(words.review)
            .font(.system(size: 13 * fs, weight: .medium))
            .foregroundStyle(dim)
    }

    private func heading(_ e: TideEngine) -> some View {
        VStack(spacing: 0) {
            Text(payment.initials)
                .font(.system(size: 17 * fs, weight: .semibold))
                .tracking(0.4)
                .foregroundStyle(ink)
                .frame(width: 56 * unit, height: 56 * unit)
                .background(Circle().fill(style.disc.pick(dark)))
                .overlay(
                    Circle().strokeBorder(
                        LinearGradient(colors: [lav.opacity(0.55), style.hairline.pick(dark), cyan.opacity(0.35)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                )

            HStack(spacing: 4) {
                Text(words.to).foregroundStyle(dim)
                Text(payment.recipient).foregroundStyle(ink).fontWeight(.medium)
            }
            .font(.system(size: 14 * fs))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.top, 14 * unit)

            amount(size: 56, wholeText: payment.currency + payment.whole(payment.amount))
                .opacity(e.fly >= 0 ? 0 : 1)
                .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named("tide")) }) { amountFrame = $0 }
                .padding(.top, 6 * unit)

            Text(payment.note)
                .font(.system(size: 14 * fs))
                .foregroundStyle(dim)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.top, 4 * unit)
        }
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(payment.rows.enumerated()), id: \.offset) { i, row in
                HStack {
                    Text(row.label).foregroundStyle(dim)
                    Spacer()
                    Text(row.value).foregroundStyle(ink).fontWeight(.medium).lineLimit(1).minimumScaleFactor(0.7)
                }
                .font(.system(size: 14 * fs))
                .padding(.vertical, 13 * unit)
                if i < payment.rows.count - 1 {
                    Rectangle().fill(style.hairline.pick(dark)).frame(height: 1)
                }
            }
        }
        .padding(.horizontal, 18 * unit)
        .padding(.vertical, 4 * unit)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, dark ? .dark : .light)
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(style.card.pick(dark)))
        }
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(style.hairline.pick(dark), lineWidth: 1))
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named("tide")) }) { cardFrame = $0 }
        .opacity(payment.rows.isEmpty ? 0 : 1)
    }

    @ViewBuilder
    private func confirmContent(_ e: TideEngine) -> some View {
        if wide {
            VStack(spacing: 0) {
                title.padding(.top, 10 * unit)
                Spacer(minLength: 0)
                HStack(alignment: .center, spacing: 36 * unit) {
                    heading(e).frame(maxWidth: .infinity)
                    detailsCard.frame(width: min(360 * unit, contentW * 0.48))
                }
                .frame(width: contentW)
                Spacer(minLength: 0)
                Color.clear.frame(height: max(0, H - restKnobY + ks / 2 + 40 * unit - insets.bottom))
            }
            .frame(width: W, height: H - insets.top - insets.bottom)
            .offset(y: insets.top)
        } else {
            VStack(spacing: 0) {
                title.padding(.top, 14 * unit)
                Spacer().frame(height: H * 0.07)
                heading(e)
                Spacer().frame(height: H * 0.05)
                detailsCard.padding(.horizontal, 20 * unit)
                Spacer(minLength: 0)
            }
            .frame(width: contentW)
            .frame(width: W, height: H - insets.top - insets.bottom, alignment: .top)
            .offset(y: insets.top)
        }
    }

    private func hints(_ e: TideEngine) -> some View {
        let p = e.progress
        let err = clamp01(e.errorK.value)
        let sweep = (e.t.truncatingRemainder(dividingBy: 2.8)) / 2.8
        let hint = err > 0.01 ? words.retry : words.lift
        return ZStack {
            Text(hint)
                .foregroundStyle(ink.opacity(dark ? 0.62 : 0.55))
                .overlay {
                    Text(hint)
                        .foregroundStyle(ink)
                        .mask {
                            LinearGradient(colors: [.clear, .white, .clear], startPoint: .leading, endPoint: .trailing)
                                .frame(width: 46)
                                .offset(x: CGFloat(sweep) * 220 - 110)
                        }
                }
                .opacity(max(0, 1 - p * 4) * (1 - e.armK.value))
            Text(words.letGo)
                .foregroundStyle(ink)
                .opacity(e.armK.value)
                .offset(y: -CGFloat(e.lift.value) * 0.25)
            Text(e.errorText ?? words.failed)
                .font(.system(size: 14 * fs, weight: .medium))
                .foregroundStyle(style.error.pick(dark))
                .multilineTextAlignment(.center)
                .frame(width: min(W - 80, contentW - 40))
                .offset(y: -30 - 6 * (1 - err))
                .opacity(err)
        }
        .font(.system(size: 14 * fs, weight: .medium))
        .position(x: W / 2, y: restKnobY - ks / 2 - 24 * unit)
    }

    private func amount(size: CGFloat, wholeText: String, wholeInk: Color? = nil, centsInk: Color? = nil) -> some View {
        let whole = Text(wholeText).foregroundStyle(wholeInk ?? ink)
        let cents = Text("." + payment.cents).foregroundStyle(centsInk ?? style.cents.pick(dark))
        return Text("\(whole)\(cents)")
            .font(.system(size: size * fs, weight: .semibold))
            .tracking(-size * fs * 0.028)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .frame(maxWidth: wide ? contentW * 0.48 : contentW - 48 * unit)
    }

    private func statusContent(_ e: TideEngine) -> some View {
        VStack(spacing: 6 * unit) {
            Text("\(words.sending) \(payment.currency)\(payment.whole(payment.amount)) \(words.sendingTo) \(payment.firstName)")
                .font(.system(size: 19 * fs, weight: .semibold))
                .foregroundStyle(ink)
                .textRenderer(TideStagger(time: e.sendT - 0.42, tint: style.typing.pick(dark)))
            Text(engine.slow ? words.slow : payment.note)
                .font(.system(size: 14 * fs, weight: .medium))
                .foregroundStyle(dim)
                .textRenderer(TideStagger(time: e.sendT - 0.75))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: contentW - 40 * unit)
    }

    private func successContent(_ e: TideEngine) -> some View {
        let k = e.successT < 0 ? 0 : easeOut(min(1, e.successT / style.countUp))
        let stamp = e.paidAt.formatted(.dateTime.day().month(.abbreviated).year()) + " · "
            + e.paidAt.formatted(date: .omitted, time: .shortened)
        return VStack(spacing: 0) {
            TideCheck()
                .trim(from: 0, to: easeOut(e.check))
                .stroke(checkColor(e.check), style: StrokeStyle(lineWidth: 5.5 * unit, lineCap: .round, lineJoin: .round))
                .frame(width: 46 * unit, height: 38 * unit)
                .shadow(color: checkColor(e.check).opacity(dark ? 0.75 : 0.35), radius: 12)
                .frame(height: 50 * unit)
            amount(size: 46, wholeText: payment.currency + payment.whole(payment.amount * k))
                .padding(.top, 18 * unit)
            HStack(spacing: 4) {
                Text(words.paidTo).foregroundStyle(dim)
                Text(payment.recipient).foregroundStyle(ink).fontWeight(.medium)
            }
            .font(.system(size: 14 * fs))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.top, 8 * unit)
            .opacity(clamp01((e.successT - 0.3) / 0.4))
            Text(stamp)
                .font(.system(size: 13 * fs))
                .foregroundStyle(dim)
                .textRenderer(TideStagger(time: e.successT - 0.5))
                .padding(.top, 4 * unit)
        }
    }

    private func checkColor(_ k: Double) -> Color {
        let a = UIColor(style.check.pick(dark)), b = UIColor(style.checkEnd.pick(dark))
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let m = CGFloat(smooth(max(0, min(1, (k - 0.55) / 0.45))))
        return Color(.sRGB, red: r1 + (r2 - r1) * m, green: g1 + (g2 - g1) * m, blue: b1 + (b2 - b1) * m, opacity: 1)
    }

    private func cardRim(_ e: TideEngine) -> some View {
        let glowTop = H - CGFloat(e.rise.value) * H * 1.05
        let near = clamp01(1 - Double((glowTop - cardFrame.maxY) / 210))
        let k = near * clamp01(e.confirm.value) * (1 - clamp01(e.sink.value))
        return RoundedRectangle(cornerRadius: 22, style: .continuous)
            .strokeBorder(
                LinearGradient(stops: [
                    .init(color: .clear, location: 0),
                    .init(color: lav.opacity(0.25 * k), location: 0.45),
                    .init(color: style.rim.pick(dark).opacity(0.9 * k), location: 1),
                ], startPoint: .top, endPoint: .bottom),
                lineWidth: 1.2)
            .shadow(color: lav.opacity(0.55 * k), radius: 10, y: 4)
            .frame(width: max(cardFrame.width, 1), height: max(cardFrame.height, 1))
            .rotation3DEffect(.degrees(7 * e.tilt.value * style.tilt), axis: (x: 1, y: 0, z: 0),
                              anchor: UnitPoint(x: 0.5, y: (H / 2 - cardFrame.minY) / max(cardFrame.height, 1)),
                              perspective: 0.55)
            .position(x: cardFrame.midX, y: cardFrame.midY)
            .opacity(cardFrame == .zero ? 0 : 1)
            .allowsHitTesting(false)
    }

    private func beacon(_ e: TideEngine) -> some View {
        let k = clamp01(e.comet.value)
        return Circle()
            .fill(RadialGradient(colors: [lav.opacity(0.55), cyan.opacity(0.16), cyan.opacity(0)],
                                 center: .center, startRadius: 0, endRadius: 70))
            .frame(width: 140, height: 140)
            .scaleEffect(1 + 0.09 * sin(e.t * 3.1))
            .opacity(k * 0.85)
            .blendMode(dark ? .plusLighter : .normal)
            .position(e.vanishPoint)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private func amountToken(_ e: TideEngine) -> some View {
        if e.fly >= 0 && e.fly < 1 && amountFrame != .zero {
            let f = e.fly
            let ease = f * f * (3 - 2 * f)
            let vp = e.vanishPoint
            let x = amountFrame.midX + (vp.x - amountFrame.midX) * ease
            let y = amountFrame.midY + (vp.y - amountFrame.midY) * ease - sin(f * .pi) * 24
            amount(size: 56, wholeText: payment.currency + payment.whole(payment.amount),
                   wholeInk: dark ? .white : ink, centsInk: (dark ? Color.white : ink).opacity(0.55))
                .shadow(color: lav.opacity(0.9), radius: 16)
                .shadow(color: cyan.opacity(0.5), radius: 30)
                .scaleEffect(1 / (1 + 9 * ease))
                .blur(radius: 2.2 * ease)
                .opacity(1 - smooth(clamp01((f - 0.72) / 0.28)))
                .position(x: x, y: y)
                .allowsHitTesting(false)
        }
    }

    private func flashView(_ e: TideEngine) -> some View {
        let f = e.flash
        return Circle()
            .fill(RadialGradient(colors: [.white.opacity(0.9), lav.opacity(0.45), lav.opacity(0)], center: .center, startRadius: 0, endRadius: 55))
            .frame(width: 110, height: 110)
            .scaleEffect(0.3 + 1.2 * (1 - f))
            .opacity(f * 0.8)
            .blendMode(dark ? .plusLighter : .normal)
            .position(e.vanishPoint)
            .allowsHitTesting(false)
    }

    private func knobView(_ e: TideEngine) -> some View {
        let ks = self.ks
        let orb = clamp01(1 - e.knob.value)
        let fill = style.knobFill.pick(dark)
        let leaving = e.phase == .sending || e.phase == .success || e.phase == .done
        return ZStack {
            ZStack {
                Circle().fill(RadialGradient(colors: [fill, fill, fill.mix(with: lav, by: 0.28)],
                                             center: UnitPoint(x: 0.42, y: 0.36), startRadius: 2, endRadius: ks * 0.62))
                Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.15), lav.opacity(0.6)],
                                                     startPoint: .top, endPoint: .bottom), lineWidth: 1)
                Ellipse()
                    .fill(Color.white.opacity(0.85))
                    .frame(width: ks * 0.42, height: ks * 0.18)
                    .blur(radius: 2.5)
                    .offset(x: -ks * 0.1, y: -ks * 0.27)
                Image(systemName: "arrow.up")
                    .font(.system(size: 21 * unit, weight: .semibold))
                    .foregroundStyle(style.knobGlyph.pick(dark))
                    .offset(y: -2 * sin(e.t * 2.4) * (1 - min(1, e.progress)))
                    .scaleEffect(1 + 0.12 * e.armK.value)
                    .opacity(max(0, 1 - orb * 1.8))
            }
            .frame(width: ks, height: ks)
            .opacity(1 - smooth(clamp01(orb * 1.6)))
        }
        .overlay {
            Circle()
                .fill(RadialGradient(colors: [.white, lav.opacity(0.8), lav.opacity(0)],
                                     center: .center, startRadius: 0, endRadius: ks * 0.7))
                .frame(width: ks * 1.4, height: ks * 1.4)
                .opacity(smooth(clamp01(orb * 1.4)))
        }
        .frame(width: ks, height: ks)
        .shadow(color: lav.opacity((dark ? 0.28 : 0.2) + 0.35 * e.armK.value + 0.4 * orb), radius: 12 + 10 * e.armK.value + 24 * orb)
        .shadow(color: Color.black.opacity(dark ? 0 : 0.12 * (1 - orb)), radius: 8, y: 6)
        .scaleEffect(leaving ? 1 - 0.75 * orb : 0.55 + 0.45 * e.knob.value)
        .opacity(leaving ? 1 - smooth(clamp01((orb - 0.82) / 0.18)) : 1)
        .blendMode(dark && leaving ? .plusLighter : .normal)
        .position(e.knobPoint)
        .allowsHitTesting(false)
    }

    private func doneButton(_ e: TideEngine) -> some View {
        Button {
            engine.reset()
        } label: {
            Text(words.done)
                .font(.system(size: 15 * fs, weight: .semibold))
                .foregroundStyle(style.knobGlyph.pick(dark))
                .padding(.horizontal, 26)
                .padding(.vertical, 11)
                .background(Capsule().fill(style.knobFill.pick(dark)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.6), lineWidth: 1))
                .shadow(color: lav.opacity(dark ? 0.35 : 0.2), radius: 12)
        }
        .buttonStyle(.plain)
        .scaleEffect(0.9 + 0.1 * e.done.value)
        .opacity(e.done.value)
        .position(x: W / 2, y: H * 0.36 + 150 * fs)
        .allowsHitTesting(e.phase == .done)
    }

    private func touchLayer(_ e: TideEngine) -> some View {
        Color.clear
            .frame(width: 130 * unit, height: 120 * unit)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($touching) { _, state, _ in state = true }
                    .onChanged { engine.drag($0.translation) }
                    .onEnded { engine.release($0.translation, velocity: $0.velocity) }
            )
            .onChange(of: touching) { _, now in
                if !now { DispatchQueue.main.async { engine.cancelDrag() } }
            }
            .position(x: W / 2, y: restKnobY - 4)
            .allowsHitTesting(e.phase == .idle || e.phase == .dragging)
            .accessibilityElement()
            .accessibilityLabel("\(words.lift), \(payment.currency)\(payment.whole(payment.amount)) \(words.sendingTo) \(payment.recipient)")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { engine.send() }
    }
}

nonisolated struct TideStagger: TextRenderer {
    var time: Double
    var tint: Color? = nil
    var step = 0.026
    var duration = 0.42

    var animatableData: Double {
        get { time }
        set { time = newValue }
    }

    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        var i = 0
        for line in layout {
            for run in line {
                for glyph in run {
                    let k = max(0, min(1, (time - Double(i) * step) / duration))
                    let e = 1 - pow(1 - k, 3)
                    var c = ctx
                    c.opacity = e
                    c.translateBy(x: 0, y: (1 - e) * 8)
                    if e < 1 { c.addFilter(.blur(radius: (1 - e) * 5)) }
                    if let tint {
                        let settle = max(0, min(1, (time - Double(i) * step - duration) / 0.5))
                        c.addFilter(.colorMultiply(tint.mix(with: .white, by: settle)))
                    }
                    c.draw(glyph)
                    i += 1
                }
            }
        }
    }
}

nonisolated struct TideCheck: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + r.width * 0.04, y: r.minY + r.height * 0.55))
        p.addQuadCurve(to: CGPoint(x: r.minX + r.width * 0.37, y: r.minY + r.height * 0.93),
                       control: CGPoint(x: r.minX + r.width * 0.22, y: r.minY + r.height * 0.70))
        p.addQuadCurve(to: CGPoint(x: r.minX + r.width * 0.97, y: r.minY + r.height * 0.06),
                       control: CGPoint(x: r.minX + r.width * 0.60, y: r.minY + r.height * 0.42))
        return p
    }
}

private func clamp01(_ x: Double) -> Double { max(0, min(1, x)) }
private func smooth(_ x: Double) -> Double { x * x * (3 - 2 * x) }
private func easeOut(_ x: Double) -> Double { 1 - pow(1 - max(0, min(1, x)), 3) }

#Preview {
    TideSend()
}

// MARK: - LiveMind: lift the strip to ask
//
// Everything above is the Tide lift as written. What follows only points it at
// LiveMind: the strip at the bottom of the screen is the knob, the pages are
// what leans back, and where a payment would be sent, Ask opens.

extension TideStyle {
    /// The Tide look in LiveMind: the aurora theme exactly as written above, colours,
    /// rim light and motion included. Only how long it waits and where the strip's
    /// light flies to are changed.
    static var liveMind: TideStyle {
        var s = TideStyle(theme: .aurora)
        // Five seconds from the tap to Ask being open: 3.8 here, then the 1.2 it
        // takes the lift to settle once Ask has landed (see RootView).
        s.hold = 3.8
        // The light flies to the middle of the screen, which is where the jump
        // (AskJump) opens from.
        s.vanish = 0.5
        return s
    }
}

extension TideEngine {
    /// How far the strip has been pulled up, which is how far the band has grown under the page.
    var bandLift: Double { max(0, lift.value) }
    /// The band clears with the page while Ask is opening.
    var bandOpacity: Double { clamp01(confirm.value) }

    /// The lift has done its job and Ask is open: come back to rest, skipping the Done step.
    func settle() {
        phase = .idle
        successT = -1
        slow = false
        done.go(0)
        success.go(0, response: 0.3)
        status.go(0, response: 0.25)
        checkAt = nil
        check = 0
        comeBack()
        // The page it left has already cleared, so Ask arrives upright: it fades in, it does not swing in.
        tilt = TideSpring(0, response: 0.3, damping: 0.8)
    }
}

/// Lays a layer out over the whole screen, safe areas included, and tells it that size.
private struct TideFullScreen<Layer: View>: View {
    @ViewBuilder var layer: (CGSize, EdgeInsets) -> Layer

    var body: some View {
        GeometryReader { geo in
            let ins = geo.safeAreaInsets
            let full = CGSize(width: geo.size.width + ins.leading + ins.trailing,
                              height: geo.size.height + ins.top + ins.bottom)
            layer(full, ins)
                .frame(width: full.width, height: full.height)
                .position(x: full.width / 2 - ins.leading, y: full.height / 2 - ins.top)
        }
        .ignoresSafeArea(.keyboard)
        .allowsHitTesting(false)
    }
}

/// What the lift draws under the strip: the tide, the words while it works, and
/// the light climbing the rim of the screen.
struct TideBackdrop: View {
    let engine: TideEngine
    /// How far the strip's centre sits above the bottom safe area.
    var stripCentre: CGFloat
    private let style = TideStyle.liveMind

    var body: some View {
        TideFullScreen { full, ins in
            TideBackdropLayer(engine: engine, style: style, size: full,
                              corner: TideDevice.screenCorner(size: full, bottomInset: ins.bottom))
                .onAppear {
                    engine.style = style
                    engine.size = full
                    engine.knobRest = Double(ins.bottom + stripCentre)
                    engine.perform = { try await Task.sleep(for: .seconds(1.6)) }
                    engine.start()
                }
                .onChange(of: full) { _, new in engine.size = new }
                .onChange(of: ins.bottom) { _, b in engine.knobRest = Double(b + stripCentre) }
        }
    }
}

private struct TideBackdropLayer: View {
    let engine: TideEngine
    let style: TideStyle
    let size: CGSize
    let corner: Double

    var body: some View {
        let e = engine
        let sk = e.sink.value
        // Ask has been sent off: the jump takes the screen, and holds its last
        // flash until Ask has opened under it.
        let jumping = e.phase == .sending || e.phase == .success || e.phase == .done
        let sent = e.phase == .sending ? e.sendT : style.hold
        let jump = AskJump.Line(lands: style.hold)
        ZStack(alignment: .topLeading) {
            Rectangle()
                .colorEffect(glowShader(e))
                // Nothing at rest: the strip is plain black until it is pulled.
                .opacity((1 - smooth(clamp01((sk - 0.35) / 0.65))) * smooth(clamp01(e.tilt.value * 6)))

            if jumping {
                AskJump(time: sent, lands: style.hold, size: size)
            }

            // Its name, under the light, for the moment before it jumps.
            Text("Ask LiveMind")
                .font(.display(28))
                .tracking(-0.7)
                .foregroundStyle(.white)
                .textRenderer(TideStagger(time: e.sendT - 0.16, tint: style.typing.pick(true)))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: size.width - 48)
                .position(x: size.width / 2, y: e.vanishPoint.y + 84)
                .opacity(clamp01(e.status.value) * (1 - smooth(clamp01((sent - jump.accel + 0.12) / 0.24))))

            Rectangle()
                .colorEffect(borderShader(e, onBlack: jumping))
                .opacity(smooth(clamp01(e.tilt.value * 6)))
        }
        .frame(width: size.width, height: size.height)
    }

    private func glowShader(_ e: TideEngine) -> Shader {
        let args: [Shader.Argument] = [
            .float2(size), .float(e.t), .float(e.flow),
            .float(e.rise.value), .float2(e.knobPoint), .float(clamp01(e.pull.value)), .float(clamp01(e.part.value)),
            .float(size.width / 2),
            .float(style.glow), .float(style.pools), .float(style.motes),
            .float(style.sinkAngle * .pi / 180 * clamp01(e.sink.value)),
            .color(style.deep.pick(false)), .color(style.indigo.pick(false)), .color(style.cobalt.pick(false)),
            .color(style.cyan.pick(false)), .color(style.lavender.pick(false)), .color(style.rim.pick(false)),
        ]
        return Shader(function: ShaderFunction(library: .default, name: "tideGlow"), arguments: args)
    }

    /// The rim light. Over the jump it takes the colours the Tide has for black.
    private func borderShader(_ e: TideEngine, onBlack: Bool) -> Shader {
        let head = min(1, abs(e.climb.velocity) * 1.4)
        let args: [Shader.Argument] = [
            .float2(size), .float(e.t), .float(corner), .float(e.climb.value),
            .float(style.borderWidth), .float(style.border * max(0, e.borderK.value)), .float(head),
            .float(style.border * clamp01(e.comet.value)), .float(style.cometSpeed),
            .color(style.cyan.pick(onBlack)), .color(style.lavender.pick(onBlack)), .color(style.indigo.pick(onBlack)),
            .color(style.rim.pick(onBlack)),
        ]
        return Shader(function: ShaderFunction(library: .default, name: "tideBorder"), arguments: args)
    }
}

/// What the lift draws over the strip: the hint, the orb the strip turns into,
/// and the flash where it lands.
struct TideFront: View {
    let engine: TideEngine
    private let style = TideStyle.liveMind

    var body: some View {
        TideFullScreen { _, _ in
            let e = engine
            let lav = style.lavender.pick(false)
            let cyan = style.cyan.pick(false)
            let ks = style.knobSize
            let orb = clamp01(1 - e.knob.value)
            let leaving = e.phase == .sending || e.phase == .success || e.phase == .done
            let comet = clamp01(e.comet.value)
            // The mark it flies to is gone by the time it jumps: nothing sits on the flash.
            let jump = AskJump.Line(lands: style.hold)
            let sent = e.phase == .sending ? e.sendT : style.hold
            let headed = leaving ? 1 - smooth(clamp01((sent - jump.accel + 0.3) / 0.25)) : 1
            ZStack(alignment: .topLeading) {
                // Where it is headed.
                Circle()
                    .fill(RadialGradient(colors: [lav.opacity(0.55), cyan.opacity(0.16), cyan.opacity(0)],
                                         center: .center, startRadius: 0, endRadius: 70))
                    .frame(width: 140, height: 140)
                    .scaleEffect(1 + 0.09 * sin(e.t * 3.1))
                    .opacity(comet * 0.85 * headed)
                    .position(e.vanishPoint)

                // The strip, turned to light.
                Circle()
                    .fill(RadialGradient(colors: [.white, lav.opacity(0.8), lav.opacity(0)],
                                         center: .center, startRadius: 0, endRadius: ks * 0.7))
                    .frame(width: ks * 1.4, height: ks * 1.4)
                    .shadow(color: lav.opacity(0.2 + 0.4 * orb), radius: 12 + 24 * orb)
                    .scaleEffect(1 - 0.75 * orb)
                    .opacity(leaving ? smooth(clamp01(orb * 1.4)) * (1 - smooth(clamp01((orb - 0.82) / 0.18))) : 0)
                    .position(e.knobPoint)

                Circle()
                    .fill(RadialGradient(colors: [.white.opacity(0.9), lav.opacity(0.45), lav.opacity(0)],
                                         center: .center, startRadius: 0, endRadius: 55))
                    .frame(width: 110, height: 110)
                    .scaleEffect(0.3 + 1.2 * (1 - e.flash))
                    .opacity(e.flash * 0.8)
                    .position(e.vanishPoint)

                hint(e)
            }
        }
    }

    private func hint(_ e: TideEngine) -> some View {
        let arm = clamp01(e.armK.value)
        let show = e.phase == .dragging ? min(1, e.progress * 8) : 0
        return ZStack {
            Text("Pull up to ask").opacity(1 - arm)
            Text("Let go to ask").opacity(arm)
        }
        .font(.lm(.subheadline, .medium))
        .foregroundStyle(LM.ink)
        .padding(.horizontal, 16)
        .frame(height: 36)
        .background(Capsule().fill(.white).shadow(color: .black.opacity(0.10), radius: 12, y: 4))
        .scaleEffect(1 + 0.06 * arm)
        .opacity(show)
        .position(x: e.W / 2, y: Double(e.knobPoint.y) - 62)
    }
}

/// The band itself. It clears with the page while Ask is opening.
struct TideBand: View {
    let engine: TideEngine
    var on: Bool
    var colour: Color

    var body: some View {
        colour
            .ignoresSafeArea()
            .opacity(on ? engine.bandOpacity : 0)
    }
}

/// The strip is the knob: it follows the finger up, and turns into the orb once let go.
struct TideLift: ViewModifier {
    let engine: TideEngine

    func body(content: Content) -> some View {
        let e = engine
        let orb = clamp01(1 - e.knob.value)
        let leaving = e.phase == .sending || e.phase == .success || e.phase == .done
        content
            .scaleEffect(leaving ? 1 - 0.75 * orb : 0.55 + 0.45 * e.knob.value)
            .opacity(1 - smooth(clamp01(orb * 1.6)))
            .offset(x: e.knobX.value - e.W / 2, y: -e.lift.value)
    }
}

/// The page under the strip leans back as the tide comes up, and clears while Ask is opening.
struct TideLean: ViewModifier {
    let engine: TideEngine

    func body(content: Content) -> some View {
        let e = engine
        let lean = e.tilt.value * e.style.tilt
        content
            .mask {
                RoundedRectangle(cornerRadius: 56 * clamp01(lean * 5), style: .continuous).ignoresSafeArea()
            }
            .rotation3DEffect(.degrees(7 * lean), axis: (x: 1, y: 0, z: 0), anchor: .center, perspective: 0.55)
            .scaleEffect(1 - 0.035 * lean)
            // Fades as one sheet. Without this the paper and the page on it fade
            // separately, and the page shows a second edge for a moment.
            .compositingGroup()
            .opacity(clamp01(e.confirm.value))
    }
}
