// Does the head hide this point?
//
// Transcription of src/engine/occlude.ts. Every expression is the same
// expression, including the ones that could have been written more idiomatically:
// `(x*x + y*y + z*z).squareRoot()` rather than `hypot`, because V8's hypot
// rescales its arguments and Swift's does not, and the fixed loop counts rather
// than "iterate until close enough", because a trip count two platforms can
// disagree about is exactly what RULES.md §2 forbids.
//
// Read the TS file for why any of this exists. In short: the body is one nonzero
// path with the topper welded into it, which needs no depth test while the two
// share a fill and needs one the moment the topper has a colour of its own.

import Foundation

/// The head, plus where the camera is, in UNSTRETCHED head space.
public struct Occluder {
  public var tab: [Double]
  public var depth: Double
  /// The solid's outer bound — outside it a sight-line cannot touch the head.
  public var rmax: Double
  public var cam: Vec3
}

public func makeOccluder(
  _ tab: [Double], _ depth: Double, _ q: Quat, _ persp: Double,
  _ bx: Double, _ by: Double, _ bz: Double
) -> Occluder {
  let qi: Quat = (-q.0, -q.1, -q.2, q.3)
  let c = rotQ(qi, (0, 0, F / persp))
  var rmax = depth
  for v in tab where v > rmax { rmax = v }
  return Occluder(
    tab: tab, depth: depth, rmax: rmax, cam: (c.0 / bx, c.1 / by, c.2 / bz))
}

/// Rim radius at an azimuth. The same interpolation `buildMeridians` uses.
private func rimAt(_ tab: [Double], _ angle: Double) -> Double {
  let n = tab.count
  var x = (angle / (Double.pi * 2)) * Double(n)
  x = x.truncatingRemainder(dividingBy: Double(n))
  if x < 0 { x += Double(n) }
  let i = Int(x.rounded(.down))
  let f = x - Double(i)
  let A = tab[i % n]
  let B = tab[(i + 1) % n]
  return A + (B - A) * f
}

/// Distance from the head's centre to its surface along the unit direction n.
private func headRadius(_ o: Occluder, _ nx: Double, _ ny: Double, _ nz: Double) -> Double {
  let hxy = (nx * nx + ny * ny).squareRoot()
  let rad = rimAt(o.tab, atan2(ny, nx))
  let k = rad / o.depth
  let den = (hxy * hxy + k * k * nz * nz).squareRoot()
  return den > 1e-9 ? rad / den : o.depth
}

/// How many places along a sight-line are asked whether the head is there. One
/// is exact for a round head and wrong on a star — see occlude.ts.
private let RAY_SAMPLES = 13

/// How far clear of the head the sight-line from `p` to the camera passes.
/// Negative means the head is in the way. `dir` receives the direction that
/// fixes it — the worst sample's gradient, so one Newton step from the silhouette.
private func probe(
  _ o: Occluder, _ px: Double, _ py: Double, _ pz: Double, _ dir: inout Vec3
) -> Double {
  var dx = o.cam.0 - px
  var dy = o.cam.1 - py
  var dz = o.cam.2 - pz
  let dl = (dx * dx + dy * dy + dz * dz).squareRoot()
  if dl > 1e-9 {
    dx /= dl
    dy /= dl
    dz /= dl
  }
  var t0 = -(px * dx + py * dy + pz * dz)
  if t0 < 0 {
    t0 = 0
  } else if t0 > dl {
    t0 = dl
  }
  let cx = px + dx * t0
  let cy = py + dy * t0
  let cz = pz + dz * t0
  let cl = (cx * cx + cy * cy + cz * cz).squareRoot()
  let half = cl < o.rmax ? (o.rmax * o.rmax - cl * cl).squareRoot() : 0

  // Bit-identical early-out: a sight-line that misses the bounding sphere would
  // put all 13 samples on the closest approach. See occlude.ts.
  let count = half == 0 ? 1 : RAY_SAMPLES

  var worst: Double = 0
  var found = false
  for i in 0..<count {
    var t = t0 + (half == 0 ? 0 : ((Double(i) * 2) / Double(RAY_SAMPLES - 1) - 1) * half)
    if t < 0 {
      t = 0
    } else if t > dl {
      t = dl
    }
    let ax = px + dx * t
    let ay = py + dy * t
    let az = pz + dz * t
    let al = (ax * ax + ay * ay + az * az).squareRoot()
    if al < 1e-9 {
      dir = (0, 0, 0)
      return -o.depth
    }
    let nx = ax / al
    let ny = ay / al
    let nz = az / al
    let c = al - headRadius(o, nx, ny, nz)
    if !found || c < worst {
      found = true
      worst = c
      dir = (nx, ny, nz)
    }
  }
  return worst
}

private let PUSH_STEPS = 3
private let COLOUR_EDGE: Double = 8

/// Split any edge longer than `COLOUR_EDGE` into equal pieces. Colour only —
/// the body's union keeps the authored point counts exactly.
public func densify(_ p: [Vec3]) -> [Vec3] {
  let n = p.count
  var need = false
  for i in 0..<n {
    let a = p[i]
    let b = p[i + 1 == n ? 0 : i + 1]
    let dx = b.0 - a.0, dy = b.1 - a.1, dz = b.2 - a.2
    if dx * dx + dy * dy + dz * dz > COLOUR_EDGE * COLOUR_EDGE {
      need = true
      break
    }
  }
  if !need { return p }
  var out: [Vec3] = []
  out.reserveCapacity(n * 2)
  for i in 0..<n {
    let a = p[i]
    let b = p[i + 1 == n ? 0 : i + 1]
    out.append(a)
    let dx = b.0 - a.0, dy = b.1 - a.1, dz = b.2 - a.2
    let len = (dx * dx + dy * dy + dz * dz).squareRoot()
    let k = Int((len / COLOUR_EDGE).rounded(.up))
    if k > 1 {
      for s in 1..<k {
        let u = Double(s) / Double(k)
        out.append((a.0 + dx * u, a.1 + dy * u, a.2 + dz * u))
      }
    }
  }
  return out
}

/// The part of a posed topper loop you can actually see.
///
/// Returns `p` unchanged when nothing is hidden, `nil` when nothing is visible,
/// and otherwise a copy with every hidden vertex pushed onto the head's
/// silhouette. The push is free in three dimensions — its direction is
/// perpendicular to the sight line, so it slides a vertex out to the limb without
/// moving it nearer the camera. See occlude.ts for why it is not restricted to the
/// loop's own plane, and what that restriction used to cost.
public func occludeLoop(_ o: Occluder, _ p: [Vec3]) -> [Vec3]? {
  let n = p.count
  var cl = [Double](repeating: 0, count: n)
  // The first pass's push direction, kept so the push does not begin by
  // re-probing a point the first pass just probed. See occlude.ts.
  var cd = [Vec3](repeating: (0, 0, 0), count: n)
  var hidden = 0
  var dir: Vec3 = (0, 0, 0)
  for i in 0..<n {
    let pt = p[i]
    cl[i] = probe(o, pt.0, pt.1, pt.2, &dir)
    if cl[i] < 0 { hidden += 1 }
    cd[i] = dir
  }
  if hidden == 0 { return p }
  if hidden == n { return nil }

  var out = [Vec3](repeating: (0, 0, 0), count: n)
  for i in 0..<n {
    if cl[i] >= 0 {
      out[i] = p[i]
      continue
    }
    var x = p[i].0
    var y = p[i].1
    var z = p[i].2
    // Step 0 spends the answer the first pass already paid for.
    x += cd[i].0 * -cl[i]
    y += cd[i].1 * -cl[i]
    z += cd[i].2 * -cl[i]
    var k = 1
    while k < PUSH_STEPS {
      let c = probe(o, x, y, z, &dir)
      if c >= 0 { break }
      let step = -c
      x += dir.0 * step
      y += dir.1 * step
      z += dir.2 * step
      k += 1
    }
    out[i] = (x, y, z)
  }
  return out
}
