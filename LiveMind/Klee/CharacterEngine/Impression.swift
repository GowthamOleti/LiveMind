// The liquid impression — the Swift half of src/engine/impression.ts and the
// stroke-to-geometry half of src/engine/glyph.ts.
//
// TRANSCRIBED, NOT AUTHORED. Every constant is the TypeScript's own, which is
// the design source's own: RISE, LAND, the 52/84 stagger, the 800ms travel, the
// +70/-60/+16 absorb offsets, the 3000ms tail, the wobble frequencies.
//
// TWO THINGS THIS FILE DELIBERATELY DOES NOT DO, because the plan is BAKED:
//
//  · it does not parse a path or flatten a bezier — `ImpressionPlan.polys`
//    arrives already flattened;
//  · it does not measure text — `ImpressionPlan.pts` arrives already sampled
//    from a real rasterisation done in the studio.
//
// That is the whole reason this port is small, and it is also what makes it
// exact: SwiftUI replays the same numbers the web preview did rather than
// re-deriving them from a font it does not have.

import Foundation

// ---------------------------------------------------------------------------
// The plan — decoded from the literal the exporter bakes in
// ---------------------------------------------------------------------------

public struct ImpressionPoly: Codable {
  public var pts: [[Double]]
  public var closed: Bool
  public init(pts: [[Double]], closed: Bool) {
    self.pts = pts
    self.closed = closed
  }
}

public struct ImpressionLetterPlan: Codable {
  public var ch: String
  public var x: Double
  public var first: Int
  public var last: Int
  public var setT: Double
  /// The letterform, as closed contours around the letter's own centre. A word
  /// is GEOMETRY, not text — traced once in the studio. See the note in
  /// `render/impression-svg.ts`.
  public var loops: [[[Double]]]
}

public struct ImpressionPlan: Codable {
  /// "icon" or "text".
  public var kind: String
  /// Droplet targets, glyph-local.
  public var pts: [[Double]]
  public var letters: [ImpressionLetterPlan]
  public var stag: Double
  public var dotR: Double
  public var setT: Double
  /// Icon only — already flattened to polylines.
  public var polys: [ImpressionPoly]?
  public var sw: Double
  public var dot: [Double]?
  public var filled: Bool
  /// Text only.
  public var word: String
  public var fontSize: Double

  public init(
    kind: String, pts: [[Double]], letters: [ImpressionLetterPlan], stag: Double, dotR: Double,
    setT: Double, polys: [ImpressionPoly]?, sw: Double, dot: [Double]?, filled: Bool, word: String,
    fontSize: Double
  ) {
    self.kind = kind
    self.pts = pts
    self.letters = letters
    self.stag = stag
    self.dotR = dotR
    self.setT = setT
    self.polys = polys
    self.sw = sw
    self.dot = dot
    self.filled = filled
    self.word = word
    self.fontSize = fontSize
  }
}

public struct ImpressionInput {
  public var rim: Double
  public var size: Double
  public var height: Double
  public var drops: Double
  /// Milliseconds since the impression started. Already speed-scaled.
  public var t: Double
  public init(rim: Double, size: Double, height: Double, drops: Double, t: Double) {
    self.rim = rim
    self.size = size
    self.height = height
    self.drops = drops
    self.t = t
  }
}

public struct ImpressionDrop {
  public var x: Double
  public var y: Double
  public var r: Double
}

public struct ImpressionFrame {
  public var drops: [ImpressionDrop] = []
  /// The glyph — icon or word alike — already placed in character space.
  public var glyph: Outline? = nil
  public var glyphOpacity: Double = 0
}

// ---------------------------------------------------------------------------
// Glyph geometry — a stroke as the nonzero union of quads and discs
// ---------------------------------------------------------------------------

private let DISC_STEPS = 20

/// Wound to MATCH the quads below. Under the nonzero rule two overlapping
/// loops of opposite winding cancel to a hole, which turns every cap and joint
/// into a bite out of the glyph — see the note in src/engine/glyph.ts.
private func disc(_ cx: Double, _ cy: Double, _ r: Double, _ steps: Int = DISC_STEPS) -> [[Double]] {
  var out: [[Double]] = []
  if r <= 0 { return out }
  for i in 0..<steps {
    let a = Double(i) / Double(steps) * Double.pi * 2
    out.append([cx + r * cos(a), cy - r * sin(a)])
  }
  return out
}

private func polyLength(_ polys: [ImpressionPoly]) -> Double {
  var L = 0.0
  for p in polys {
    var i = 1
    while i < p.pts.count {
      let gx = p.pts[i][0] - p.pts[i - 1][0]
      let gy = p.pts[i][1] - p.pts[i - 1][1]
      L += (gx * gx + gy * gy).squareRoot()
      i += 1
    }
  }
  return L
}

private func strokeLoops(_ polys: [ImpressionPoly], _ width: Double, _ frac: Double) -> [[[Double]]] {
  var loops: [[[Double]]] = []
  let r = width / 2
  if r <= 0 || frac <= 0 { return loops }
  var budget = polyLength(polys) * min(1, frac)

  for p in polys {
    if p.pts.isEmpty { continue }
    var pts = p.pts
    if p.closed, let f = p.pts.first { pts.append(f) }
    var drew = false
    var i = 1
    while i < pts.count && budget > 0 {
      let a = pts[i - 1]
      var b = pts[i]
      let sx = b[0] - a[0]
      let sy = b[1] - a[1]
      let seg = (sx * sx + sy * sy).squareRoot()
      if seg <= 1e-9 {
        i += 1
        continue
      }
      if seg > budget {
        let t = budget / seg
        b = [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]
      }
      budget -= seg
      let dx = b[0] - a[0]
      let dy = b[1] - a[1]
      let len = (dx * dx + dy * dy).squareRoot()
      if len <= 1e-9 {
        i += 1
        continue
      }
      let nx = (-dy / len) * r
      let ny = (dx / len) * r
      loops.append([
        [a[0] + nx, a[1] + ny],
        [b[0] + nx, b[1] + ny],
        [b[0] - nx, b[1] - ny],
        [a[0] - nx, a[1] - ny],
      ])
      if !drew {
        loops.append(disc(a[0], a[1], r))
        drew = true
      }
      loops.append(disc(b[0], b[1], r))
      i += 1
    }
    if budget <= 0 { break }
  }
  return loops
}

private func fillLoops(_ polys: [ImpressionPoly]) -> [[[Double]]] {
  return polys.filter { $0.pts.count > 2 }.map { $0.pts }
}

// ---------------------------------------------------------------------------
// One cycle, as a pure function of the clock
// ---------------------------------------------------------------------------

/// The character the design drew these over.
private let REF_RIM = 122.3
private let GLYPH_Y = -202.0
private let CROWN_Y = -84.0
private let RISE = 90.0
private let LAND = 800.0
private let TAIL = 3000.0

private func c01(_ v: Double) -> Double { return v < 0 ? 0 : (v > 1 ? 1 : v) }
private func outC(_ u: Double) -> Double { return 1 - pow(1 - u, 3) }
private func inC(_ u: Double) -> Double { return u * u * u }
private func springE(_ u: Double) -> Double {
  return u <= 0 ? 0 : max(0.001, 1 - exp(-7 * u) * cos(5.5 * u))
}

public func impressionFrame(_ plan: ImpressionPlan, _ input: ImpressionInput) -> ImpressionFrame {
  let N = plan.pts.count
  if N == 0 { return ImpressionFrame() }

  let scale = input.rim / REF_RIM
  let glyphY = GLYPH_Y * scale * input.height
  let crownY = CROWN_Y * scale
  let size = input.size
  let dotR = plan.dotR * input.drops * size

  let setT = plan.setT
  let stag = plan.stag
  let P = setT + TAIL
  let t = input.t < 0 ? -1 : input.t.truncatingRemainder(dividingBy: P)
  let rt = t < 0 ? 0 : c01((t - (setT + 2000)) / 620)
  let isIcon = plan.kind == "icon"
  func landAt(_ k: Int) -> Double { return RISE + Double(k) * stag + LAND }

  func letterOf(_ k: Int) -> Int {
    for j in 0..<plan.letters.count where k >= plan.letters[j].first && k <= plan.letters[j].last {
      return j
    }
    return -1
  }

  var out = ImpressionFrame()
  for k in 0..<N {
    let u = t < 0 ? 0 : c01((t - (RISE + Double(k) * stag)) / LAND)
    var abT: Double
    if isIcon {
      abT = landAt(k) + 70
    } else {
      let j = letterOf(k)
      let base = j < 0 ? setT : plan.letters[j].setT
      let first = j < 0 ? 0 : plan.letters[j].first
      abT = base - 60 + Double(k - first) * 16
    }
    let ab = t < 0 ? 0 : c01((t - abT) / 280)
    if u <= 0 || ab >= 1 || rt > 0 { continue }
    let e = outC(u)
    let ax = plan.pts[k][0] * size
    let ay = glyphY + plan.pts[k][1] * size
    let sx = (-34 + Double(k % 7) * 11 + hash(Double(k) * 3.7) * 6) * scale
    let x =
      u < 1
      ? sx + (ax - sx) * e + 3 * sin(u * 9 + Double(k) * 2.1) * (1 - u)
      : ax + 1.1 * sin(t * 0.01 + Double(k) * 1.7)
    let y = u < 1 ? crownY + (ay - crownY) * e : ay + 1.1 * cos(t * 0.011 + Double(k) * 2.3)
    let r = (u < 0.2 ? dotR * (u / 0.2) : dotR) * (1 - ab * ab)
    out.drops.append(ImpressionDrop(x: q1(x), y: q1(y), r: q1(r)))
  }

  func drip(_ t0: Double, _ dur: Double, _ x0: Double, _ dy: Double, _ y1: Double, _ r0: Double) {
    let u = t < 0 ? 0 : c01((t - t0) / dur)
    if u <= 0 || u >= 1 { return }
    let from = glyphY + dy * scale
    let y = from + (y1 * scale - from) * u * u
    out.drops.append(
      ImpressionDrop(x: q1(x0 * scale), y: q1(y), r: q1(r0 * input.drops * (1 - 0.35 * u))))
  }
  drip(setT + 700, 700, 10, 26, -92, 4.6)
  drip(setT + 1400, 620, -6, 32, -90, 5.2)

  var started = false
  var drawn = 0.0
  var dg = 0.0
  if isIcon {
    let nStroke = plan.dot != nil ? N - 1 : N
    drawn = t < 0 ? 0 : c01((t - landAt(0)) / max(1, Double(nStroke - 1) * stag))
    started = drawn > 0
    dg = plan.dot != nil ? (t < 0 ? 0 : c01((t - landAt(N - 1)) / 240)) : 0
  } else {
    for L in plan.letters where (t < 0 ? 0 : c01((t - L.setT) / 300)) > 0 { started = true }
  }

  let sc = 1 - inC(rt)
  if t < 0 || !started || sc <= 0.02 { return out }

  let wob = c01((t - setT - 300) / 400) * (1 - rt)
  let ty = glyphY + (4.5 * sin(t * 0.0036 + 1.2) * wob + 48 * inC(rt)) * scale
  let rot = 3.4 * sin(t * 0.0029) * wob
  let sw = 0.05 * sin(t * 0.0052) * wob
  let gx = sc * (1 - sw) * size
  let gy = sc * (1 + sw) * size

  // A WORD takes the same road as an icon: each letter's contours, scaled about
  // the letter's own centre by its own spring, placed at its own x.
  var loops: [[[Double]]]
  if isIcon {
    let polys = plan.polys ?? []
    loops = plan.filled ? fillLoops(polys) : strokeLoops(polys, plan.sw, drawn)
    if let d = plan.dot {
      let dr = 9.5 * springE(dg)
      if dr > 0 { loops.append(disc(d[0], d[1], dr)) }
    }
  } else {
    loops = []
    for L in plan.letters {
      let g2 = t < 0 ? 0 : c01((t - L.setT) / 300)
      let ls = springE(g2)
      if ls <= 0.002 { continue }
      for loop in L.loops { loops.append(loop.map { [$0[0] * ls + L.x, $0[1] * ls] }) }
    }
  }
  let rad = rot * Double.pi / 180
  let cs = cos(rad)
  let sn = sin(rad)
  var pts: [Double] = []
  var ends: [Int] = []
  for loop in loops {
    for p in loop {
      let px = p[0] * gx
      let py = p[1] * gy
      pts.append(q1(px * cs - py * sn))
      pts.append(q1(px * sn + py * cs + ty))
    }
    ends.append(pts.count / 2)
  }
  if !ends.isEmpty { out.glyph = Outline(pts: pts, ends: ends) }
  out.glyphOpacity = q3(isIcon && plan.filled ? drawn : 1)
  return out
}

/// How far above the character the glyph reaches, so the box can hold it.
public func impressionReach(rim: Double, size: Double, height: Double) -> Double {
  return abs(GLYPH_Y) * (rim / REF_RIM) * height + 70 * size + 8
}

/// The slider bounds the renderers reserve for — see registry/impressions.ts.
public let IMPRESSION_SIZE_MAX = 1.3
public let IMPRESSION_HEIGHT_MAX = 1.25

// ---------------------------------------------------------------------------
// What an export bakes in
// ---------------------------------------------------------------------------

/// The impression as a download carries it.
///
/// Deliberately NOT part of `CharacterConfig`. The config's memberwise init is
/// positional — `configLiteral()` in src/export/swift.ts emits its fields by
/// hand, in declaration order — so a field added there is a silent, download-
/// only failure waiting to happen (the note beside `spec.glide` records the one
/// that already happened). The impression is a separate value passed to
/// `CharacterView`, which cannot be got wrong by ordering.
public struct BakedImpressionItem: Decodable {
  public var id: String
  /// The mood it plays — an impression is a complete thought, not a badge.
  public var motionId: String
  public var plan: ImpressionPlan
}

public struct BakedImpression {
  /// EVERY impression, so `says` can name any of them at runtime.
  public var items: [String: BakedImpressionItem] = [:]
  /// What the studio had selected; the view's default.
  public var selected: String
  public var input: ImpressionInput
  public var ink: String
  public var speed: Double

  public init(catalogueJSON: String, selected: String, rim: Double, size: Double, height: Double,
              drops: Double, speed: Double, ink: String) {
    // The catalogue is JSON because it is DATA measured on another platform —
    // a hand-written Swift literal of a hundred nested arrays is a
    // transcription nobody could check by reading. Decoding it is the same act
    // the web export performs on its own baked object literal.
    let data = Data(catalogueJSON.utf8)
    let list = (try? JSONDecoder().decode([BakedImpressionItem].self, from: data)) ?? []
    for it in list { self.items[it.id] = it }
    self.selected = selected
    self.input = ImpressionInput(rim: rim, size: size, height: height, drops: drops, t: 0)
    self.ink = ink
    self.speed = speed
  }

  /// Which plan is on, given the two props. A mood shows NO glyph.
  public func plan(says: String?, mood: String?) -> BakedImpressionItem? {
    let id = says ?? (mood != nil ? "none" : selected)
    if id == "none" { return nil }
    return items[id]
  }
}
