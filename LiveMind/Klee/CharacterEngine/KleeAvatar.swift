import Foundation

/// Clock quantum and ambient-noise grid. Both exist so that nothing here
/// depends on when a frame arrives. RULES.md §2.
private let STEP_MS = 1000.0 / 240.0
private let AMB_MS = 1000.0 / 30.0
/// How long the hop takes to arrive and to leave on a mood change.
/// Short against Bounce's own ~1.85s period. See src/engine/avatar.ts.
private let HOP_FADE_MS = 320.0
/// Blush blur radius — the design's own stdDeviation. The one blur in the
/// system and the one authorised exception to RULES.md §1. See avatar.ts.
private let CHEEK_BLUR = 4.5

private let TOPPER_ANCHOR_R: Double = 110
private let SLAB_ANGLE = (42.0 * Double.pi) / 180.0

public struct AvatarGeometry {
  /// The undeformed rim the rest of this was built from. Retained because the
  /// glide's skirt rebuilds the solid from it every frame — see the deform stage
  /// in `computeFrame`. Nothing else reads it.
  public var rim: [Vec2]
  public var rings: [[Vec3]]
  public var meridians: [[Vec3]]
  public var loopsFull: [[Vec3]]
  /// The rim's radius per azimuth — the meridians are built from it, and the
  /// occlusion test reads it as the head's radial support. See Occlude.swift.
  public var rimTab: [Double]
  /// Half-depth of the solid, the same number the slices were built at.
  public var depth: Double
}

private var geomCache: [String: AvatarGeometry] = [:]

public func getGeometry(_ spec: CharacterSpec, _ dense: Bool, _ detail: Double = 1)
  -> AvatarGeometry
{
  let key = spec.id + "|" + (dense ? "d" : "l") + "|" + String(detail)
  if let hit = geomCache[key] { return hit }

  let rim = shapePoints(spec.shape, spec.shapeArgs, detail)
  let depth = spec.erZ * 1.02
  let rings = buildRings(rim, depth, dense, detail)
  let rimTab = radiusTable(rim, 360)
  let meridians = buildMeridians(
    rimTab, depth, Int(((dense ? 12.0 : 10.0) * detail).rounded()), detail)
  let g = AvatarGeometry(
    rim: rim, rings: rings, meridians: meridians, loopsFull: rings + meridians,
    rimTab: rimTab, depth: depth)
  geomCache[key] = g
  return g
}

public func neutralPose(_ spec: CharacterSpec) -> Pose {
  var p = Pose()
  p.widthLeft = spec.eyes.w
  p.widthRight = spec.eyes.w
  p.heightLeft = spec.eyes.h
  p.heightRight = spec.eyes.h
  p.spacing = spec.eyes.sp
  p.positionYLeft = spec.eyes.py
  p.positionYRight = spec.eyes.py
  p.leftAngle = spec.eyes.aL
  p.rightAngle = spec.eyes.aR
  p.perspective = 1
  return p
}

public final class KleeAvatar {
  public var spec: CharacterSpec
  public var rx: Double
  public var ry: Double
  public var rz: Double
  public var neutral: Pose
  public var EXPR: [String: Pose]
  public var geom: AvatarGeometry
  public var gradR: Double
  public var merOn = false
  public var seedOff: Double

  public var motion: MotionSpec
  public var stepIndex = 0
  public var stepStart: Double = 0
  public var startPose: Pose
  public var targetPose: Pose
  public var basePose: Pose
  public var transMs: Double = 1
  public var holdMs: Double = 0
  public var easing = "smooth"

  public var eyeFrom = "capsule"
  public var eyeTo = "capsule"
  public var eyeMorph: Double = 1

  public var blinking = false
  public var blinkStart: Double = 0
  public var nextBlinkAt: Double = 1e15
  public var dblDone = false
  public var winkSide: Double = -1

  public var ambHX: Double = 0
  public var ambHY: Double = 0
  public var ambHZ: Double = 0
  public var ambOX: Double = 0
  public var ambOY: Double = 0
  public var ambEX: Double = 0
  public var ambEY: Double = 0
  /// Inner-assembly gaze, sampled on the same grid as ambEX/ambEY.
  public var ambPX: Double = 0
  public var ambPY: Double = 0
  public var ambStep = -1
  public var blinkSeq: Double = 0
  /// How much of the hop is applied, 0..1. Belongs to the MOOD, not the
  /// step — `play()` must never reset it. See src/engine/avatar.ts.
  public var hopAmt: Double = 0
  /// The glide's lean, -1..1, and how much of the glide is currently applied.
  ///
  /// `glideK` is a first-order lag over the travel VELOCITY. The design measures
  /// that velocity between real frames and leaks toward it with a wall-clock
  /// exponential, which RULES.md §2 bans — so here the target is exact
  /// (`glideLeanTarget`, a closed form) and the lag is stepped on the fixed
  /// clock, which makes the whole thing a pure function of `clockSteps`.
  ///
  /// `glideAmt` is the same envelope idea as `hopAmt`, for the same reason: the
  /// user can turn gliding off mid-travel and the character must walk home, not
  /// teleport 70 units. `play()` must never reset either.
  public var glideK: Double = 0
  public var glideAmt: Double = 0
  /// How flushed the character is, and what it is heading for. The value
  /// chases the target on the MOOD's time constant, not the step easing.
  public var flush: Double = 0
  public var flushT: Double = 0

  public var detail: Double
  /// Whether this avatar's solid was built dense. Retained for the skirt, which
  /// rebuilds that solid per frame and must rebuild it the SAME way.
  public var dense: Bool
  public var clock: Double = 0
  public var clockSteps: Double = 0
  public var acc: Double = 0
  public var lastNow: Double = -1

  init(spec: CharacterSpec, motion: MotionSpec, dense: Bool, seedOff: Double, detail: Double) {
    self.spec = spec
    self.rx = spec.erX
    self.ry = spec.erY
    self.rz = spec.erZ
    let n = neutralPose(spec)
    self.neutral = n
    self.EXPR = buildExprs(n)
    self.geom = getGeometry(spec, dense, detail)
    self.detail = detail
    self.dense = dense
    self.gradR = max(spec.erX, spec.erY) * 1.5
    self.seedOff = seedOff
    self.motion = motion
    self.startPose = n
    self.targetPose = n
    self.basePose = n
  }
}

public func createAvatar(
  _ spec: CharacterSpec, _ motion: MotionSpec, _ dense: Bool, _ seedOff: Double = 4.3,
  _ detail: Double = 1
) -> KleeAvatar {
  let A = KleeAvatar(spec: spec, motion: motion, dense: dense, seedOff: seedOff, detail: detail)
  beginStep(A, 0, 0, A.neutral)
  A.nextBlinkAt = motion.blink.enabled ? motion.blink.initialDelayMs : 1e15
  // AT its target, not at 0 — a character created in a hopping mood is already
  // hopping, which is what keeps every corpus case byte-identical.
  A.hopAmt = motion.hop ? 1 : 0
  A.glideK = 0
  // Start AT the target, never ramping toward it, so a corpus case that renders
  // from t = 0 never records the envelope — the same trick hopAmt uses, and the
  // reason adding this moves no committed frame.
  A.glideAmt = spec.glide != nil ? 1 : 0
  return A
}

public func beginStep(_ A: KleeAvatar, _ i: Int, _ at: Double, _ fromPose: Pose) {
  let st = A.motion.steps[i]
  A.stepIndex = i
  A.stepStart = at
  A.startPose = fromPose
  A.eyeFrom = A.eyeTo.isEmpty ? "capsule" : A.eyeTo
  A.eyeTo = st.eyeShape ?? "capsule"
  A.eyeMorph = A.eyeFrom == A.eyeTo ? 1 : 0

  var t = A.EXPR[st.expressionId] ?? A.neutral
  for k in Pose.angleIndices {
    if let spin = st.spin, let add = spin[k] {
      t[k] = fromPose[k] + add
      continue
    }
    var v = t[k]
    let s = fromPose[k]
    while v - s > 180 { v -= 360 }
    while v - s < -180 { v += 360 }
    t[k] = v
  }
  A.targetPose = t
  A.transMs = max(st.transitionMs, 1)
  A.holdMs = st.holdMs
  A.easing = st.transition
  // Only a mood that HAS a flush spec can be flushed.
  A.flushT = (A.motion.flush != nil) ? (st.flush ?? 0) : 0
}

/// Switch mood, starting from wherever the character currently is.
public func play(_ A: KleeAvatar, _ motion: MotionSpec) {
  A.motion = motion
  A.blinking = false
  A.dblDone = false
  A.winkSide = -1
  if A.eyeTo.isEmpty { A.eyeTo = "capsule" }
  beginStep(A, 0, A.clock, A.basePose)
  A.nextBlinkAt = motion.blink.enabled ? A.clock + motion.blink.initialDelayMs : 1e15
}

// --- eye placement ---------------------------------------------------------

private func facePoint(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ rz: Double)
  -> (p: Vec3, n: Vec3)
{
  let lon = x / R
  let lat = y / R
  let fx = R * cos(lat) * sin(lon)
  let fy = R * sin(lat)
  let k = 1 - (fx / rx) * (fx / rx) - (fy / ry) * (fy / ry)
  let z = rz * max(0, k).squareRoot()
  let nx = fx / (rx * rx)
  let ny = fy / (ry * ry)
  let nz = z / (rz * rz)
  var nl = (nx * nx + ny * ny + nz * nz).squareRoot()
  if nl == 0 { nl = 1 }
  return ((fx, fy, z), (nx / nl, ny / nl, nz / nl))
}

private struct EyeCtx {
  var rx: Double
  var ry: Double
  var rz: Double
  var q: Quat
  var persp: Double
  /// A flat SCREEN-SPACE shift applied to every eye layer after projection.
  /// Zero except for the glide's eye lead. It is screen-space because
  /// `positionX` is an ARC coordinate on the eye ellipsoid — sliding an eye
  /// there rotates it around the head and the projection foreshortens it, so
  /// the leading eye shrank as it travelled (43% on a wide style). The design
  /// translates flat. See src/engine/avatar.ts.
  var slideX: Double
}

private func mapEye(
  _ c: EyeCtx, _ pts: [Vec2], _ cx: Double, _ cy: Double, _ ca: Double, _ sa: Double
) -> (o: Outline, op: Double) {
  var out: [Double] = []
  out.reserveCapacity(pts.count * 2)
  var sum: Double = 0
  for p in pts {
    let px = p.0, py = p.1
    let fp = facePoint(cx + px * ca - py * sa, cy + px * sa + py * ca, c.rx, c.ry, c.rz)
    let P = rotQ(c.q, fp.p)
    let N = rotQ(c.q, fp.n)
    sum += N.2
    let pr = project(P, c.persp)
    // Added BEFORE q2 so the shift quantizes once with the coordinate.
    out.append(q2(pr.0 + c.slideX))
    out.append(q2(pr.1))
  }
  let mean = sum / Double(pts.count)
  let op = sum <= 0 ? 0 : max(0, min(1, mean * 5))
  return (Outline(pts: out, ends: [pts.count]), op)
}

private struct GeomInput {
  var ctx: EyeCtx
  var pose: Pose
  var neutral: EyeNeutral
  var style: EyeStyleSpec
  var eyeFrom: String
  var eyeTo: String
  var eyeMorph: Double
  var eox: Double
  var eoy: Double
  /// Gaze of the iris / pupil / glint assembly WITHIN the sclera, -1..1.
  var pox: Double
  var poy: Double
  /// The user eye Width / Height — styled eyes need them explicitly.
  var eyeWK: Double
  var eyeHK: Double
  var irisK: Double
  var pupilK: Double
  var glintK: Double
}

/// How much of the room between the inner assembly and the sclera's edge a full
/// saccade spends. Mirrors INNER_TRAVEL in src/engine/avatar.ts.
private let INNER_TRAVEL = 0.55

private func eyeGeom(_ g: GeomInput, _ side: Double, _ blink: Double) -> EyeGeom {
  let st0 = g.style
  let st = (side > 0 && st0.R != nil) ? st0.rightEye() : st0

  let sd: Double = side < 0 ? -1 : 1
  let pose = g.pose
  let w = sd < 0 ? pose.widthLeft : pose.widthRight
  let rh = sd < 0 ? pose.heightLeft : pose.heightRight
  let h = 5 + (rh - 5) * blink
  let spacing = pose.spacing * (st.spacing ?? 1)

  let styled = st.sclera ?? "ball"
  let shaped = g.eyeTo != "capsule" || g.eyeFrom != "capsule"
  let kind = shaped ? (g.eyeMorph > 0.5 ? g.eyeTo : g.eyeFrom) : styled
  let base = eyeBase(g.neutral, side, w, spacing, kind == "capsule" ? styled : kind, st)

  let ang =
    (((sd < 0 ? pose.leftAngle : pose.rightAngle) + (side == 0 ? 0 : sd * (st.rot ?? 0))
      + (st.tilt ?? 0) * sd) * Double.pi) / 180
  let cx =
    (side == 0 ? 0 : (side * spacing) / 2) + (sd < 0 ? pose.positionXLeft : pose.positionXRight)
    + g.eox + (st.ox ?? 0) * base
  let cy = (sd < 0 ? pose.positionYLeft : pose.positionYRight) + g.eoy + (st.oy ?? 0) * base
  let ca = cos(ang)
  let sa = sin(ang)

  let pts = eyePts(
    g.neutral, side, g.eyeFrom, g.eyeTo, g.eyeMorph, w, h, spacing, st, g.eyeWK, g.eyeHK)
  let scl = mapEye(g.ctx, pts, cx, cy, ca, sa)
  // Quantized for the same reason as the transform — see src/engine/avatar.ts.
  var out = EyeGeom(sclera: scl.o, op: q3(scl.op), iris: nil, pupil: nil, glint: nil, pop: 0)

  let nh0 = sd < 0 ? g.neutral.heightLeft : g.neutral.heightRight
  let nh = nh0 == 0 ? 1 : nh0
  let sq = min(1.15, h / nh)
  let inw: Double = side == 0 ? 1 : -sd

  // --- the inner assembly's own gaze ---------------------------------------
  // Mirrors src/engine/avatar.ts exactly; the reasoning lives there.
  let ONE: Vec2 = (1, 1)
  let scE = EYEEXTENT[st.sclera ?? "ball"] ?? ONE
  var inner: [Vec2] = []
  if let ir = st.ir, !shaped {
    let e = EYEEXTENT[st.ish ?? "ball"] ?? ONE
    inner.append((ir * g.irisK * (st.isx ?? 1) * e.0, ir * g.irisK * (st.isy ?? 1) * e.1))
  }
  if let prv = st.pr {
    let pr = min(prv, shaped ? 0.2 : 1) * g.pupilK
    let e = EYEEXTENT[shaped ? "ball" : (st.pupShape ?? "ball")] ?? ONE
    let psx = shaped ? 1 : (st.psx ?? 1)
    let psy = shaped ? 1 : (st.psy ?? 1)
    inner.append((pr * psx * e.0, pr * psy * e.1))
  }
  if let gl = st.gl, !shaped {
    let e = EYEEXTENT["ball"] ?? ONE
    inner.append((gl * g.glintK * e.0, gl * g.glintK * e.1))
  }
  var gx = 0.0
  var gy = 0.0
  if !inner.isEmpty {
    var relX = 0.0
    var relY = 0.0
    for e in inner {
      if e.0 > relX { relX = e.0 }
      if e.1 > relY { relY = e.1 }
    }
    // Both sides converted into the sclera space first — see the note in
    // src/engine/avatar.ts. An inner layer is never scaled by the style sy and
    // the sclera always is, so the raw extents are not comparable.
    let sxx = st.sx ?? 1
    let syy = st.sy ?? 1
    let statX = shaped ? 0 : abs(st.px ?? 0)
    let statY = shaped ? 0 : abs(st.py ?? 0)
    // Room measured against the PROJECTED sclera, and all-or-nothing across the
    // two axes. Full reasoning in src/engine/avatar.ts.
    var px0 = Double.infinity
    var px1 = -Double.infinity
    var py0 = Double.infinity
    var py1 = -Double.infinity
    let P = scl.o.pts
    var i = 0
    while i < P.count {
      let x = P[i]
      let y = P[i + 1]
      if x < px0 { px0 = x }
      if x > px1 { px1 = x }
      if y < py0 { py0 = y }
      if y > py1 { py1 = y }
      i += 2
    }
    let projHalfX = (px1 - px0) / 2
    let projHalfY = (py1 - py0) / 2
    let roomX = projHalfX - relX * base - statX * sxx * base
    let roomY = projHalfY - relY * base * sq - statY * syy * base * sq
    if roomX > 0 && roomY > 0 {
      let SAFE = 0.6
      gx = g.pox * roomX * INNER_TRAVEL * SAFE
      gy = g.poy * roomY * INNER_TRAVEL * SAFE
    }
  }

  func layer(
    _ shapeKey: String, _ r: Double, _ lsx: Double, _ lsy: Double, _ ox: Double, _ oy: Double
  ) -> Outline {
    let U = EYEUNIT[shapeKey] ?? EYEUNIT["ball"]!
    var a = [Vec2](repeating: (0, 0), count: U.count)
    let dx = inw * ox * base * (st.sx ?? 1) + gx
    let dy = oy * base * sq * (st.sy ?? 1) + gy
    for i in 0..<U.count {
      a[i] = (dx + U[i].0 * r * lsx, dy + U[i].1 * r * lsy * sq)
    }
    return mapEye(g.ctx, a, cx, cy, ca, sa).o
  }

  if let ir = st.ir, !shaped {
    out.iris = layer(
      st.ish ?? "ball", base * ir * g.irisK, st.isx ?? 1, st.isy ?? 1, st.ix ?? 0, st.iy ?? 0)
  }
  if let prv = st.pr {
    let pr = base * min(prv, shaped ? 0.2 : 1) * g.pupilK
    out.pupil = layer(
      shaped ? "ball" : (st.pupShape ?? "ball"),
      pr,
      shaped ? 1 : (st.psx ?? 1),
      shaped ? 1 : (st.psy ?? 1),
      shaped ? 0 : (st.px ?? 0),
      shaped ? 0 : (st.py ?? 0))
    out.pop = q3(scl.op)
  }
  if let gl = st.gl, !shaped {
    out.glint = layer("ball", base * gl * g.glintK, 1, 1, st.glx ?? 0, st.gly ?? 0)
  }
  return out
}

// --- the frame -------------------------------------------------------------

private var slabCache: [Double: [(Double, Double)]] = [:]

private func slabRings(_ detail: Double) -> [(Double, Double)] {
  if let hit = slabCache[detail] { return hit }
  let half = max(3, Int(detail.rounded()))
  let zMax = sin(SLAB_ANGLE)
  var out: [(Double, Double)] = []
  // First element is a FRACTION OF THICKNESS, not an in-plane scale — see the
  // long note on slabRings in src/engine/avatar.ts.
  for k in -half...half {
    let a = (Double(k) / Double(half)) * SLAB_ANGLE
    out.append((1 - cos(a), sin(a) / zMax))
  }
  slabCache[detail] = out
  return out
}

public func computeFrame(_ A: KleeAvatar, _ now: Double, _ input: RenderInput) -> Frame {
  let cfg = input.config
  let drag = input.drag

  // --- clock ---------------------------------------------------------------
  let dt = A.lastNow < 0 ? 0 : min(now - A.lastNow, 100)
  A.lastNow = now
  A.acc += dt * cfg.speed
  let steps = (A.acc / STEP_MS).rounded(.down)
  if steps > 0 {
    A.acc -= steps * STEP_MS
    A.clockSteps += steps
    A.clock = A.clockSteps * STEP_MS

    // The glide's lean, advanced one FIXED step at a time.
    //
    // Run unconditionally — not gated on cfg.glide — so the lean stays a
    // function of the clock alone and is already correct the instant the toggle
    // is flipped back on.
    //
    // Deliberately a loop rather than one exp over the whole span: the target
    // MOVES within a frame (it is a saturating function of velocity), and
    // lumping it measures several times worse against the exact solution than
    // stepping does. `steps` is bounded by the dt clamp above, so this is at
    // most 24 iterations.
    if let g = A.spec.glide {
      let travel = g.travel
      for i in 0..<Int(steps) {
        let ti = (A.clockSteps - steps + Double(i) + 1) * STEP_MS
        A.glideK += (glideLeanTarget(ti, travel) - A.glideK) * GLIDE_LAG
      }
    }
  }
  let t = A.clock

  let mps = cfg.motionParams[A.motion.id]
  func K(_ id: String) -> Double { return motionParam(mps, id) }

  // --- step advance --------------------------------------------------------
  let dwell = K("dwell")
  var elapsed = t - A.stepStart
  var guardCount = 0
  while elapsed >= A.transMs + A.holdMs * dwell && guardCount < 64 {
    guardCount += 1
    let carry = elapsed - (A.transMs + A.holdMs * dwell)
    let next = (A.stepIndex + 1) % A.motion.steps.count
    beginStep(A, next, t - carry, A.targetPose)
    elapsed = t - A.stepStart
  }

  let p = min(elapsed / A.transMs, 1)
  let e = ease(A.easing, p)
  var base = Pose()
  for k in 0..<Pose.count {
    base[k] = A.startPose[k] + (A.targetPose[k] - A.startPose[k]) * e
  }
  A.basePose = base
  A.eyeMorph = e

  // --- user overrides ------------------------------------------------------
  var pose = base
  pose.widthLeft *= cfg.eyeWidth
  pose.widthRight *= cfg.eyeWidth
  pose.heightLeft *= cfg.eyeHeight
  pose.heightRight *= cfg.eyeHeight
  pose.spacing *= cfg.eyeSpacing
  pose.positionYLeft -= cfg.eyeRaise
  pose.positionYRight -= cfg.eyeRaise
  // The glide's eyes LEAD the motion. `eyeGeom` computes
  // cx = side * spacing / 2 + positionX, so this offset is exactly the design's
  // own cx = -+18.5 + 33k — expressed on real pose fields rather than by poking
  // the rendered ellipse, which is what keeps it working under every eye style,
  // expression and head turn. See src/engine/avatar.ts for the one declared
  // difference (our positionX is an arc coordinate, the design's is flat pixels).
  pose.leftAngle += cfg.eyeAngle
  pose.rightAngle -= cfg.eyeAngle
  pose.perspective = cfg.perspective

  let bx = cfg.stretchX
  let by = cfg.stretchY
  let bz = cfg.depth

  let neutral = EyeNeutral(
    widthLeft: A.neutral.widthLeft * cfg.eyeWidth,
    widthRight: A.neutral.widthRight * cfg.eyeWidth,
    heightLeft: A.neutral.heightLeft * cfg.eyeHeight,
    heightRight: A.neutral.heightRight * cfg.eyeHeight)

  // --- blink ---------------------------------------------------------------
  let bl = A.motion.blink
  var blinkL: Double = 1
  var blinkR: Double = 1
  if bl.enabled && cfg.blink {
    if !A.blinking && t >= A.nextBlinkAt {
      A.blinking = true
      A.blinkStart = t
    }
    if A.blinking {
      let u = (t - A.blinkStart) / bl.durationMs
      var bv: Double = 1
      if u >= 1 {
        A.blinking = false
        if A.motion.wink { A.winkSide = -A.winkSide }
        if bl.double && !A.dblDone {
          A.dblDone = true
          A.nextBlinkAt = t + 150
        } else {
          A.dblDone = false
          let r = hash01(A.blinkSeq * 7.13 + A.seedOff)
          A.blinkSeq += 1
          A.nextBlinkAt =
            t + (bl.minIntervalMs + r * (bl.maxIntervalMs - bl.minIntervalMs)) / cfg.blinkRate
        }
      } else if u < 0.42 {
        let v = u / 0.42
        bv = 1 - v * v
      } else {
        let wv = (u - 0.42) / 0.58
        bv = 1 - (1 - wv) * (1 - wv)
      }
      if A.motion.wink {
        if A.winkSide < 0 { blinkL = bv } else { blinkR = bv }
      } else {
        blinkL = bv
        blinkR = bv
      }
    }
  } else {
    A.blinking = false
    A.nextBlinkAt = t + (bl.initialDelayMs != 0 ? bl.initialDelayMs : 2000)
  }

  // --- ambient life --------------------------------------------------------
  let ms = (A.motion.motionScale ?? 1) * cfg.motionAmount
  let ambStep = Int((t / AMB_MS).rounded(.down))
  if ambStep != A.ambStep {
    A.ambStep = ambStep
    let at = Double(ambStep) * AMB_MS
    let bm = A.motion.bodyMotion
    let em = A.motion.eyeMotion
    if bm == "slowDrift" {
      let seed =
        A.targetPose.headX * 0.71 + A.targetPose.headY * 1.13 + A.targetPose.headZ * 1.37
        + A.seedOff
      let da = K("driftAmount")
      let ds = K("driftSpeed")
      A.ambHX = sn(at, 0, seed, 2600 / ds) * 0.8 * da
      A.ambHY = sn(at, 1, seed, 3300 / ds) * 1.15 * da
      A.ambHZ = sn(at, 2, seed, 4100 / ds) * 0.45 * da
      A.ambOX = sn(at, 3, seed, 2900 / ds) * 1.45 * da
      A.ambOY = sn(at, 4, seed, 3700 / ds) * 1.1 * da
    } else if bm == "shake" {
      let sa = K("shakeAmount")
      let ss = K("shakeSpeed")
      let tt = ((at + A.seedOff * 14) / 1000) * ss
      A.ambHX = (sin(31 * tt) + 0.45 * sin(53 * tt)) * 1.15 * sa
      A.ambHY = (sin(37 * tt) + 0.4 * sin(61 * tt)) * 1.35 * sa
      A.ambHZ = sin(43 * tt) * 0.7 * sa
      A.ambOX = (sin(31 * tt) + 0.45 * sin(53 * tt)) * 1.35 * sa
      A.ambOY = (sin(37 * tt) + 0.4 * sin(61 * tt)) * 1.1 * sa
    } else {
      A.ambHX = 0
      A.ambHY = 0
      A.ambHZ = 0
      A.ambOX = 0
      A.ambOY = 0
    }
    if em == "microSaccades" {
      let gz = K("gaze")
      A.ambEX = sacc(at, 0, A.seedOff) * 1.5 * gz
      A.ambEY = sacc(at, 1, A.seedOff) * 0.9 * gz
      // Axes 2 and 3 — their own stream, so the pupil is not a scaled copy of
      // the eye's drift.
      A.ambPX = sacc(at, 2, A.seedOff) * gz
      A.ambPY = sacc(at, 3, A.seedOff) * gz
    } else {
      A.ambEX = 0
      A.ambEY = 0
      A.ambPX = 0
      A.ambPY = 0
    }
  }

  let s = drag.active ? 0 : e
  var hx = base.headX + A.ambHX * s * ms + cfg.tilt
  var hy = base.headY + A.ambHY * s * ms + cfg.turn
  let hz = base.headZ + A.ambHZ * s * ms + cfg.lean

  hx += drag.x
  hy += drag.y

  let q = quatFromEuler(hx, hy, 0)
  let persp = max(pose.perspective, 1e-4)
  // The glide's eyes LEAD the motion — a flat screen shift, divided by how far
  // apart the STYLE holds the pair. MEASURED: at the design's flat 33, `venom`
  // puts 3.83% of its eye points outside the body and `visorSlit` 0.50%, where
  // the clip cuts them; scaled, every style measures 0.00%.
  let styleSpread = max(1, input.style.spacing ?? 1)
  var eyeSlideX = 0.0
  if A.spec.glide != nil && A.glideAmt > 0 {
    let gk = abs(A.glideK) < GLIDE_DEADZONE ? 0 : A.glideK
    eyeSlideX = ease("smooth", A.glideAmt) * GLIDE_EYE_SLIDE * gk / styleSpread
  }
  let ctx = EyeCtx(
    rx: A.rx * bx, ry: A.ry * by, rz: A.rz * bz, q: q, persp: persp, slideX: eyeSlideX)

  // --- group transform -----------------------------------------------------
  var transform = FrameTransform()
  transform.tx = A.ambOX * s * ms
  transform.ty = A.ambOY * s * ms
  transform.rot = hz
  // Faded in and out across a mood change, so selecting or leaving a hopping
  // mood no longer teleports the character. Exact at both ends — at 0 these are
  // the non-hopping transform, at 1 the design's own arithmetic — and started AT
  // its target in makeAvatar, so no corpus case ever sees the ramp.
  // The reasoning, including why the step ease is the WRONG envelope, is in
  // src/engine/avatar.ts.
  let hopTarget: Double = A.motion.hop ? 1 : 0
  if steps > 0 && A.hopAmt != hopTarget {
    let d = (steps * STEP_MS) / HOP_FADE_MS
    A.hopAmt = hopTarget > A.hopAmt ? min(hopTarget, A.hopAmt + d) : max(hopTarget, A.hopAmt - d)
  }
  if A.hopAmt > 0 {
    let hh = K("hopHeight")
    let hb = pow(abs(sin((t / 1000) * 3.4 * K("hopSpeed") + A.seedOff)), 0.65)
    let sqz = (1 - hb) * hh
    let w = ease("smooth", A.hopAmt)
    transform.tx = transform.tx * (1 - w)
    transform.ty = transform.ty * (1 - w) + -hb * 11 * hh * w
    transform.sx = 1 - 0.045 * sqz * w
    transform.sy = 1 + 0.06 * sqz * w
  }

  // --- the glide -----------------------------------------------------------
  // The design animates this with an SVG group transform. `FrameTransform` is
  // the one transform the engine is allowed to hand a platform (it is a value
  // the engine COMPUTED, not a modifier the platform chose), and every adapter
  // applies translate -> rotate -> scale in the design's own order, so this maps
  // across one-for-one.
  //
  // The design's `scale(0.85)` is dropped: it is a tile-fitting constant for a
  // 300-unit viewBox, and here the same job is done by `contentExtent` and the
  // Size slider. sx/sy are the hop's squash and are not free to carry it.
  //
  // ADDING rather than assigning, so a gliding character can still hop.
  do {
    let gTarget: Double = (A.spec.glide != nil && cfg.glide) ? 1 : 0
    if steps > 0 && A.glideAmt != gTarget {
      let d = (steps * STEP_MS) / GLIDE_FADE_MS
      A.glideAmt =
        gTarget > A.glideAmt
        ? min(gTarget, A.glideAmt + d) : max(gTarget, A.glideAmt - d)
    }
    if let g = A.spec.glide, A.glideAmt > 0 {
      let w = ease("smooth", A.glideAmt)
      // The deadzone is applied to the value READ, never written back, so the
      // state stays a clean function of the clock.
      let k = abs(A.glideK) < GLIDE_DEADZONE ? 0 : A.glideK
      transform.tx += glideX(t) * g.travel * w
      transform.ty += GLIDE_BOB_AMP * sin(t * GLIDE_BOB_RATE) * w
      transform.rot += GLIDE_LEAN_DEG * k * w
    }
  }

  // Quantized by the ENGINE, not by each renderer — see the long note at the
  // same point in src/engine/avatar.ts. The web adapter printed this transform
  // to two decimals while this port and the React Native one used the raw
  // double, so the three platforms drew the character in slightly different
  // places. RULES.md §1.
  transform.tx = q2(transform.tx)
  transform.ty = q2(transform.ty)
  transform.rot = q2(transform.rot)
  transform.sx = q3(transform.sx)
  transform.sy = q3(transform.sy)

  // --- body ----------------------------------------------------------------
  let turn = max(abs(sin((hy * Double.pi) / 180)), abs(sin((hx * Double.pi) / 180)))
  if A.merOn ? turn < 0.07 : turn > 0.13 { A.merOn = !A.merOn }

  // --- the skirt -----------------------------------------------------------
  // The one thing in this engine that deforms a body rim per frame, and the one
  // place a whole solid is rebuilt inside computeFrame. Four decisions, each of
  // which is a bug if taken the other way:
  //
  //   - it is a STAGE, not a cache. `geomCache` keys on spec/dense/detail and is
  //     never touched here; a cache that could hand back a different answer for
  //     the same key is the `outline()` failure RULES.md §2 spends a page on.
  //   - the deform is applied to the RIM, and `buildRings` re-scales that one
  //     rim through the depth, so the rings stay strictly NESTED. Shearing each
  //     ring on its own would make them offset copies, and PORTING.md §2a is
  //     explicit that offset copies scallop — one bump per loop.
  //   - the meridians and the radius table are rebuilt ONLY while `merOn`, so a
  //     head-on ghost pays for eleven rings and nothing else.
  //   - it rides the same eased `glideAmt` envelope as the travel, so turning
  //     the toggle off relaxes the hem instead of snapping it straight.
  var loops = A.merOn ? A.geom.loopsFull : A.geom.rings
  var rimTab = A.geom.rimTab
  // THE HEM NEVER STOPS — the stage runs whether or not the character is
  // gliding, because the ripple is what the hem does at rest ("small idle
  // flutter when parked" in the sheet's own words). The envelope is carried by
  // `k`, not by the ripple's `w`. See src/engine/avatar.ts.
  if A.spec.glide?.skirt == true {
    // `w` multiplies the LEAN, so shear and the lean-amplified part of the
    // ripple fade with the toggle; `ghostRimDeformed` is handed w = 1 so the
    // parked flutter stays at the amplitude the sheet authored.
    let w = ease("smooth", A.glideAmt)
    let gk = (abs(A.glideK) < GLIDE_DEADZONE ? 0 : A.glideK) * w
    let dRim = ghostRimDeformed(A.detail, gk, t, 1)
    let rings = buildRings(dRim, A.geom.depth, A.dense, A.detail)
    if A.merOn {
      rimTab = radiusTable(dRim, 360)
      loops =
        rings
        + buildMeridians(
          rimTab, A.geom.depth, Int(((A.dense ? 12.0 : 10.0) * A.detail).rounded()), A.detail)
    } else {
      loops = rings
    }
  }

  var bodyPts: [Double] = []
  var bodyEnds: [Int] = []
  bodyPts.reserveCapacity(4096)
  let qx = q.0, qy = q.1, qz = q.2, qw = q.3

  var SX = [Double](repeating: 0, count: 512)
  var SY = [Double](repeating: 0, count: 512)

  // The topper's COLOUR is its own path now, not a slice of the body's — see the
  // long note at the same point in src/engine/avatar.ts. Chosen by a flag rather
  // than by an `inout` destination: two four-line append loops read worse than
  // one, and they are four lines the Swift compiler will never argue with about
  // exclusive access to a captured array.
  var ovPts: [Double] = []
  var ovEnds: [Int] = []

  func emitInto(_ toOverlay: Bool, _ pts3: [Vec3], _ hole: Bool) {
    let n = pts3.count
    if SX.count < n {
      SX = [Double](repeating: 0, count: n * 2)
      SY = [Double](repeating: 0, count: n * 2)
    }
    for i in 0..<n {
      let p = pts3[i]
      let p0 = p.0 * bx
      let p1 = p.1 * by
      let p2 = p.2 * bz
      let tx = 2 * (qy * p2 - qz * p1)
      let ty = 2 * (qz * p0 - qx * p2)
      let tz = 2 * (qx * p1 - qy * p0)
      let X = p0 + qw * tx + (qy * tz - qz * ty)
      let Y = p1 + qw * ty + (qz * tx - qx * tz)
      let Z = p2 + qw * tz + (qx * ty - qy * tx)
      var den = F - Z * persp
      if den < 1e-4 && den > -1e-4 { den = 1e-4 }
      let sc = F / den
      SX[i] = X * sc
      SY[i] = Y * sc
    }
    var area: Double = 0
    for i in 0..<n {
      let j = (i + 1) % n
      area += SX[i] * SY[j] - SX[j] * SY[i]
    }
    let rev = hole ? area > 0 : area < 0
    if toOverlay {
      for k in 0..<n {
        let i = rev ? n - 1 - k : k
        ovPts.append(q1(SX[i]))
        ovPts.append(q1(SY[i]))
      }
      ovEnds.append(ovPts.count >> 1)
    } else {
      for k in 0..<n {
        let i = rev ? n - 1 - k : k
        bodyPts.append(q1(SX[i]))
        bodyPts.append(q1(SY[i]))
      }
      bodyEnds.append(bodyPts.count >> 1)
    }
  }
  func emit(_ pts3: [Vec3], _ hole: Bool) { emitInto(false, pts3, hole) }
  func emitOverlay(_ pts3: [Vec3], _ hole: Bool) { emitInto(true, pts3, hole) }

  for loop in loops { emit(loop, false) }

  // --- the texture -------------------------------------------------------
  //
  // The skin, laid on the head's OWN surface and turned with it. A
  // transcription of the block in src/engine/avatar.ts; the machinery is
  // Texture.swift and the nine skins are Textures.swift.
  //
  // Three things are deliberate:
  //
  //   - the shell is the BODY'S OWN SURFACE, not a sphere. `buildRings` lofts
  //     the rim as `(rim(theta) * sqrt(1 - u^2), depth * u)`, which is exactly a
  //     unit-sphere direction scaled by `rim(theta)` across and `depth` through,
  //     so `rimTab` and `A.geom.depth` map the shell onto the character whatever
  //     its shape and size. `rimTab` is the FRAME's, so the ghost's rippling hem
  //     would wear it too — if the ghost took one, which it does not;
  //   - it sits PROUD of that surface, so the shell's own limb falls outside the
  //     silhouette and the clip removes it. See SHELL_PROUD;
  //   - `spec.texture != false`, never a truthiness test: nil means this body
  //     can wear one, which is every character but the ghost.
  var texture: [TextureLayer] = []
  if let texSpec = TEXTURE_BY_ID[cfg.textureId], let build = texSpec.build,
    cfg.textureOpacity > 0, A.spec.texture != false
  {
    let rk = SHELL_PROUD
    let ctx = TexCtx(
      q: q, persp: persp, rim: rimTab, rk: rk, bx: bx, by: by,
      sz: A.geom.depth * rk * bz,
      // Seconds off the engine's own fixed-step clock, never a wall clock
      // (RULES.md §2), so an animated texture is the same at the same moment on
      // any frame rate and Speed 0 freezes it exactly as it freezes a mood.
      t: t / 1000, density: cfg.textureDensity)
    var sinks: [TexSink] = []
    for _ in texSpec.layers { sinks.append(TexSink()) }
    build(sinks, ctx)
    for i in 0..<sinks.count {
      guard let o = sinks[i].outline else { continue }
      let spec = texSpec.layers[i]
      // The authored colour is the DEFAULT; the config owns it (RULES.md §3 —
      // no renderer ever picks a colour). Keyed by texture AND index, so a
      // colour chosen for Lava's core does not follow onto Nebula's stars.
      let over = cfg.textureColors[cfg.textureId + ":" + String(i)]
      let isFill = !spec.fill.isEmpty
      texture.append(
        TextureLayer(
          o: o,
          closed: spec.kind != "line",
          fill: isFill ? (over ?? spec.fill) : "",
          stroke: isFill ? "" : (over ?? spec.stroke),
          // Quantized here, like every other number that leaves the engine —
          // see the note in src/engine/avatar.ts.
          width: q3(spec.w * cfg.textureWidth),
          opacity: q3(spec.op * cfg.textureOpacity)))
    }
  }

  if let topper = input.topper {
    let ts = cfg.topperSize
    let lift = cfg.topperLift
    let spread = cfg.topperSpread
    let height = cfg.topperHeight
    let across = cfg.topperAcross
    let thickness = topper.thickness * ts * cfg.topperDepth
    let ta = (cfg.topperTilt * Double.pi) / 180
    let tc = cos(ta)
    let tsn = sin(ta)

    // Built once per frame, and only when there is a colour to place.
    let occ: Occluder? =
      cfg.topperColor.isEmpty
      ? nil
      : makeOccluder(rimTab, A.geom.depth, q, persp, bx, by, bz)

    /// One posed topper loop into one path. Extracted so the body's copy and the
    /// COLOURED copy come off the same arithmetic — see src/engine/avatar.ts.
    func emitTopper(
      _ pIn: [Vec3], _ hole: Bool, _ loft: Bool,
      _ out: ([Vec3], Bool) -> Void, _ occ: Occluder?
    ) {
      // The coloured copy is densified first: a pushed vertex lands on the head's
      // silhouette, and the edge between two of them has to be short enough to
      // follow it rather than chord across it. See COLOUR_EDGE in Occlude.swift.
      let p = occ != nil ? densify(pIn) : pIn
      let n = p.count
      if !loft {
        if let o = occ {
          if let v = occludeLoop(o, p) { out(v, hole) }
        } else {
          out(p, hole)
        }
        return
      }
      let rings3 = slabRings(A.detail)
      var rings: [[Vec3]] = []
      for (tuck, zf) in rings3 {
        var r = [Vec3](repeating: (0, 0, 0), count: n)
        let z = thickness * zf
        let d = thickness * tuck
        for i in 0..<n {
          let px = p[i].0
          let py = p[i].1
          let rad = max((px * px + py * py).squareRoot(), 1e-3)
          let c = 1 - d / rad
          r[i] = (px * c, py * c, z)
        }
        rings.append(r)
      }
      // The depth test belongs on the RINGS and not on the authored outline: the
      // tuck draws each ring in by up to `thickness * (1 - cos 42°)`, so an
      // outline pushed onto the head's surface first is pulled back under it all
      // along the weld. Measured at up to 1200 stray pixels on Cat ears.
      var shown: [[Vec3]?] = []
      if let o = occ {
        for r in rings { shown.append(occludeLoop(o, r)) }
      } else {
        for r in rings { shown.append(r) }
      }
      for r in shown where r != nil { out(r!, false) }
      var quad = [Vec3](repeating: (0, 0, 0), count: 4)
      var k = 0
      while k + 1 < shown.count {
        if let Aring = shown[k], let Bring = shown[k + 1] {
          for i in 0..<n {
            let j = i + 1 == n ? 0 : i + 1
            quad[0] = Aring[i]
            quad[1] = Aring[j]
            quad[2] = Bring[j]
            quad[3] = Bring[i]
            out(quad, false)
          }
        }
        k += 1
      }
    }

    for L in topper.loops {
      let n = L.pts.count
      var pts = [Vec3](repeating: (0, 0, 0), count: n)
      var flat = true
      for i in 0..<n {
        let pt = L.pts[i]
        let r = (pt.0 * pt.0 + pt.1 * pt.1 + pt.2 * pt.2).squareRoot()
        // `a + (pt - a) * ts` is algebraically the old `pt * k`, so Height at 1
        // is the same expression and nothing moves. See src/engine/avatar.ts.
        let sA = r > TOPPER_ANCHOR_R ? TOPPER_ANCHOR_R / r : 1
        let ax = pt.0 * sA
        let ay = pt.1 * sA
        let az = pt.2 * sA
        let g = r > TOPPER_ANCHOR_R ? ts : 1
        let x = (ax + (pt.0 - ax) * g) * spread + across
        let y = ay + (pt.1 - ay) * g * height - lift
        pts[i] = (x * tc - y * tsn, x * tsn + y * tc, az + (pt.2 - az) * g)
        if pt.2 > 1e-6 || pt.2 < -1e-6 { flat = false }
      }
      // `flat` is read off the AUTHORED z, so whether a loop lofts is a property
      // of the topper rather than of the pose.
      let loft = thickness > 0 && flat && !L.hole
      // The body always gets the whole topper — the union welds it on and has no
      // depth test to want, because the head and the topper are one fill.
      emitTopper(pts, L.hole, loft, emit, nil)
      // The colour gets only the part the head does not hide.
      if let o = occ { emitTopper(pts, L.hole, loft, emitOverlay, o) }
    }
  }

  // --- eyes ----------------------------------------------------------------
  //
  // `cfg.eyeMorph` off hands the geometry "capsule" on both ends of the morph,
  // which is the ONE value `eyePts` reads as "not shaped" — so the eye falls
  // back to the style's own sclera. The avatar's own eyeFrom/eyeTo/eyeMorph go
  // on stepping untouched, so the toggle changes what is drawn and never what
  // the clock has reached. Transcribed from src/engine/avatar.ts.
  let st = input.style
  let morph = cfg.eyeMorph
  let g = GeomInput(
    ctx: ctx, pose: pose, neutral: neutral, style: st,
    eyeFrom: morph ? A.eyeFrom : "capsule", eyeTo: morph ? A.eyeTo : "capsule",
    eyeMorph: morph ? A.eyeMorph : 1, eox: A.ambEX * s * ms, eoy: A.ambEY * s * ms,
    pox: A.ambPX * s * ms, poy: A.ambPY * s * ms,
    eyeWK: cfg.eyeWidth, eyeHK: cfg.eyeHeight, irisK: cfg.irisSize,
    pupilK: cfg.pupilSize, glintK: cfg.glintSize)

  // --- emotion flush ---------------------------------------------------
  // Transcribed from src/engine/avatar.ts, including the reason the chase runs
  // on whole CLOCK steps rather than on the frame delta the design uses: a
  // colour that depends on how fast the display happens to be is the exact
  // fault RULES.md §2 forbids.
  var overlays: [Overlay] = []
  var ramp: (light: String, mid: String, dark: String)? = nil
  // Both user controls, transcribed from src/engine/avatar.ts.
  if let fspec = cfg.flush ? A.motion.flush : nil {
    let pick = cfg.flushColors[A.motion.id]
    let col = pick ?? fspec.color
    let hi = pick != nil ? mixHex(pick!, "#ffffff", 0.25) : (fspec.hi ?? fspec.color)
    let lo = pick != nil ? mixHex(pick!, "#000000", 0.35) : (fspec.lo ?? fspec.color)
    if steps > 0 && A.flush != A.flushT {
      A.flush += (A.flushT - A.flush) * (1 - exp(-(steps * STEP_MS) / fspec.tauMs))
    }
    let fl = A.flush
    if fl > 0.004 {
      if fspec.mode == "face" {
        let pnt = bodyPaint(cfg, A.spec)
        ramp = (
          light: mixHex(pnt.light, hi, fl),
          mid: mixHex(pnt.mid, col, fl),
          dark: mixHex(pnt.dark, lo, fl * 0.85)
        )
      } else {
        let e = A.spec.eyes
        let cw = e.w * 1.2
        let ccx = e.sp / 2 + e.w * 1.35
        let ccy = e.py + e.h * 0.62 + 4
        let cpts = outline(cw, cw)
        let ca2 = cos(0.22)
        let sa2 = sin(0.22)
        let L = mapEye(ctx, cpts, -ccx, ccy, ca2, sa2)
        let Rr = mapEye(ctx, cpts, ccx, ccy, ca2, -sa2)
        let k = fl * 0.95
        overlays.append(
          Overlay(id: "cheekL", o: L.o, color: col, opacity: q3(L.op * k), blur: CHEEK_BLUR))
        overlays.append(
          Overlay(id: "cheekR", o: Rr.o, color: col, opacity: q3(Rr.op * k), blur: CHEEK_BLUR)
        )
      }
    }
  }

  // --- the surface's own highlights ----------------------------------------
  // A glass body carries two specular glints. They go through the SAME `mapEye`
  // path as the blush, so they are wrapped onto the sphere and travel with a
  // turn rather than floating over it as flat decals.
  //
  // Two decisions worth keeping:
  //   - their ids are `glint1`/`glint2`, never cheekL/cheekR. The design writes
  //     them into the blush's own two nodes, which it gets away with because its
  //     tile is hard-wired to one mood and can never blush. Here the mood is a
  //     free axis, so a glass character playing Shy would have the two features
  //     fighting over one pair of slots.
  //   - the blur is `CHEEK_BLUR`, the existing user-authorised exception in
  //     RULES.md §1, at the design's own stdDeviation of 4.5. A hard fill is not
  //     a substitute: the small glint's minor axis is exactly one sigma.
  if let glints = SURFACE_BY_ID[cfg.surfaceId]?.glints {
    for gl in glints {
      let G = mapEye(ctx, outline(gl.w, gl.h), gl.x, gl.y, cos(gl.angle), sin(gl.angle))
      if G.o.ends.isEmpty { continue }
      overlays.append(
        Overlay(
          id: gl.id, o: G.o, color: "#FFFFFF",
          // Rounded ONCE, on the raw product — the design rounds its own opacity
          // to three places and then multiplies, which double-rounds.
          opacity: q3(G.op * gl.opacity), blur: CHEEK_BLUR))
    }
  }

  // The topper's own colour — the depth-tested copy built above. Empty colour
  // builds nothing. Empty `ovEnds` WITH a colour is the whole topper behind the
  // head: nothing to draw, expressed by there being nothing there.
  if !cfg.topperColor.isEmpty && !ovEnds.isEmpty {
    overlays.append(
      Overlay(
        id: "topper",
        o: Outline(pts: ovPts, ends: ovEnds),
        color: cfg.topperColor,
        opacity: 1,
        blur: 0))
  }

  return Frame(
    body: Outline(pts: bodyPts, ends: bodyEnds),
    transform: transform,
    eyeL: st.mono ? nil : eyeGeom(g, -1, blinkL),
    eyeR: st.mono ? nil : eyeGeom(g, 1, blinkR),
    eyeC: (st.mono || st.three) ? eyeGeom(g, 0, blinkL) : nil,
    overlays: overlays,
    ramp: ramp,
    texture: texture)
}
