import Foundation

private func buildToppers(_ detail: Double) -> [String: TopperSpec] {
  func N(_ n: Double) -> Int { return max(2, Int((n * detail).rounded())) }

  func qb(_ p0: Vec2, _ c: Vec2, _ p1: Vec2, _ n: Int, _ out: inout [Vec2]) {
    for i in 1...n {
      let t = Double(i) / Double(n)
      let u = 1 - t
      out.append(
        (
          u * u * p0.0 + 2 * u * t * c.0 + t * t * p1.0,
          u * u * p0.1 + 2 * u * t * c.1 + t * t * p1.1
        ))
    }
  }

  func z0(_ pts: [Vec2]) -> TopperLoop {
    return TopperLoop(pts: pts.map { ($0.0, $0.1, 0) }, hole: false)
  }

  func mirror(_ loop: TopperLoop) -> TopperLoop {
    return TopperLoop(pts: loop.pts.map { (-$0.0, $0.1, $0.2) }.reversed(), hole: loop.hole)
  }

  func disc(_ cx: Double, _ cy: Double, _ rx: Double, _ n: Double, _ ry: Double? = nil)
    -> TopperLoop
  {
    var pts: [Vec2] = []
    let m = N(n)
    for i in 0..<m {
      let a = (Double(i) / Double(m)) * Double.pi * 2
      pts.append((cx + rx * cos(a), cy + (ry ?? rx) * sin(a)))
    }
    return z0(pts)
  }

  func chain(_ start: [Vec2], _ segs: [(Vec2, Vec2, Vec2, Double)]) -> TopperLoop {
    var pts = start
    for s in segs { qb(s.0, s.1, s.2, N(s.3), &pts) }
    pts.removeLast()
    return z0(pts)
  }

  let catR = chain(
    [(31, -95), (85, -53)],
    [
      ((85, -53), (110, -100), (115, -158), 8),
      ((115, -158), (72, -118), (31, -95), 8),
    ])

  let hornR = chain(
    [(42, -96), (78, -70)],
    [
      ((78, -70), (106, -114), (88, -160), 8),
      ((88, -160), (64, -112), (42, -96), 8),
    ])

  let crown = z0([
    (-38, -100), (-32, -158), (-15, -132), (0, -166), (15, -132), (32, -158), (38, -100),
  ])

  let swoosh = chain(
    [(-30, -92)],
    [
      ((-30, -92), (-40, -170), (58, -168), 10),
      ((58, -168), (22, -132), (18, -98), 8),
    ])

  func haloLoop(_ Rr: Double, _ hole: Bool) -> TopperLoop {
    var pts: [Vec3] = []
    let m = N(40)
    for i in 0..<m {
      let a = (Double(i) / Double(m)) * Double.pi * 2
      let x = Rr * cos(a)
      let zc = Rr * sin(a)
      pts.append((x, -164 + zc * 0.375, zc * 0.927))
    }
    return TopperLoop(pts: pts, hole: hole)
  }

  let stem = chain(
    [(-4, -95)],
    [
      ((-4, -95), (-10, -124), (-3, -148), 6),
      ((-3, -148), (-2, -124), (4, -95), 6),
    ])

  let leafL = chain(
    [(-2, -144)],
    [
      ((-2, -144), (-28, -140), (-42, -168), 6),
      ((-42, -168), (-18, -176), (-2, -144), 6),
    ])

  let leafR = chain(
    [(0, -146)],
    [
      ((0, -146), (20, -142), (30, -164), 5),
      ((30, -164), (8, -172), (0, -146), 5),
    ])

  var lib: [String: TopperSpec] = [:]
  lib["catEars"] = TopperSpec(
    id: "catEars", label: "Cat ears", loops: [catR, mirror(catR)], thickness: 26)
  lib["bearEars"] = TopperSpec(
    id: "bearEars", label: "Bear ears",
    loops: [disc(73, -100, 36, 26), mirror(disc(73, -100, 36, 26))], thickness: 30)
  lib["crown"] = TopperSpec(id: "crown", label: "Crown", loops: [crown], thickness: 34)
  lib["devilHorns"] = TopperSpec(
    id: "devilHorns", label: "Devil horns", loops: [hornR, mirror(hornR)], thickness: 22)
  lib["halo"] = TopperSpec(
    id: "halo", label: "Halo", loops: [haloLoop(58, false), haloLoop(45, true)], thickness: 0)
  lib["swoosh"] = TopperSpec(id: "swoosh", label: "Swoosh", loops: [swoosh], thickness: 18)
  lib["sprout"] = TopperSpec(
    id: "sprout", label: "Sprout", loops: [stem, leafL, leafR], thickness: 12)
  return lib
}

private var libCache: [Double: [String: TopperSpec]] = [:]

public func topperLibrary(_ detail: Double = 1) -> [String: TopperSpec] {
  if let hit = libCache[detail] { return hit }
  let lib = buildToppers(detail)
  libCache[detail] = lib
  return lib
}

public func topperById(_ id: String, _ detail: Double = 1) -> TopperSpec? {
  if id == "none" { return nil }
  return topperLibrary(detail)[id]
}
