import Foundation

private let DEG = Double.pi / 180

@inline(__always)
private func scaleN(_ n: Double, _ detail: Double) -> Int {
  return max(3, Int((n * detail).rounded()))
}

private func polar(_ fn: (Double) -> Double, _ n: Int) -> [Vec2] {
  var pts: [Vec2] = []
  pts.reserveCapacity(n)
  for i in 0..<n {
    let th = (Double(i) / Double(n)) * Double.pi * 2
    let r = fn(th)
    pts.append((r * cos(th), r * sin(th)))
  }
  return pts
}

private func roundedPoly(_ sides: Int, _ Rr: Double, _ cr: Double, _ rot: Double, _ detail: Double)
  -> [Vec2]
{
  let arcN = scaleN(6, detail)
  var vs: [Vec2] = []
  for i in 0..<sides {
    let a = rot + (Double(i) / Double(sides)) * Double.pi * 2
    vs.append((Rr * cos(a), Rr * sin(a)))
  }
  let t = cr / tan((Double.pi * Double(sides - 2)) / (2 * Double(sides)))
  var pts: [Vec2] = []
  for i in 0..<sides {
    let v = vs[i]
    let pv = vs[(i + sides - 1) % sides]
    let nv = vs[(i + 1) % sides]
    let dinx = v.0 - pv.0, diny = v.1 - pv.1
    let lin = (dinx * dinx + diny * diny).squareRoot()
    let doutx = nv.0 - v.0, douty = nv.1 - v.1
    let lout = (doutx * doutx + douty * douty).squareRoot()
    let p1: Vec2 = (v.0 - (dinx / lin) * t, v.1 - (diny / lin) * t)
    let p2: Vec2 = (v.0 + (doutx / lout) * t, v.1 + (douty / lout) * t)
    pts.append(p1)
    for k in 1..<arcN {
      let u = Double(k) / Double(arcN)
      let bx = p1.0 + (p2.0 - p1.0) * u
      let by = p1.1 + (p2.1 - p1.1) * u
      var bl = (bx * bx + by * by).squareRoot()
      if bl == 0 { bl = 1 }
      let target = (p1.0 * p1.0 + p1.1 * p1.1).squareRoot()
      let bulge =
        target + ((v.0 * v.0 + v.1 * v.1).squareRoot() - target) * sin(u * Double.pi) * 0.45
      pts.append(((bx / bl) * bulge, (by / bl) * bulge))
    }
    pts.append(p2)
  }
  return pts
}

private func se(_ a: Double, _ n: Double) -> (Double) -> Double {
  return { th in
    a / pow(pow(abs(cos(th)), n) + pow(abs(sin(th)), n), 1 / n)
  }
}

private func lobes(_ n: Int, _ d: Double, _ pr: Double, _ rot: Double, _ core: Double) -> (Double)
  -> Double
{
  return { th in
    var m = core
    for k in 0..<n {
      let a = th - (rot + (Double(k) / Double(n)) * Double.pi * 2)
      let s = d * sin(a)
      let c = d * cos(a)
      let disc = pr * pr - s * s
      if disc <= 0 { continue }
      let r = c + disc.squareRoot()
      if r > m { m = r }
    }
    return m
  }
}

// ---------------------------------------------------------------------------
// The ghost — design screen 16. The mirror of src/engine/ghost.ts.
//
// It lives in this file rather than in one of its own because
// MetalForge's `character/swift-engine.ts` names the Swift files it copies
// explicitly, and a new file would break its copy checker.
//
// Three separable pieces, and they are separate on purpose:
//   GHOSTPTS   the 20 authored control points (the silhouette)
//   flattenCR  the design's own Catmull-Rom -> cubic, sampled to a polyline
//   glide*     the side-to-side travel and the lean it produces
// ---------------------------------------------------------------------------

/// A dome of radius 88 centred at (0, -28), swept 180 degrees down to 0 in
/// 22.5-degree steps, then eleven hand-authored points down the right side,
/// across the hem and back up the left.
///
/// Written as the source's own LOOP rather than as twenty typed pairs, and that
/// is not stylistic. Index 0's y comes out -28.000000000000011 and index 4's x
/// comes out 5.3884459162483544e-15; both are harmless downstream, but a typed
/// table would silently disagree with the sheet in the last bits and
/// `npm run parity` compares at 1e-9. Do not "tidy" either value.
public let GHOSTPTS: [Vec2] = {
  var p: [Vec2] = []
  var a: Double = 180
  while a >= 0 {
    let r = (a * Double.pi) / 180
    p.append((88 * cos(r), -28 - 88 * sin(r)))
    a -= 22.5
  }
  p.append((87, 8))
  p.append((82, 44))
  p.append((70, 80))
  p.append((50, 100))
  p.append((26, 66))
  p.append((0, 103))
  p.append((-26, 66))
  p.append((-50, 100))
  p.append((-70, 80))
  p.append((-82, 44))
  p.append((-87, 8))
  return p
}()

/// Flatten the closed uniform Catmull-Rom through P into a polyline, `steps`
/// samples per span. The design emits the same curve as twenty cubic Beziers
/// with `c1 = p1 + (p2 - p0) / 6`, `c2 = p2 - (p3 - p1) / 6` — the standard
/// uniform Catmull-Rom in Bezier form — so sampling the cubic reproduces the
/// design's curve rather than approximating it.
///
/// s = 0 returns p1 exactly, so all twenty authored points survive verbatim at
/// indices 0, steps, 2*steps, ...
public func flattenCR(_ P: [Vec2], _ steps: Int) -> [Vec2] {
  let n = P.count
  var out: [Vec2] = []
  for i in 0..<n {
    let p0 = P[(i + n - 1) % n]
    let p1 = P[i]
    let p2 = P[(i + 1) % n]
    let p3 = P[(i + 2) % n]
    let c1x = p1.0 + (p2.0 - p0.0) / 6
    let c1y = p1.1 + (p2.1 - p0.1) / 6
    let c2x = p2.0 - (p3.0 - p1.0) / 6
    let c2y = p2.1 - (p3.1 - p1.1) / 6
    for j in 0..<steps {
      let sN = Double(j) / Double(steps)
      let u = 1 - sN
      let a = u * u * u
      let b = 3 * u * u * sN
      let c = 3 * u * sN * sN
      let d = sN * sN * sN
      out.append(
        (
          a * p1.0 + b * c1x + c * c2x + d * p2.0,
          a * p1.1 + b * c1y + c * c2y + d * p2.1
        ))
    }
  }
  return out
}

/// Samples per authored span. At detail 1 this is 3, giving 60 rim points — the
/// same order as every other body in the catalog.
public func ghostSteps(_ detail: Double) -> Int { return max(3, Int((3 * detail).rounded())) }

/// The rim, open and unclosed: `emitInto` wraps it and normalises winding.
public func ghostRim(_ detail: Double) -> [Vec2] {
  return flattenCR(GHOSTPTS, ghostSteps(detail))
}

// --- the glide -------------------------------------------------------------

/// One full there-and-back-and-settle, in milliseconds.
public let GLIDE_CYCLE_MS: Double = 10000

/// The four travel segments, as (start, end, from, to) with `from`/`to` in
/// units of `spec.glide.travel`. After the last one the character parks at
/// centre until the cycle wraps.
private let GLIDE_KEYS: [(Double, Double, Double, Double)] = [
  (0, 1400, 0, -1),
  (1400, 4200, -1, 1),
  (4200, 7000, 1, -1),
  (7000, 8600, -1, 0),
]

/// The design's own smoothstep. It is the ONLY interpolator here, per RULES.md §1.
private func io(_ p: Double) -> Double { return p * p * (3 - 2 * p) }

/// Displacement at time `t`, in units of `travel`.
public func glideX(_ t: Double) -> Double {
  var c = t.truncatingRemainder(dividingBy: GLIDE_CYCLE_MS)
  c = (c + GLIDE_CYCLE_MS).truncatingRemainder(dividingBy: GLIDE_CYCLE_MS)
  for (t0, t1, a, b) in GLIDE_KEYS {
    if c < t1 {
      let p = min(max((c - t0) / (t1 - t0), 0), 1)
      return a + (b - a) * io(p)
    }
  }
  return 0
}

/// Velocity at time `t`, in units of `travel` per millisecond — IN CLOSED FORM.
///
/// The design measures it instead (`v = (x - lastX) / (now - lastNow)`), which
/// makes the lean depend on when frames arrive; RULES.md §2 bans that outright.
/// Since x is a piecewise smoothstep and io'(p) = 6p(1-p), the derivative is
/// exact and free, and u(1-u) vanishes at both ends of every segment, so the
/// velocity is continuous across all four keyframes AND across the wrap.
public func glideV(_ t: Double) -> Double {
  var c = t.truncatingRemainder(dividingBy: GLIDE_CYCLE_MS)
  c = (c + GLIDE_CYCLE_MS).truncatingRemainder(dividingBy: GLIDE_CYCLE_MS)
  for (t0, t1, a, b) in GLIDE_KEYS {
    if c < t1 {
      let L = t1 - t0
      let u = min(max((c - t0) / L, 0), 1)
      return ((b - a) * 6 * u * (1 - u)) / L
    }
  }
  return 0
}

/// How hard the body leans, before the lag: the design's `clamp(v * 18, -1, 1)`.
/// It genuinely saturates — peak |v*18| is 1.35 in every segment — which is why
/// no closed form for the lagged value exists and the recurrence is run.
public let GLIDE_LEAN_GAIN: Double = 18
public func glideLeanTarget(_ t: Double, _ travel: Double) -> Double {
  let v = glideV(t) * travel
  return min(max(v * GLIDE_LEAN_GAIN, -1), 1)
}

/// One step of the lean's first-order lag, on the engine's FIXED grid.
///
/// The design writes `k += (target - k) * (1 - exp(-dt / 150))` with a
/// real-elapsed `dt`. Same time constant, same shape — but stepped at a fixed
/// 1000/240 ms so the result is a function of the clock and nothing else.
///
/// THE COEFFICIENT IS A DECIMAL LITERAL ON PURPOSE, in both ports: Swift, V8 and
/// Skia need not agree on `exp` in the last bit, and this is the one number both
/// ports must hold identically. Never recompute it as `1 - exp(-(1000/240)/150)`.
public let GLIDE_LAG: Double = 0.027395522883651657
public let GLIDE_SUBSTEP_MS: Double = 1000.0 / 240.0

/// Below this the lean reads as exactly zero — the design's own deadzone, and
/// what makes the parked segment perfectly still. Applied to the value READ,
/// never written back into the state.
public let GLIDE_DEADZONE: Double = 0.004

/// Bob is independent of the lean and is a plain sine on the same clock.
public let GLIDE_BOB_AMP: Double = 3.5
public let GLIDE_BOB_RATE: Double = 0.0016
/// Degrees of body roll at full lean.
public let GLIDE_LEAN_DEG: Double = 4
/// How far the eyes slide toward the direction of travel, in body units.
public let GLIDE_EYE_SLIDE: Double = 33
/// The glide fades in and out over this, so toggling never teleports.
public let GLIDE_FADE_MS: Double = 320

// --- the skirt -------------------------------------------------------------

/// Deform the twenty AUTHORED control points: the hem shears away from the
/// direction of travel and ripples as it goes.
///
/// Three things about this are load-bearing and were measured, not assumed:
///
///  1. It deforms the CONTROL POINTS and the caller re-flattens. Deforming the
///     already-flattened polyline gives a different curve — up to 6.9 units
///     apart — because the shear is nonlinear in y and the Catmull-Rom does not
///     commute with it.
///  2. It deforms the RIM ONLY, and `buildRings` then re-scales that one rim
///     through the depth, so the rings stay strictly nested (PORTING.md §2a).
///  3. Every test and every weight reads the ORIGINAL point, never the value
///     being written. `py` is updated before `px`; the shear feeds the ripple's
///     `px`; the last term reads the already-rippled `px`.
///
/// The `k != 0` guard is transcribed as written even though it is dead —
/// `sign(0)` is 0, so the term is `max(0, -20) = 0` anyway. Simplifying it in
/// one port and not the other is exactly how two ports drift apart.
///
/// `w` is the glide's own eased envelope. It multiplies every DISPLACEMENT — the
/// shear and all three ripple terms — and NOTHING else: never the geometry
/// factors `d2`/`wf`, and never `k` itself, because the lean still modulates the
/// ripple's amplitude exactly as the sheet does. At w = 1 this is bit-identical
/// to the sheet's `ghostTick`; at w = 0 it is the identity.
public func ghostSkirt(_ P: [Vec2], _ k: Double, _ t: Double, _ w: Double = 1) -> [Vec2] {
  let ak = abs(k)
  let sgn: Double = k > 0 ? 1 : (k < 0 ? -1 : 0)
  var out: [Vec2] = []
  for p in P {
    var px = p.0
    var py = p.1
    let d2 = max(0, py + 28) / 131
    px -= k * 54 * pow(d2, 1.25) * w
    if py > 40 {
      let wf = (py - 40) / 63
      let ph = t * 0.011 + p.0 * 0.05
      py += (3.5 + 9 * ak) * sin(ph) * wf * w
      px += (2 + 7 * ak) * sin(ph + 0.9) * wf * w
      if k != 0 { py -= ak * 0.3 * max(0, -sgn * px - 20) * wf * w }
    }
    out.append((px, py))
  }
  return out
}

/// The deformed rim, ready for buildRings.
///
/// `w` is the glide's own eased envelope — see `ghostSkirt`. Without it the
/// shear faded out but the RIPPLE did not (its amplitude is a constant, not a
/// function of the lean), so switching Gliding off relaxed the hem and then
/// popped it about a unit straight at the end of the fade.
public func ghostRimDeformed(_ detail: Double, _ k: Double, _ t: Double, _ w: Double = 1) -> [Vec2]
{
  return flattenCR(ghostSkirt(GHOSTPTS, k, t, w), ghostSteps(detail))
}

public func shapePoints(_ kind: String, _ args: ShapeArgs?, _ detail: Double = 1) -> [Vec2] {
  func N(_ n: Double) -> Int { return scaleN(n, detail) }

  if kind == "sun" {
    var pts: [Vec2] = []
    for i in 0..<24 {
      let th = (Double(i) / 24) * Double.pi * 2 - Double.pi / 2
      let r: Double = i % 2 == 0 ? 106 : 80
      pts.append((r * cos(th), r * sin(th)))
    }
    return pts
  }
  if kind == "flower" { return polar(lobes(5, 56, 50, -Double.pi / 2, 46), N(120)) }
  if kind == "clover" { return polar(lobes(4, 54, 52, -Double.pi / 4, 48), N(120)) }
  if kind == "heart" {
    let hN = N(96)
    var pts: [Vec2] = []
    for i in 0..<hN {
      let t = (Double(i) / Double(hN)) * Double.pi * 2
      let x = 16 * pow(sin(t), 3) * 6.8
      let y =
        -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)) * 6.8 + 10
      pts.append((x, y))
    }
    for _ in 0..<2 {
      let n = pts.count
      var next: [Vec2] = []
      next.reserveCapacity(n)
      for i in 0..<n {
        let a = pts[(i + n - 1) % n]
        let b = pts[i]
        let c = pts[(i + 1) % n]
        next.append((a.0 * 0.25 + b.0 * 0.5 + c.0 * 0.25, a.1 * 0.25 + b.1 * 0.5 + c.1 * 0.25))
      }
      pts = next
    }
    return pts
  }
  if kind == "hexagon" { return roundedPoly(6, 104, 20, -Double.pi / 2, detail) }
  if kind == "triangle" { return roundedPoly(3, 118, 24, -Double.pi / 2, detail) }
  if kind == "ghost" {
    // A dome plus a hand-authored hem, smoothed — see GHOSTPTS above. The only
    // body in the catalog whose authored form is a CURVE rather than a point
    // list, so it is flattened here rather than subdivided: at detail 1 it
    // returns the sheet's own twenty points with two samples between each.
    return ghostRim(detail)
  }
  if kind == "arch" {
    let aN = N(22)
    var pts: [Vec2] = [(-84, 104)]
    for i in 0...aN {
      let a = Double.pi - (Double(i) / Double(aN)) * Double.pi
      pts.append((84 * cos(a), -14 - 84 * sin(a)))
    }
    pts.append((84, 104))
    pts.append((78, 111))
    pts.append((-78, 111))
    return pts
  }
  if kind == "squircle" { return polar(se(96, 4), N(56)) }
  if kind == "blob" {
    let base = se(92, 3.2)
    return polar({ th in base(th) * (1 + 0.055 * sin(5 * th + 1.7) + 0.04 * sin(3 * th + 0.4)) }, N(64))
  }
  if kind == "cloud" { return polar(lobes(3, 46, 58, -Double.pi / 2, 50), N(110)) }
  if kind == "ellipse" {
    let a = args!.a
    let b = args!.b
    return polar(
      { th in (a * b) / (pow(b * cos(th), 2) + pow(a * sin(th), 2)).squareRoot() }, N(56))
  }
  return polar({ _ in 100 }, N(56))
}

private func ringLevels(_ dense: Bool, _ detail: Double) -> [Double] {
  if detail <= 1 {
    return dense
      ? [
        0, 0.17, -0.17, 0.32, -0.32, 0.45, -0.45, 0.57, -0.57, 0.68, -0.68, 0.78, -0.78, 0.87,
        -0.87, 0.94, -0.94,
      ]
      : [0, 0.24, -0.24, 0.45, -0.45, 0.62, -0.62, 0.78, -0.78, 0.91, -0.91]
  }
  let n = max(2, Int(((dense ? 8.0 : 5.0) * detail).rounded()))
  var out: [Double] = [0]
  for k in 1...n {
    let u = sin((Double(k) / Double(n)) * 70 * DEG)
    out.append(u)
    out.append(-u)
  }
  return out
}

private func meridianLevels(_ detail: Double) -> [Double] {
  if detail <= 1 {
    return [-0.97, -0.9, -0.8, -0.68, -0.54, -0.38, -0.2, 0, 0.2, 0.38, 0.54, 0.68, 0.8, 0.9, 0.97]
  }
  let n = max(3, Int((7 * detail).rounded()))
  var out: [Double] = []
  var k = n
  while k >= 1 {
    out.append(-sin((Double(k) / Double(n)) * 76 * DEG))
    k -= 1
  }
  out.append(0)
  for k in 1...n { out.append(sin((Double(k) / Double(n)) * 76 * DEG)) }
  return out
}

public func buildRings(_ rim: [Vec2], _ depth: Double, _ dense: Bool, _ detail: Double = 1)
  -> [[Vec3]]
{
  let levels = ringLevels(dense, detail)
  let step = max(1, Int((Double(rim.count) / (64 * detail)).rounded(.up)))
  var base: [Vec2] = []
  var i = 0
  while i < rim.count {
    base.append(rim[i])
    i += step
  }
  return levels.map { u in
    let c = max(0, 1 - u * u).squareRoot()
    let z = depth * u
    return base.map { (($0.0 * c, $0.1 * c, z)) }
  }
}

public func radiusTable(_ rim: [Vec2], _ n: Int) -> [Double] {
  var tab = [Double](repeating: 0, count: n)
  let m = rim.count
  for k in 0..<n {
    let a = (Double(k) / Double(n)) * Double.pi * 2
    let dx = cos(a), dy = sin(a)
    var best: Double = 0
    for i in 0..<m {
      let p = rim[i]
      let q = rim[(i + 1) % m]
      let ex = q.0 - p.0, ey = q.1 - p.1
      let den = dx * ey - dy * ex
      if abs(den) < 1e-9 { continue }
      let t = (p.0 * ey - p.1 * ex) / den
      let s = (p.0 * dy - p.1 * dx) / den
      if t > best && s >= -1e-6 && s <= 1 + 1e-6 { best = t }
    }
    tab[k] = best
  }
  return tab
}

public func buildMeridians(_ tab: [Double], _ depth: Double, _ count: Int, _ detail: Double = 1)
  -> [[Vec3]]
{
  let us = meridianLevels(detail)
  let n = tab.count
  func at(_ a: Double) -> Double {
    var x = (a / (Double.pi * 2)) * Double(n)
    x = x.truncatingRemainder(dividingBy: Double(n))
    if x < 0 { x += Double(n) }
    let i = Int(x.rounded(.down))
    let f = x - Double(i)
    let A = tab[i % n]
    let B = tab[(i + 1) % n]
    return A + (B - A) * f
  }
  var out: [[Vec3]] = []
  for k in 0..<count {
    let al = (Double(k) / Double(count)) * Double.pi
    let ca = cos(al), sa = sin(al)
    let r1 = at(al)
    let r2 = at(al + Double.pi)
    var loop: [Vec3] = [(0, 0, -depth)]
    for u in us {
      let c = (1 - u * u).squareRoot()
      loop.append((r1 * c * ca, r1 * c * sa, depth * u))
    }
    loop.append((0, 0, depth))
    for u in us.reversed() {
      let c = (1 - u * u).squareRoot()
      loop.append((-r2 * c * ca, -r2 * c * sa, depth * u))
    }
    out.append(loop)
  }
  return out
}
