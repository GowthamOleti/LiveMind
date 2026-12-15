import Foundation

public let R: Double = 120
public let F: Double = 620

public typealias Vec2 = (Double, Double)
public typealias Vec3 = (Double, Double, Double)
public typealias Quat = (Double, Double, Double, Double)

@inline(__always)
public func qmul(_ a: Quat, _ b: Quat) -> Quat {
  return (
    a.3 * b.0 + a.0 * b.3 + a.1 * b.2 - a.2 * b.1,
    a.3 * b.1 - a.0 * b.2 + a.1 * b.3 + a.2 * b.0,
    a.3 * b.2 + a.0 * b.1 - a.1 * b.0 + a.2 * b.3,
    a.3 * b.3 - a.0 * b.0 - a.1 * b.1 - a.2 * b.2
  )
}

public func quatFromEuler(_ hx: Double, _ hy: Double, _ hz: Double) -> Quat {
  let d = Double.pi / 360
  let qx: Quat = (sin(hx * d), 0, 0, cos(hx * d))
  let qy: Quat = (0, sin(hy * d), 0, cos(hy * d))
  let qz: Quat = (0, 0, sin(hz * d), cos(hz * d))
  return qmul(qmul(qz, qx), qy)
}

@inline(__always)
public func rotQ(_ q: Quat, _ p: Vec3) -> Vec3 {
  let qx = q.0, qy = q.1, qz = q.2, w = q.3
  let tx = 2 * (qy * p.2 - qz * p.1)
  let ty = 2 * (qz * p.0 - qx * p.2)
  let tz = 2 * (qx * p.1 - qy * p.0)
  return (
    p.0 + w * tx + (qy * tz - qz * ty),
    p.1 + w * ty + (qz * tx - qx * tz),
    p.2 + w * tz + (qx * ty - qy * tx)
  )
}

public func project(_ p: Vec3, _ persp: Double) -> (Double, Double, Double, Double) {
  var denom = F - p.2 * persp
  if abs(denom) < 1e-4 { denom = 1e-4 }
  let sc = F / denom
  return (p.0 * sc, p.1 * sc, p.2, sc)
}

public func ease(_ name: String, _ p: Double) -> Double {
  if name == "snappy" { return 1 - pow(1 - p, 3) }
  if name == "spring" { return 1 - exp(-6 * p) * cos(8 * p) }
  return p * p * (3 - 2 * p)
}

// The hash is integer arithmetic on purpose: `fract(sin(v) * 43758.5453)` would
// amplify a last-bit `sin` disagreement between Swift and V8 by ~44000 into a
// different animation. RULES.md §2.

private let HASH_Q: Double = 1024

@inline(__always)
private func mix32(_ k: Int32) -> UInt32 {
  var h = UInt32(bitPattern: k)
  h ^= h >> 16
  h = h &* 0x85eb_ca6b
  h ^= h >> 13
  h = h &* 0xc2b2_ae35
  h ^= h >> 16
  return h
}

/// `floor(x + 0.5)` then a JS-style `| 0`: Swift's `rounded()` breaks ties away
/// from zero and JavaScript's rounds toward +infinity, so the tie case has to be
/// written out rather than left to either language's default.
@inline(__always)
private func jsInt32(_ v: Double) -> Int32 {
  let f = (v * HASH_Q + 0.5).rounded(.down)
  if !f.isFinite { return 0 }
  let wrapped = f.truncatingRemainder(dividingBy: 4294967296)
  var u = wrapped < 0 ? wrapped + 4294967296 : wrapped
  if u >= 2147483648 { u -= 4294967296 }
  return Int32(u)
}

public func hash01(_ v: Double) -> Double {
  return Double(mix32(jsInt32(v))) / 4294967296
}

public func hash(_ v: Double) -> Double {
  return hash01(v) * 2 - 1
}

public func sn(_ t: Double, _ axis: Double, _ seed: Double, _ interval: Double) -> Double {
  let step = (t / interval).rounded(.down)
  let f = t / interval - step
  let s = f * f * (3 - 2 * f)
  let a = hash(step + axis * 61.7 + seed)
  let b = hash(step + 1 + axis * 61.7 + seed)
  return a + (b - a) * s
}

public func sacc(_ t: Double, _ axis: Double, _ seed: Double) -> Double {
  let step = (t / 1100).rounded(.down)
  var f = (t - step * 1100) / 140
  if f > 1 { f = 1 }
  let s = f * f * (3 - 2 * f)
  let a = hash(step - 1 + axis * 61.7 + 17.29 + seed)
  let b = hash(step + axis * 61.7 + 17.29 + seed)
  return a + (b - a) * s
}

/// Coordinate quantizers. `floor(x + 0.5)` for the same reason as `jsInt32`.
@inline(__always)
public func q1(_ v: Double) -> Double { return (v * 10 + 0.5).rounded(.down) / 10 }
@inline(__always)
public func q2(_ v: Double) -> Double { return (v * 100 + 0.5).rounded(.down) / 100 }
/// The group transform's scale, and opacity.
@inline(__always)
public func q3(_ v: Double) -> Double { return (v * 1000 + 0.5).rounded(.down) / 1000 }

// --- colour ----------------------------------------------------------------

private func hex2(_ v: Double) -> String {
  let n = Int(max(0, min(255, v)).rounded())
  return String(format: "%02x", n)
}

public func mixHex(_ a: String, _ b: String, _ amt: Double) -> String {
  let A = Int(a.dropFirst(), radix: 16) ?? 0
  let B = Int(b.dropFirst(), radix: 16) ?? 0
  let ar = Double((A >> 16) & 255), ag = Double((A >> 8) & 255), ab = Double(A & 255)
  let br = Double((B >> 16) & 255), bg = Double((B >> 8) & 255), bb = Double(B & 255)
  return "#" + hex2(ar + (br - ar) * amt) + hex2(ag + (bg - ag) * amt) + hex2(ab + (bb - ab) * amt)
}
