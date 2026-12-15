import Foundation

/// Matches TOPPER_ANCHOR_R in KleeAvatar.swift.
private let TOPPER_ANCHOR_R: Double = 110

/// Half the width of the square the character needs, in engine units.
///
/// See src/engine/layout.ts — the same function, and the reason it exists: the
/// design's fixed -150..150 box is smaller than an untouched Umbra needs (156),
/// and a topper reaches well past it. SwiftUI's `Canvas` clips to its bounds, so
/// the box has to be computed rather than assumed.
///
/// The bound is the worst case over any head rotation, because the character is
/// draggable to any angle.
public func contentExtent(
  _ spec: CharacterSpec, _ cfg: CharacterConfig, _ topper: TopperSpec?, _ motion: MotionSpec?
) -> Double {
  // A skirt that ripples reaches further than the rim it was built from, and
  // `bodyExtent` measures the STILL rim. Measured with `npm run ghost:extent`,
  // which sweeps the lean over its full range and the ripple over one whole
  // phase period: 116.000 still, 117.046 parked (the hem ripples even at rest)
  // and 141.769 at full lean — so the skirt is worth 1.222x its own rim. Typed
  // as a ratio rather than an absolute so it survives a spec whose travel or hem
  // changes, and gated on the toggle so turning the glide off gives the full
  // size back.
  // Two reaches, because the hem ripples whether or not the character glides.
  // Measured with `npm run ghost:extent`: 116.000 still, 117.046 PARKED, and
  // 141.769 at full lean. See src/engine/layout.ts.
  let SKIRT_REACH = 141.7688 / 116
  let SKIRT_PARKED_REACH = 117.046 / 116
  let rimR =
    spec.glide?.skirt == true
    ? bodyExtent(spec) * (cfg.glide ? SKIRT_REACH : SKIRT_PARKED_REACH)
    : bodyExtent(spec)
  let rz = spec.erZ * 1.02

  let bx = cfg.stretchX
  let by = cfg.stretchY
  let bz = cfg.depth

  var maxR = max(rimR * max(bx, by), rz * bz)

  if let topper = topper {
    let ts = cfg.topperSize
    let lift = cfg.topperLift
    let spread = cfg.topperSpread
    let height = cfg.topperHeight
    let across = cfg.topperAcross
    let ta = (cfg.topperTilt * Double.pi) / 180
    let tc = cos(ta)
    let tsn = sin(ta)
    let thickness = topper.thickness * ts * cfg.topperDepth
    for L in topper.loops {
      for pt in L.pts {
        let r = (pt.0 * pt.0 + pt.1 * pt.1 + pt.2 * pt.2).squareRoot()
        let sA = r > TOPPER_ANCHOR_R ? TOPPER_ANCHOR_R / r : 1
        let ax = pt.0 * sA
        let ay = pt.1 * sA
        let az = pt.2 * sA
        let g = r > TOPPER_ANCHOR_R ? ts : 1
        let x0 = (ax + (pt.0 - ax) * g) * spread + across
        let y0 = ay + (pt.1 - ay) * g * height - lift
        let x = (x0 * tc - y0 * tsn) * bx
        let y = (x0 * tsn + y0 * tc) * by
        let z = (az + (pt.2 - az) * g) * bz
        let zz = z + (z >= 0 ? thickness : -thickness)
        let m = (x * x + y * y + zz * zz).squareRoot()
        if m > maxR { maxR = m }
      }
    }
  }

  // The worst case over ALL rotations, in closed form — see layout.ts.
  let persp = max(cfg.perspective, 1e-4)
  let denom = max(F * F - maxR * maxR * persp * persp, 1e-6).squareRoot()
  let screenR = (maxR * F) / denom

  var margin: Double = 6
  if let m = motion, m.hop {
    margin += 11 * motionParam(cfg.motionParams[m.id], "hopHeight")
  }
  // ...and for a glide, which moves the character further than anything else in
  // the system: the ghost travels a full 70 units either side of centre. Without
  // this the box is fitted to a still character and the glide walks straight out
  // of it — the design gets away with the same overflow only because its tile is
  // `overflow:visible` SVG, while a SwiftUI Canvas and a Skia surface both clip.
  if let g = spec.glide, cfg.glide {
    margin += g.travel
  }

  return (screenR + margin) / max(cfg.size, 1e-6)
}
