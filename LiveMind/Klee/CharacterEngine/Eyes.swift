import Foundation

public let EYE_N = 60

private let D = Double.pi / 180
private let TAU = Double.pi * 2

// --- capsule ---------------------------------------------------------------

private var outlineCache: [String: [Vec2]] = [:]

/// The key is the EXACT size. Rounding it to a quarter unit — as the design
/// source does — makes every size in a bucket return whichever one was built
/// first, and the `count > 400` clear below moves that "first" around as the
/// animation runs, so what is drawn depends on how many outlines the process
/// has already built. See the note in `src/engine/eyes.ts`; RULES.md §2.
public func outline(_ w: Double, _ h: Double) -> [Vec2] {
  let key = "\(w)|\(h)"
  if let hit = outlineCache[key] { return hit }

  let a = max(w, 0.4) / 2
  let b = max(h, 0.4) / 2
  let Rr = min(a, b)
  let sx = a - Rr
  let sy = b - Rr
  let arc = (Double.pi / 2) * Rr

  let segs: [(len: Double, f: (Double) -> Vec2)] = [
    (sy, { t in (a, t) }),
    (arc, { t in let u = t / Rr; return (sx + Rr * cos(u), sy + Rr * sin(u)) }),
    (2 * sx, { t in (sx - t, b) }),
    (arc, { t in let u = t / Rr + Double.pi / 2; return (-sx + Rr * cos(u), sy + Rr * sin(u)) }),
    (2 * sy, { t in (-a, sy - t) }),
    (arc, { t in let u = t / Rr + Double.pi; return (-sx + Rr * cos(u), -sy + Rr * sin(u)) }),
    (2 * sx, { t in (-sx + t, -b) }),
    (arc, { t in let u = t / Rr + Double.pi * 1.5; return (sx + Rr * cos(u), -sy + Rr * sin(u)) }),
    (sy, { t in (a, -sy + t) }),
  ]

  var P: Double = 0
  for s in segs { P += s.len }
  var pts = [Vec2](repeating: (0, 0), count: EYE_N)
  var si = 0
  var acc: Double = 0
  for i in 0..<EYE_N {
    let d = (Double(i) / Double(EYE_N)) * P
    while si < segs.count - 1 && d > acc + segs[si].len {
      acc += segs[si].len
      si += 1
    }
    pts[i] = segs[si].f(max(0, d - acc))
  }
  if outlineCache.count > 400 { outlineCache.removeAll() }
  outlineCache[key] = pts
  return pts
}

// --- unit shapes -----------------------------------------------------------

private func profile(_ fn: (Double) -> Double) -> [Double] {
  var p = [Double](repeating: 0, count: EYE_N)
  var m: Double = 0
  for i in 0..<EYE_N {
    let v = fn((Double(i) / Double(EYE_N)) * TAU)
    p[i] = v
    if v > m { m = v }
  }
  let d = m == 0 ? 1 : m
  for i in 0..<EYE_N { p[i] /= d }
  return p
}

/// Radius of the polygon through `verts` [(r, degrees)] along any ray.
/// The sort is made stable by carrying the original index: JavaScript's sort is
/// stable and Swift's is not, and two verts at the same angle would otherwise
/// order differently on the two platforms.
private func poly(_ verts: [(Double, Double)]) -> [Double] {
  var indexed: [(Double, Double, Int)] = []
  for (i, v) in verts.enumerated() {
    var a = (v.1 * D).truncatingRemainder(dividingBy: TAU)
    a = (a + TAU).truncatingRemainder(dividingBy: TAU)
    indexed.append((v.0, a, i))
  }
  indexed.sort { l, r in l.1 == r.1 ? l.2 < r.2 : l.1 < r.1 }
  let vs = indexed.map { ($0.0, $0.1) }
  let m = vs.count
  return profile { th in
    var t = th.truncatingRemainder(dividingBy: TAU)
    t = (t + TAU).truncatingRemainder(dividingBy: TAU)
    var i = 0
    while i < m && vs[i].1 <= t { i += 1 }
    let v1 = vs[(i - 1 + m) % m]
    let v2 = vs[i % m]
    let t1 = v1.1
    var t2 = v2.1
    var tt = t
    if t2 <= t1 { t2 += TAU }
    if tt < t1 { tt += TAU }
    let den = v1.0 * sin(tt - t1) + v2.0 * sin(t2 - tt)
    return abs(den) < 1e-9 ? v1.0 : (v1.0 * v2.0 * sin(t2 - t1)) / den
  }
}

private func spike(_ n: Int, _ ro: Double, _ ri: Double, _ rot: Double) -> [Double] {
  var v: [(Double, Double)] = []
  for k in 0..<n {
    v.append((ro, rot + (Double(k) * 360) / Double(n)))
    v.append((ri, rot + ((Double(k) + 0.5) * 360) / Double(n)))
  }
  return poly(v)
}

private func cart(_ pts: [(Double, Double)], _ rot: Double) -> [Double] {
  return poly(
    pts.map { p in
      let a = atan2(p.1, p.0) / D + rot
      return ((p.0 * p.0 + p.1 * p.1).squareRoot(), a)
    })
}

private func plusProfile(_ t: Double) -> [Double] {
  return cart(
    [
      (t, -1), (t, -t), (1, -t), (1, t), (t, t), (t, 1),
      (-t, 1), (-t, t), (-1, t), (-1, -t), (-t, -t), (-t, -1),
    ], 0)
}

private func heartProfile() -> [Double] {
  var rim: [Vec2] = []
  for i in 0..<200 {
    let t = (Double(i) / 200) * TAU
    rim.append(
      (
        16 * pow(sin(t), 3),
        -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)) - 7.4
      ))
  }
  let tab = radiusTable(rim, EYE_N)
  var m: Double = 0
  for v in tab where v > m { m = v }
  return tab.map { $0 / m }
}

private let COS: [Double] = (0..<EYE_N).map { cos((Double($0) / Double(EYE_N)) * TAU) }
private let SIN: [Double] = (0..<EYE_N).map { sin((Double($0) / Double(EYE_N)) * TAU) }

private func toPts(_ prof: [Double]) -> [Vec2] {
  var a = [Vec2](repeating: (0, 0), count: EYE_N)
  for i in 0..<EYE_N { a[i] = (prof[i] * COS[i], prof[i] * SIN[i]) }
  return a
}

private func dome(_ flip: Bool) -> [Vec2] {
  let arcN = 42
  let edgeN = EYE_N - arcN
  var pts: [Vec2] = []
  let f: Double = flip ? -1 : 1
  for i in 0..<arcN {
    let a = (Double(i) / Double(arcN - 1)) * Double.pi
    pts.append((cos(a), f * sin(a) - 0.5 * f))
  }
  for i in 1...edgeN {
    let t = Double(i) / Double(edgeN + 1)
    pts.append((-1 + 2 * t, -0.5 * f))
  }
  return pts
}

private func rotPts(_ pts: [Vec2], _ deg: Double) -> [Vec2] {
  let a = deg * D
  let c = cos(a), s = sin(a)
  return pts.map { (($0.0 * c - $0.1 * s, $0.0 * s + $0.1 * c)) }
}

private func lid(_ bcx: Double, _ bbow: Double, _ tcx: Double, _ tbow: Double) -> [Vec2] {
  var pts: [Vec2] = []
  func bez(_ p0: Vec2, _ c: Vec2, _ p1: Vec2, _ n: Int) {
    for i in 0..<n {
      let t = Double(i) / Double(n)
      let u = 1 - t
      pts.append(
        (
          u * u * p0.0 + 2 * u * t * c.0 + t * t * p1.0,
          u * u * p0.1 + 2 * u * t * c.1 + t * t * p1.1
        ))
    }
  }
  bez((1, 0), (bcx, bbow), (-1, 0), EYE_N / 2)
  bez((-1, 0), (tcx, tbow), (1, 0), EYE_N / 2)
  return pts
}

/// A hero lens: three quadratic curves round a closed loop — tip -> P1 -> P2 ->
/// back to the tip — then smoothed twice over its interior only, so the two arc
/// joins soften while the tip stays a hard corner. 3 x 20 = EYE_N points.
///
/// Transcribed from `src/engine/eyes.ts`, itself the design sheet's own
/// `qbez`/`heroLens` pair. Two traps, both load-bearing:
///   - `qbez` writes t = i / n for i in [0, n), so the END point is EXCLUSIVE.
///     Each segment hands its endpoint to the next one's start, and the loop
///     closes because the third segment ends where the first began. That is
///     what makes 3 x 20 exactly EYE_N with no duplicated join vertex.
///   - the smoothing pass is JACOBI, not Gauss-Seidel: every output reads the
///     PREVIOUS pass's neighbours (`sm` is a copy, written, then copied back),
///     and it runs over 2..<(n-2) only, so indices 0, 1, 58 and 59 are never
///     touched. Smoothing in place would drift the shape.
private func qbez(_ a: Vec2, _ c: Vec2, _ b: Vec2, _ n: Int, _ out: inout [Vec2]) {
  for i in 0..<n {
    let t = Double(i) / Double(n)
    let u = 1 - t
    out.append(
      (
        u * u * a.0 + 2 * u * t * c.0 + t * t * b.0,
        u * u * a.1 + 2 * u * t * c.1 + t * t * b.1
      ))
  }
}

private func heroLens(_ T: Vec2, _ C1: Vec2, _ P1: Vec2, _ C2: Vec2, _ P2: Vec2, _ C3: Vec2)
  -> [Vec2]
{
  var p: [Vec2] = []
  qbez(T, C1, P1, 20, &p)
  qbez(P1, C2, P2, 20, &p)
  qbez(P2, C3, T, 20, &p)
  // smooth the two arc joins but keep the tip (first/last points) sharp
  for _ in 0..<2 {
    let n2 = p.count
    var sm = p
    for i in 2..<(n2 - 2) {
      let a = p[i - 1]
      let b = p[i]
      let c2 = p[i + 1]
      sm[i] = (
        a.0 * 0.25 + b.0 * 0.5 + c2.0 * 0.25,
        a.1 * 0.25 + b.1 * 0.5 + c2.1 * 0.25
      )
    }
    p = sm
  }
  return p
}

/// The sheet's own mirror: negate x, then reverse, so winding and the
/// index-alignment rule (rule 3) both survive.
private func mirrorRev(_ L: [Vec2]) -> [Vec2] {
  return Array(L.map { (-$0.0, $0.1) }.reversed())
}

public let EYEUNIT: [String: [Vec2]] = {
  var u: [String: [Vec2]] = [:]
  u["star"] = toPts(spike(5, 1, 0.44, -90))
  u["sparkle"] = toPts(spike(4, 1, 0.2, -90))
  u["diamond"] = toPts(poly([(1, -90), (0.66, 0), (1, 90), (0.66, 180)]))
  u["gem"] = toPts(poly([(1, -90), (1, -30), (1, 30), (1, 90), (1, 150), (1, 210)]))
  u["wedge"] = toPts(poly([(1, -90), (0.94, 30), (0.42, 90), (0.94, 150)]))
  u["cross"] = toPts(
    cart(
      [
        (0.3, -1), (0.3, -0.3), (1, -0.3), (1, 0.3), (0.3, 0.3), (0.3, 1),
        (-0.3, 1), (-0.3, 0.3), (-1, 0.3), (-1, -0.3), (-0.3, -0.3), (-0.3, -1),
      ], 45))
  u["plus"] = toPts(plusProfile(0.32))
  u["flower"] = toPts(profile { th in 0.74 + 0.26 * cos(5 * (th + Double.pi / 2)) })
  u["lens"] = toPts(profile { th in 1 / (1 + 2.1 * abs(sin(th))) })
  u["heart"] = toPts(heartProfile())
  u["ball"] = toPts(profile { _ in 1 })
  u["dome"] = dome(false)
  u["domeUp"] = dome(true)
  u["lidL"] = rotPts(dome(false), -20)
  u["lidR"] = rotPts(dome(false), 20)
  u["bar"] = outline(2, 0.66)
  u["egg"] = toPts(profile { th in 1 + 0.26 * sin(th) })
  u["sqr"] = toPts(profile { th in pow(pow(abs(cos(th)), 4) + pow(abs(sin(th)), 4), -0.25) })
  u["beanL"] = toPts(profile { th in 1 - 0.62 * pow(max(0, cos(th)), 1.3) })
  u["beanR"] = toPts(profile { th in 1 - 0.62 * pow(max(0, -cos(th)), 1.3) })
  u["dropL"] = toPts(profile { th in pow(abs(cos(th / 2)), 0.5) })
  u["dropR"] = toPts(profile { th in pow(abs(sin(th / 2)), 0.5) })
  u["tri"] = toPts(poly([(1, 90), (1, 210), (1, 330)]))
  u["hexV"] = toPts(poly([(1, -90), (0.82, -25), (0.82, 25), (1, 90), (0.82, 155), (0.82, 205)]))
  u["lensV"] = rotPts(toPts(profile { th in 1 / (1 + 2.1 * abs(sin(th))) }), 90)
  u["blobL"] = rotPts(toPts(profile { th in pow(abs(cos(th / 2)), 0.5) }), -38)
  u["blobR"] = rotPts(toPts(profile { th in pow(abs(sin(th / 2)), 0.5) }), 38)
  u["swooshL"] = lid(0.22, 1.5, 0.52, -0.5)
  u["swooshR"] = lid(-0.22, 1.5, -0.52, -0.5)
  u["swoopL"] = lid(0.52, 0.5, 0.22, -1.5)
  u["swoopR"] = lid(-0.52, 0.5, -0.22, -1.5)
  u["visorL"] = lid(0.1, 1.15, -0.2, -0.72)
  u["visorR"] = lid(-0.1, 1.15, 0.2, -0.72)
  u["fangL"] = lid(0.02, 1.34, -0.62, -0.16)
  u["fangR"] = lid(-0.02, 1.34, 0.62, -0.16)
  // --- hero lenses -------------------------------------------------------
  // One sharp tip, a smooth top sweep and a round outer bulge. The sheet
  // carries five near-identical variants of each of the two families so a
  // picker can offer A-E; only `venomL`/`venomR` is registered as a STYLE
  // (Registry.swift). The other twenty are carried so this port holds the
  // same key set as src/engine/eyes.ts, which tools/parity.ts walks
  // exhaustively. `venomL1` is bit-identical to `venomL`: the sheet's A-E
  // array repeats the base control points as its first entry.
  u["heroL1"] = heroLens((1, 0.25), (0.05, -1.05), (-0.75, -0.75), (-1.25, -0.1), (-0.8, 0.55), (0.15, 1.1))
  u["heroR1"] = mirrorRev(heroLens((1, 0.25), (0.05, -1.05), (-0.75, -0.75), (-1.25, -0.1), (-0.8, 0.55), (0.15, 1.1)))
  u["heroL2"] = heroLens((1, 0.22), (0.2, -0.92), (-0.72, -0.7), (-1.18, -0.05), (-0.76, 0.52), (0.3, 0.95))
  u["heroR2"] = mirrorRev(heroLens((1, 0.22), (0.2, -0.92), (-0.72, -0.7), (-1.18, -0.05), (-0.76, 0.52), (0.3, 0.95)))
  u["heroL3"] = heroLens((1, 0.2), (0.15, -1.15), (-0.6, -0.88), (-1.22, -0.12), (-0.88, 0.45), (0.05, 1.18))
  u["heroR3"] = mirrorRev(heroLens((1, 0.2), (0.15, -1.15), (-0.6, -0.88), (-1.22, -0.12), (-0.88, 0.45), (0.05, 1.18)))
  u["heroL4"] = heroLens((1, 0.15), (0, -0.85), (-0.8, -0.6), (-1.2, 0), (-0.7, 0.6), (0.2, 0.9))
  u["heroR4"] = mirrorRev(heroLens((1, 0.15), (0, -0.85), (-0.8, -0.6), (-1.2, 0), (-0.7, 0.6), (0.2, 0.9)))
  u["heroL5"] = heroLens((1, 0.32), (0.1, -0.95), (-0.7, -0.72), (-1.3, -0.05), (-0.75, 0.6), (0.1, 1.25))
  u["heroR5"] = mirrorRev(heroLens((1, 0.32), (0.1, -0.95), (-0.7, -0.72), (-1.3, -0.05), (-0.75, 0.6), (0.1, 1.25)))

  // --- symbiote lenses ---------------------------------------------------
  // Sharp tip at the OUTER top, broad rounded inner-bottom. This is the pair
  // design screen 34 wears, and the one registered as the "Venom" style.
  u["venomL"] = heroLens((-0.85, -0.7), (0.1, -0.85), (0.8, -0.35), (1.2, 0.1), (0.55, 0.6), (-0.6, 0.8))
  u["venomR"] = mirrorRev(heroLens((-0.85, -0.7), (0.1, -0.85), (0.8, -0.35), (1.2, 0.1), (0.55, 0.6), (-0.6, 0.8)))
  u["venomL1"] = heroLens((-0.85, -0.7), (0.1, -0.85), (0.8, -0.35), (1.2, 0.1), (0.55, 0.6), (-0.6, 0.8))
  u["venomR1"] = mirrorRev(heroLens((-0.85, -0.7), (0.1, -0.85), (0.8, -0.35), (1.2, 0.1), (0.55, 0.6), (-0.6, 0.8)))
  u["venomL2"] = heroLens((-0.9, -0.78), (0.05, -0.9), (0.8, -0.32), (1.26, 0.12), (0.5, 0.62), (-0.66, 0.86))
  u["venomR2"] = mirrorRev(heroLens((-0.9, -0.78), (0.05, -0.9), (0.8, -0.32), (1.26, 0.12), (0.5, 0.62), (-0.66, 0.86)))
  u["venomL3"] = heroLens((-0.8, -0.64), (0.16, -0.8), (0.86, -0.3), (1.14, 0.16), (0.62, 0.7), (-0.54, 0.74))
  u["venomR3"] = mirrorRev(heroLens((-0.8, -0.64), (0.16, -0.8), (0.86, -0.3), (1.14, 0.16), (0.62, 0.7), (-0.54, 0.74)))
  u["venomL4"] = heroLens((-0.96, -0.84), (0, -0.78), (0.74, -0.3), (1.2, 0.04), (0.56, 0.54), (-0.6, 0.7))
  u["venomR4"] = mirrorRev(heroLens((-0.96, -0.84), (0, -0.78), (0.74, -0.3), (1.2, 0.04), (0.56, 0.54), (-0.6, 0.7)))
  u["venomL5"] = heroLens((-0.85, -0.6), (0.22, -0.92), (0.9, -0.36), (1.3, 0.1), (0.6, 0.66), (-0.66, 0.8))
  u["venomR5"] = mirrorRev(heroLens((-0.85, -0.6), (0.22, -0.92), (0.9, -0.36), (1.3, 0.1), (0.6, 0.66), (-0.66, 0.8)))
  return u
}()

public let EYESCALE: [String: Double] = {
  var s: [String: Double] = [
    "star": 1.34, "sparkle": 1.4, "diamond": 1.2, "gem": 1.16, "wedge": 1.2, "cross": 1.24,
    "plus": 1.24, "flower": 1.24, "lens": 1.5, "heart": 1.28, "ball": 1.16, "dome": 1.5,
    "domeUp": 1.5, "lidL": 1.5, "lidR": 1.5, "bar": 1.5, "egg": 1.14, "sqr": 1.04,
    "beanL": 1.3, "beanR": 1.3, "dropL": 1.3, "dropR": 1.3, "tri": 1.34, "hexV": 1.12,
    "lensV": 1.5, "blobL": 1.26, "blobR": 1.26, "swooshL": 1.42, "swooshR": 1.42,
    "swoopL": 1.42, "swoopR": 1.42, "visorL": 1.5, "visorR": 1.5, "fangL": 1.46, "fangR": 1.46,
    "heroL": 1.34, "heroR": 1.34, "venomL": 1.4, "venomR": 1.4,
  ]
  // The sheet writes the five hero/venom variants' scales with a loop rather
  // than in the literal, so this is that loop. `heroL`/`heroR` have a scale but
  // no unit shape — the sheet scales a family it only ever instantiates as
  // heroL1..5 — and that asymmetry is transcribed rather than tidied.
  for k in 1...5 {
    s["heroL\(k)"] = 1.34
    s["heroR\(k)"] = 1.34
    s["venomL\(k)"] = 1.4
    s["venomR\(k)"] = 1.4
  }
  return s
}()

/// Half-extent of each unit shape, per axis. See src/engine/eyes.ts — the unit
/// shapes are not all radius 1 (`bar` is 1.0 x 0.33), so anything measuring the
/// room left inside a sclera has to read the real points.
public let EYEEXTENT: [String: Vec2] = {
  var out: [String: Vec2] = [:]
  for (k, pts) in EYEUNIT {
    var mx = 0.0
    var my = 0.0
    for p in pts {
      let ax = abs(p.0)
      let ay = abs(p.1)
      if ax > mx { mx = ax }
      if ay > my { my = ay }
    }
    out[k] = (mx == 0 ? 1 : mx, my == 0 ? 1 : my)
  }
  return out
}()

public enum EYEFILL {
  public static let sclera = "#F5F6F4"
  public static let iris = "#7FBF52"
  public static let pupil = "#0B0D10"
  public static let glint = "#FFFFFF"
}

// --- sizing ----------------------------------------------------------------

public struct EyeNeutral {
  public var widthLeft: Double
  public var widthRight: Double
  public var heightLeft: Double
  public var heightRight: Double
}

public func eyeBase(
  _ neutral: EyeNeutral, _ side: Double, _ w: Double, _ spacing: Double, _ kind: String,
  _ st: EyeStyleSpec
) -> Double {
  let nh = side < 0 ? neutral.heightLeft : neutral.heightRight
  let nw = side < 0 ? neutral.widthLeft : neutral.widthRight
  let big: Double = st.scleraFill != nil ? 1.55 : 1
  let wish =
    (max(w, nw * 0.6) * nh).squareRoot() * 0.5 * (EYESCALE[kind] ?? 1.2) * (st.scale ?? 1) * big
  return st.mono ? wish : min(wish, spacing * 0.52 * (st.cap ?? 1) * big)
}

public func eyeShapePts(
  _ neutral: EyeNeutral, _ side: Double, _ kind: String, _ w: Double, _ h: Double,
  _ spacing: Double, _ st: EyeStyleSpec, _ wK: Double = 1, _ hK: Double = 1
) -> [Vec2] {
  // The user Width / Height, applied to STYLED eyes only — see the note in
  // src/engine/eyes.ts. A capsule already carries them through w and h.
  if kind == "capsule" { return outline(w, h) }
  guard let U = EYEUNIT[kind] else { return outline(w, h) }
  let r = eyeBase(neutral, side, w, spacing, kind, st)
  let nh = side < 0 ? neutral.heightLeft : neutral.heightRight
  let sy = min(1.15, h / (nh == 0 ? 1 : nh)) * (st.sy ?? 1)
  let sx = st.sx ?? 1
  var out = [Vec2](repeating: (0, 0), count: U.count)
  for i in 0..<U.count { out[i] = (U[i].0 * r * sx * wK, U[i].1 * r * sy * hK) }
  return out
}

public func eyePts(
  _ neutral: EyeNeutral, _ side: Double, _ eyeFrom: String, _ eyeTo: String, _ morph: Double,
  _ w: Double, _ h: Double, _ spacing: Double, _ st: EyeStyleSpec,
  _ wK: Double = 1, _ hK: Double = 1
) -> [Vec2] {
  let styled = st.sclera
  func rs(_ k: String) -> String {
    if k == "capsule", let s = styled { return s }
    return k
  }
  let from = rs(eyeFrom)
  let to = rs(eyeTo)
  if from == to { return eyeShapePts(neutral, side, to, w, h, spacing, st, wK, hK) }
  let t = morph
  let s = t * t * (3 - 2 * t)
  if s <= 0.002 { return eyeShapePts(neutral, side, from, w, h, spacing, st, wK, hK) }
  if s >= 0.998 { return eyeShapePts(neutral, side, to, w, h, spacing, st, wK, hK) }
  let p = eyeShapePts(neutral, side, from, w, h, spacing, st, wK, hK)
  let q = eyeShapePts(neutral, side, to, w, h, spacing, st, wK, hK)
  var out = [Vec2](repeating: (0, 0), count: p.count)
  for i in 0..<p.count {
    out[i] = (p[i].0 + (q[i].0 - p[i].0) * s, p[i].1 + (q[i].1 - p[i].1) * s)
  }
  return out
}
