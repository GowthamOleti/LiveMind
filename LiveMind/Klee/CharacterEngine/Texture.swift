import Foundation

// The texture machinery — a transcription of src/engine/texture.ts, number for
// number. The nine textures themselves are in Textures.swift, and they are a
// transcription of src/registry/textures.ts in the same way.
//
// WHY IT IS 3D AND NOT A PATTERN FILL. A repeating tile is painted in SCREEN
// space, so it slides across a face that is rotating underneath it and the
// character reads as a ball behind wallpaper. Everything here lives on the
// head's own surface, so it turns with it, foreshortens toward the limb and
// goes round the back.
//
// WHY A GOLDBERG POLYHEDRON. A lat/long hexagon grid has a pole, and a
// character that can be dragged fully over shows it. Subdividing an
// icosahedron and taking the DUAL gives hexagons everywhere and exactly twelve
// pentagons — the same tiling a football has, for the same reason.

/// One cell of the shell: its outward unit normal, and its ring of vertices,
/// both on the UNIT sphere. Scaling to a body happens per frame.
public struct ShellCell {
  public let n: Vec3
  public let v: [Vec3]
}

private let PHI = (1 + 5.0.squareRoot()) / 2

@inline(__always)
private func nrm(_ x: Double, _ y: Double, _ z: Double) -> Vec3 {
  let l = (x * x + y * y + z * z).squareRoot()
  return (x / l, y / l, z / l)
}

/// The golden-ratio icosahedron and its twenty faces, in the source's own
/// order — the order decides which twelve cells end up as pentagons, so it is
/// not free to be tidied.
private let ICO_V: [Vec3] = [
  (-1, PHI, 0), (1, PHI, 0), (-1, -PHI, 0), (1, -PHI, 0),
  (0, -1, PHI), (0, 1, PHI), (0, -1, -PHI), (0, 1, -PHI),
  (PHI, 0, -1), (PHI, 0, 1), (-PHI, 0, -1), (-PHI, 0, 1),
].map { nrm($0.0, $0.1, $0.2) }

private let ICO_F: [(Int, Int, Int)] = [
  (0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11),
  (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
  (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9),
  (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1),
]

// Welding the seams. The design sheet welds shared-edge points by PRINTING
// them (`toFixed(3)`), which is a rounding boundary rather than a tolerance: a
// pair that straddles one fails to weld, both copies fail the `>= 5` test below
// and a cell goes missing. So this is a spatial hash on a 1e-3 grid, probing
// the 27 neighbouring cells. It cannot over-weld — the closest DISTINCT lattice
// points at these frequencies are ~0.03 apart. See the long note in
// src/engine/texture.ts.
private let WELD: Double = 1e-3

/// `floor(x + 0.5)`, which IS JavaScript's `Math.round` for every finite input.
///
/// Swift's `.rounded()` breaks a tie away from zero and JavaScript's breaks it
/// toward +infinity, so the two disagree on every negative half-integer —
/// `Math.round(-2.5)` is -2 and `(-2.5).rounded()` is -3. That would file a
/// corner in a different weld bucket and drop or merge a cell. No half-tie
/// occurs at any frequency this reaches (measured: 0 in 92,160 calls at F=16),
/// so this is latent rather than live — but `Math.swift` spells the same trap
/// out longhand for the hash and for `q1`/`q3`, and this was the one place the
/// lesson had not been applied.
@inline(__always)
private func gi(_ v: Double) -> Int { return Int((v / WELD + 0.5).rounded(.down)) }

private struct GridKey: Hashable {
  let x: Int
  let y: Int
  let z: Int
}

@inline(__always)
private func weldKey<V>(_ map: [GridKey: V], _ p: Vec3) -> GridKey {
  let x = gi(p.0), y = gi(p.1), z = gi(p.2)
  let own = GridKey(x: x, y: y, z: z)
  // The exact cell first, and it answers most calls: every corner is reached
  // six times and only the boundary-straddling minority needs the neighbours.
  if map[own] != nil { return own }
  for dx in -1...1 {
    for dy in -1...1 {
      for dz in -1...1 {
        if dx == 0 && dy == 0 && dz == 0 { continue }
        let k = GridKey(x: x + dx, y: y + dy, z: z + dz)
        if map[k] != nil { return k }
      }
    }
  }
  return own
}

/// The engine's own hash, reached from FILE scope.
///
/// `TexCtx.hash` shadows the free `hash` inside the class, and the obvious
/// disambiguation — `CharacterEngine.hash(x)` — compiles in this package and
/// fails in a DOWNLOAD, where these files are dropped straight into an app
/// target and there is no module of that name. `npm run ios:build` is the only
/// thing in the repo that can see that difference, and it is the second time it
/// has caught one; see the note on `configLiteral` field order.
@inline(__always)
private func engineHash(_ v: Double) -> Double { return hash(v) }

private var shellCache: [Int: [ShellCell]] = [:]

/// The dual of a subdivided icosahedron, on the unit sphere. `freq` is the
/// sheet's `F`; it yields `10 * freq^2 + 2` cells.
public func goldbergShell(_ freq: Int) -> [ShellCell] {
  let f = max(2, freq)
  if let hit = shellCache[f] { return hit }

  struct Corner {
    var n: Vec3
    var c: [Vec3]
  }
  var corners: [GridKey: Corner] = [:]
  var order: [GridKey] = []

  func add(_ v: Vec3, _ c: Vec3) {
    let k = weldKey(corners, v)
    if corners[k] == nil {
      corners[k] = Corner(n: v, c: [])
      order.append(k)
    }
    corners[k]!.c.append(c)
  }

  let fd = Double(f)
  for face in ICO_F {
    let A = ICO_V[face.0], B = ICO_V[face.1], C = ICO_V[face.2]
    func at(_ i: Int, _ j: Int) -> Vec3 {
      let id = Double(i), jd = Double(j)
      return nrm(
        A.0 + (B.0 - A.0) * id / fd + (C.0 - A.0) * jd / fd,
        A.1 + (B.1 - A.1) * id / fd + (C.1 - A.1) * jd / fd,
        A.2 + (B.2 - A.2) * id / fd + (C.2 - A.2) * jd / fd)
    }
    func cent(_ p: Vec3, _ q: Vec3, _ r: Vec3) -> Vec3 {
      return nrm(p.0 + q.0 + r.0, p.1 + q.1 + r.1, p.2 + q.2 + r.2)
    }
    for i in 0..<f {
      for j in 0..<(f - i) {
        let p00 = at(i, j), p10 = at(i + 1, j), p01 = at(i, j + 1)
        let c1 = cent(p00, p10, p01)
        add(p00, c1)
        add(p10, c1)
        add(p01, c1)
        if i + j < f - 1 {
          let p11 = at(i + 1, j + 1)
          let c2 = cent(p10, p11, p01)
          add(p10, c2)
          add(p11, c2)
          add(p01, c2)
        }
      }
    }
  }

  // Insertion order, not the dictionary's — a Swift Dictionary has no order at
  // all, and the cell list has to be the same sequence every run and on every
  // platform or two ports disagree about nothing at all.
  var cells: [ShellCell] = []
  for key in order {
    let e = corners[key]!
    if e.c.count < 5 { continue }
    let n = e.n
    let ref: Vec3 = abs(n.1) < 0.9 ? (0, 1, 0) : (1, 0, 0)
    let ex = nrm(
      ref.1 * n.2 - ref.2 * n.1, ref.2 * n.0 - ref.0 * n.2, ref.0 * n.1 - ref.1 * n.0)
    let ey: Vec3 = (
      n.1 * ex.2 - n.2 * ex.1, n.2 * ex.0 - n.0 * ex.2, n.0 * ex.1 - n.1 * ex.0
    )
    var seen: [GridKey: Bool] = [:]
    var uniq: [Vec3] = []
    for c in e.c {
      let k = weldKey(seen, c)
      if seen[k] == nil {
        seen[k] = true
        uniq.append(c)
      }
    }
    func ang(_ p: Vec3) -> Double {
      return atan2(
        p.0 * ey.0 + p.1 * ey.1 + p.2 * ey.2, p.0 * ex.0 + p.1 * ex.1 + p.2 * ex.2)
    }
    uniq.sort { ang($0) < ang($1) }
    cells.append(ShellCell(n: n, v: uniq))
  }

  shellCache[f] = cells
  return cells
}

/// How far OUTSIDE the body the shell sits.
///
/// A shell tucked under the silhouette shows its own LIMB, and a limb is where
/// cells foreshorten to slivers and their strokes pile into solid ink. On a
/// ball that reads as a drawn outline; on a squircle or a flower the circular
/// limb cuts across the face. Sitting proud puts it outside the silhouette,
/// where the body clip removes it. See the long note in src/engine/texture.ts.
public let SHELL_PROUD: Double = 1.09

/// How many segments a disc is drawn with. RULES.md §1: no curves.
private let DISC_SEGMENTS = 16

/// One layer's geometry as it is being built. A class, so a builder can hand
/// the same sink to several calls without `inout` threading.
public final class TexSink {
  public var pts: [Double] = []
  public var ends: [Int] = []
  public init() {}
  public var outline: Outline? {
    return ends.isEmpty ? nil : Outline(pts: pts, ends: ends)
  }
}

/// What a texture's `build` is handed. Every primitive the nine use and no
/// others — the sheet also carries `cap`, `shrink`, `lit` and `band`, and not
/// one of textures 1-9 calls them.
///
/// Nothing here decides a colour: those are the layer SPEC's, read once per
/// frame in `computeFrame`. A builder places geometry and nothing else.
public final class TexCtx {
  /// Seconds, off the engine's own fixed-step clock.
  public let t: Double
  private let q: Quat
  private let persp: Double
  private let rim: [Double]
  private let rk: Double
  private let bx: Double
  private let by: Double
  private let sz: Double
  private let density: Double

  public init(
    q: Quat, persp: Double, rim: [Double], rk: Double, bx: Double, by: Double,
    sz: Double, t: Double, density: Double
  ) {
    self.q = q
    self.persp = persp
    self.rim = rim
    self.rk = rk
    self.bx = bx
    self.by = by
    self.sz = sz
    self.t = t
    self.density = density
  }

  public func cells(_ f: Int) -> [ShellCell] {
    return goldbergShell(max(2, Int((Double(f) * density).rounded())))
  }

  /// A point on the unit sphere from latitude and longitude — the sheet's own
  /// axis convention: y is up, longitude sweeps x/z.
  @inline(__always)
  public func sp(_ lat: Double, _ lon: Double) -> Vec3 {
    return (cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
  }

  /// The sheet's own five-term sine noise. Verbatim, constants included.
  @inline(__always)
  public func noise(_ v: Vec3, _ s: Double) -> Double {
    return sin(v.0 * s + 1.7) + sin(v.1 * s * 1.21 + 4.2) + sin(v.2 * s * 0.87 + 2.1)
      + 0.8 * sin((v.0 + v.2) * s * 1.6) + 0.7 * sin((v.1 - v.0) * s * 1.35)
  }

  /// Deterministic randomness in [-1, 1) — the engine's integer mixer, NOT the
  /// sheet's `fract(sin(x) * 43758)`. RULES.md §2.
  @inline(__always)
  public func hash(_ x: Double) -> Double { return engineHash(x) }

  /// The sheet's own latitude clamp.
  @inline(__always)
  public func cl(_ x: Double) -> Double { return max(-1.42, min(1.42, x)) }

  /// The body's rim radius in a direction, interpolated between samples.
  /// Nearest-sample would quantize the silhouette to one-degree steps, and on a
  /// squircle's corner that is a visible stair in the weave.
  @inline(__always)
  private func rimAt(_ x: Double, _ y: Double) -> Double {
    let n = rim.count
    var a = atan2(y, x) / (Double.pi * 2)
    a -= a.rounded(.down)
    let f = a * Double(n)
    let i = Int(f.rounded(.down))
    let tt = f - Double(i)
    let r0 = rim[i % n], r1 = rim[(i + 1) % n]
    return (r0 + (r1 - r0) * tt) * rk
  }

  /// z of the rotated outward normal at a unit-sphere direction. The
  /// local-radius inverse-scale — exact on a circular rim, and off by a
  /// `dRim/dTheta` term elsewhere, which is harmless because SHELL_PROUD has
  /// already put the limb outside the silhouette.
  @inline(__always)
  private func facing(_ v: Vec3) -> Double {
    let R = rimAt(v.0, v.1)
    let n0 = v.0 / (R * bx), n1 = v.1 / (R * by), n2 = v.2 / sz
    let l = (n0 * n0 + n1 * n1 + n2 * n2).squareRoot()
    let p = rotQ(q, (n0, n1, n2))
    return l == 0 ? p.2 : p.2 / l
  }

  /// Screen x, y and the perspective scale at a unit-sphere direction.
  @inline(__always)
  private func projectDir(_ v: Vec3) -> (Double, Double, Double) {
    let R = rimAt(v.0, v.1)
    let p = rotQ(q, (v.0 * R * bx, v.1 * R * by, v.2 * sz))
    var den = F - p.2 * persp
    if den < 1e-4 && den > -1e-4 { den = 1e-4 }
    let sc = F / den
    return (p.0 * sc, p.1 * sc, sc)
  }

  /// A closed polygon. `n` is the surface normal to cull against; without one
  /// the average facing of the vertices is used, which is what the sheet does
  /// for its grid quads.
  public func poly(_ out: TexSink, _ verts: [Vec3], _ n: Vec3? = nil) {
    if let n = n {
      if facing(n) < -0.04 { return }
    } else {
      var z = 0.0
      for v in verts { z += facing(v) }
      if z / Double(verts.count) < -0.02 { return }
    }
    for v in verts {
      let p = projectDir(v)
      out.pts.append(q1(p.0))
      out.pts.append(q1(p.1))
    }
    out.ends.append(out.pts.count >> 1)
  }

  /// A polyline, split wherever it passes behind the limb. Hidden runs go to
  /// `backOut` when one is given — that is how a wireframe shows its own far
  /// side dimly instead of just stopping.
  public func line(_ out: TexSink, _ pts: [Vec3], _ closed: Bool, _ backOut: TexSink? = nil) {
    let n = pts.count
    let lim = closed ? n : n - 1
    // A run only becomes a subpath once it has two points. A single visible
    // point between two hidden ones is a zero-length stroke, which round caps
    // would draw as a dot the sheet never put there — so it is rolled back.
    var fRun = 0
    var bRun = 0
    func close(_ sink: TexSink?, _ len: Int) -> Int {
      if let sink = sink {
        if len > 1 {
          sink.ends.append(sink.pts.count >> 1)
        } else if len == 1 {
          sink.pts.removeLast(2)
        }
      }
      return 0
    }
    var i = 0
    while i <= lim {
      let v = pts[i % n]
      let p = projectDir(v)
      if facing(v) > 0.02 {
        bRun = close(backOut, bRun)
        out.pts.append(q1(p.0))
        out.pts.append(q1(p.1))
        fRun += 1
      } else {
        fRun = close(out, fRun)
        if let backOut = backOut {
          backOut.pts.append(q1(p.0))
          backOut.pts.append(q1(p.1))
          bRun += 1
        }
      }
      i += 1
    }
    _ = close(out, fRun)
    _ = close(backOut, bRun)
  }

  /// A small disc on the surface, as a polygon.
  public func disc(_ out: TexSink, _ c: Vec3, _ rad: Double) {
    let f = facing(c)
    if f < 0.08 { return }
    let p = projectDir(c)
    // Sized off the body's radius WHERE THE DOT IS, not off one number for the
    // whole character.
    let local = rimAt(c.0, c.1) * (bx + by) * 0.5
    // The sheet's own size law: the perspective scale, then a fade toward the
    // limb so a dot does not stay full width as it turns away.
    let r = rad * local * p.2 * (0.4 + 0.6 * f)
    if r < 0.3 { return }
    for i in 0..<DISC_SEGMENTS {
      let a = Double(i) / Double(DISC_SEGMENTS) * Double.pi * 2
      out.pts.append(q1(p.0 + cos(a) * r))
      out.pts.append(q1(p.1 + sin(a) * r))
    }
    out.ends.append(out.pts.count >> 1)
  }

  /// A lat/lon rectangle — the sheet's own helper, in terms of `poly`.
  public func quad(_ out: TexSink, _ lat: Double, _ lon: Double, _ dl: Double, _ dn: Double) {
    poly(out, [
      sp(lat - dl, lon - dn),
      sp(lat - dl, lon + dn),
      sp(lat + dl, lon + dn),
      sp(lat + dl, lon - dn),
    ])
  }
}
