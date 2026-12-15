import Foundation

/// The 15 fields every motion writes. Index order is the TypeScript
/// `POSE_FIELDS` order and must stay that way: the interpolation loop walks it
/// by index, and so does the corpus.
public struct Pose {
  public var headX: Double = 0
  public var headY: Double = 0
  public var headZ: Double = 0
  public var widthLeft: Double = 0
  public var widthRight: Double = 0
  public var heightLeft: Double = 0
  public var heightRight: Double = 0
  public var spacing: Double = 0
  public var positionXLeft: Double = 0
  public var positionXRight: Double = 0
  public var positionYLeft: Double = 0
  public var positionYRight: Double = 0
  public var leftAngle: Double = 0
  public var rightAngle: Double = 0
  public var perspective: Double = 1

  public init() {}

  public static let count = 15
  /// headX, headY, headZ, leftAngle, rightAngle — the fields that wrap.
  public static let angleIndices = [0, 1, 2, 12, 13]

  public subscript(i: Int) -> Double {
    get {
      switch i {
      case 0: return headX
      case 1: return headY
      case 2: return headZ
      case 3: return widthLeft
      case 4: return widthRight
      case 5: return heightLeft
      case 6: return heightRight
      case 7: return spacing
      case 8: return positionXLeft
      case 9: return positionXRight
      case 10: return positionYLeft
      case 11: return positionYRight
      case 12: return leftAngle
      case 13: return rightAngle
      default: return perspective
      }
    }
    set {
      switch i {
      case 0: headX = newValue
      case 1: headY = newValue
      case 2: headZ = newValue
      case 3: widthLeft = newValue
      case 4: widthRight = newValue
      case 5: heightLeft = newValue
      case 6: heightRight = newValue
      case 7: spacing = newValue
      case 8: positionXLeft = newValue
      case 9: positionXRight = newValue
      case 10: positionYLeft = newValue
      case 11: positionYRight = newValue
      case 12: leftAngle = newValue
      case 13: rightAngle = newValue
      default: perspective = newValue
      }
    }
  }
}

public struct EyeLayout: Codable {
  public var w: Double
  public var h: Double
  public var sp: Double
  public var py: Double
  public var aL: Double
  public var aR: Double
}

public struct ShapeArgs: Codable {
  public var a: Double
  public var b: Double
}

/// This character can GLIDE: it travels side to side and leans into the motion.
/// A capability, not a behaviour — carried as nil by every character that
/// cannot, the same shape as `MotionSpec.hop`. Whether it actually glides is
/// `CharacterConfig.glide`, which the user owns. See src/engine/types.ts.
///
///   travel — peak displacement either side of centre, in body units
///   skirt  — the hem shears away from the motion and ripples (the ghost's)
public struct GlideSpec: Codable {
  public var travel: Double
  /// `skirt?: true` in TypeScript — absent means no hem. Tested as `== true`.
  public var skirt: Bool?
  public init(travel: Double, skirt: Bool? = nil) {
    self.travel = travel
    self.skirt = skirt
  }
}

/// `er` is a number or {x,y,z} in the config; both are read into three fields.
public struct CharacterSpec: Codable {
  public var id: String
  public var name: String
  public var shape: String
  public var shapeArgs: ShapeArgs?
  public var body: String
  public var eye: String
  public var erX: Double
  public var erY: Double
  public var erZ: Double
  public var eyes: EyeLayout
  /// Which surface material this character ARRIVES with. A seed for the
  /// picker; no renderer reads it, so every material works on every body.
  public var surface: String?
  /// The glide's own constants. Nil on the nine characters that cannot.
  public var glide: GlideSpec?
  /// Set to `false` — and ONLY to false — on a body that must not wear a
  /// texture. Nil means it can, which is every character but the ghost, whose
  /// hem is re-solved every frame: a skin fitted to the rim is fitted to a
  /// different rim each time and crawls. Tested as `!= false`, never as a
  /// truthiness test. See src/engine/types.ts.
  public var texture: Bool?

  enum CodingKeys: String, CodingKey {
    case id, name, shape, shapeArgs, body, eye, er, eyes, surface, glide, texture
  }

  public init(
    id: String, name: String, shape: String, shapeArgs: ShapeArgs?, body: String, eye: String,
    er: Double, eyes: EyeLayout, surface: String? = nil, glide: GlideSpec? = nil,
    texture: Bool? = nil
  ) {
    self.id = id
    self.name = name
    self.shape = shape
    self.shapeArgs = shapeArgs
    self.body = body
    self.eye = eye
    self.erX = er
    self.erY = er
    self.erZ = er
    self.eyes = eyes
    self.surface = surface
    self.glide = glide
    self.texture = texture
  }

  public init(
    id: String, name: String, shape: String, shapeArgs: ShapeArgs?, body: String, eye: String,
    erX: Double, erY: Double, erZ: Double, eyes: EyeLayout, surface: String? = nil,
    glide: GlideSpec? = nil, texture: Bool? = nil
  ) {
    self.id = id
    self.name = name
    self.shape = shape
    self.shapeArgs = shapeArgs
    self.body = body
    self.eye = eye
    self.erX = erX
    self.erY = erY
    self.erZ = erZ
    self.eyes = eyes
    self.surface = surface
    self.glide = glide
    self.texture = texture
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    id = try c.decode(String.self, forKey: .id)
    name = try c.decode(String.self, forKey: .name)
    shape = try c.decode(String.self, forKey: .shape)
    shapeArgs = try c.decodeIfPresent(ShapeArgs.self, forKey: .shapeArgs)
    body = try c.decode(String.self, forKey: .body)
    eye = try c.decode(String.self, forKey: .eye)
    eyes = try c.decode(EyeLayout.self, forKey: .eyes)
    surface = try c.decodeIfPresent(String.self, forKey: .surface)
    glide = try c.decodeIfPresent(GlideSpec.self, forKey: .glide)
    texture = try c.decodeIfPresent(Bool.self, forKey: .texture)
    if let r = try? c.decode(Double.self, forKey: .er) {
      erX = r
      erY = r
      erZ = r
    } else {
      struct XYZ: Codable { var x: Double; var y: Double; var z: Double }
      let v = try c.decode(XYZ.self, forKey: .er)
      erX = v.x
      erY = v.y
      erZ = v.z
    }
  }

  public func encode(to encoder: Encoder) throws {
    var c = encoder.container(keyedBy: CodingKeys.self)
    try c.encode(id, forKey: .id)
    try c.encode(name, forKey: .name)
    try c.encode(shape, forKey: .shape)
    try c.encodeIfPresent(shapeArgs, forKey: .shapeArgs)
    try c.encode(body, forKey: .body)
    try c.encode(eye, forKey: .eye)
    try c.encode(eyes, forKey: .eyes)
    try c.encodeIfPresent(surface, forKey: .surface)
    try c.encodeIfPresent(glide, forKey: .glide)
    try c.encodeIfPresent(texture, forKey: .texture)
    struct XYZ: Codable { var x: Double; var y: Double; var z: Double }
    try c.encode(XYZ(x: erX, y: erY, z: erZ), forKey: .er)
  }
}

/// What a body is MADE of. Pure declaration — a ramp and its highlights, with no
/// mention of any character, so every surface works on every body. The catalog
/// itself is SURFACES in Paint.swift; see src/registry/surfaces.ts.
///
/// `stops` absent means the plain three-stop light/mid/dark ramp, which is every
/// character that existed before glass.
public struct SurfaceStop {
  public var offset: Double
  /// Nil means "the user's own body colour".
  public var color: String?
  public var opacity: Double
  public init(offset: Double, color: String?, opacity: Double) {
    self.offset = offset
    self.color = color
    self.opacity = opacity
  }
}

/// A specular highlight, wrapped onto the sphere like the blush.
public struct SurfaceGlint {
  public var id: String
  public var w: Double
  public var h: Double
  public var x: Double
  public var y: Double
  public var angle: Double
  public var opacity: Double
  public init(
    id: String, w: Double, h: Double, x: Double, y: Double, angle: Double, opacity: Double
  ) {
    self.id = id
    self.w = w
    self.h = h
    self.x = x
    self.y = y
    self.angle = angle
    self.opacity = opacity
  }
}

public struct SurfaceSpec {
  public var id: String
  public var label: String
  public var stops: [SurfaceStop]?
  public var glints: [SurfaceGlint]?
  public init(
    id: String, label: String, stops: [SurfaceStop]? = nil, glints: [SurfaceGlint]? = nil
  ) {
    self.id = id
    self.label = label
    self.stops = stops
    self.glints = glints
  }
}

public final class EyeStyleSpec {
  public var id: String = ""
  public var label: String = ""
  public var sclera: String?
  public var scale: Double?
  public var sx: Double?
  public var sy: Double?
  public var tilt: Double?
  public var rot: Double?
  public var spacing: Double?
  public var cap: Double?
  public var ox: Double?
  public var oy: Double?
  public var scleraFill: String?
  public var ir: Double?
  public var ish: String?
  public var isx: Double?
  public var isy: Double?
  public var ix: Double?
  public var iy: Double?
  public var irisFill: String?
  public var pr: Double?
  public var pupShape: String?
  public var psx: Double?
  public var psy: Double?
  public var px: Double?
  public var py: Double?
  public var pupilFill: String?
  public var gl: Double?
  public var glx: Double?
  public var gly: Double?
  public var glintFill: String?
  public var mono: Bool = false
  public var three: Bool = false
  public var R: EyeStyleSpec?
  fileprivate var merged: EyeStyleSpec?

  public init() {}

  fileprivate func copy() -> EyeStyleSpec {
    let s = EyeStyleSpec()
    s.id = id; s.label = label; s.sclera = sclera; s.scale = scale; s.sx = sx; s.sy = sy
    s.tilt = tilt; s.rot = rot; s.spacing = spacing; s.cap = cap; s.ox = ox; s.oy = oy
    s.scleraFill = scleraFill; s.ir = ir; s.ish = ish; s.isx = isx; s.isy = isy; s.ix = ix
    s.iy = iy; s.irisFill = irisFill; s.pr = pr; s.pupShape = pupShape; s.psx = psx
    s.psy = psy; s.px = px; s.py = py; s.pupilFill = pupilFill; s.gl = gl; s.glx = glx
    s.gly = gly; s.glintFill = glintFill; s.mono = mono; s.three = three
    return s
  }

  /// The right eye's style: this one, with `R`'s set fields laid over it. Cached
  /// exactly as the TypeScript `_r` field is.
  public func rightEye() -> EyeStyleSpec {
    if let m = merged { return m }
    guard let o = R else { return self }
    let s = copy()
    if o.sclera != nil { s.sclera = o.sclera }
    if o.scale != nil { s.scale = o.scale }
    if o.sx != nil { s.sx = o.sx }
    if o.sy != nil { s.sy = o.sy }
    if o.tilt != nil { s.tilt = o.tilt }
    if o.rot != nil { s.rot = o.rot }
    if o.spacing != nil { s.spacing = o.spacing }
    if o.cap != nil { s.cap = o.cap }
    if o.ox != nil { s.ox = o.ox }
    if o.oy != nil { s.oy = o.oy }
    if o.scleraFill != nil { s.scleraFill = o.scleraFill }
    if o.ir != nil { s.ir = o.ir }
    if o.ish != nil { s.ish = o.ish }
    if o.isx != nil { s.isx = o.isx }
    if o.isy != nil { s.isy = o.isy }
    if o.ix != nil { s.ix = o.ix }
    if o.iy != nil { s.iy = o.iy }
    if o.irisFill != nil { s.irisFill = o.irisFill }
    if o.pr != nil { s.pr = o.pr }
    if o.pupShape != nil { s.pupShape = o.pupShape }
    if o.psx != nil { s.psx = o.psx }
    if o.psy != nil { s.psy = o.psy }
    if o.px != nil { s.px = o.px }
    if o.py != nil { s.py = o.py }
    if o.pupilFill != nil { s.pupilFill = o.pupilFill }
    if o.gl != nil { s.gl = o.gl }
    if o.glx != nil { s.glx = o.glx }
    if o.gly != nil { s.gly = o.gly }
    if o.glintFill != nil { s.glintFill = o.glintFill }
    merged = s
    return s
  }
}

public struct Step {
  public var expressionId: String
  public var transitionMs: Double
  public var transition: String
  public var holdMs: Double
  public var eyeShape: String?
  /// Keyed by pose-field index.
  public var spin: [Int: Double]?
  /// How flushed this step is, 0..1. Only meaningful on a mood with a
  /// `flush` spec; absent reads as 0.
  public var flush: Double?

  public init(
    _ expressionId: String, _ transitionMs: Double, _ transition: String, _ holdMs: Double,
    eyeShape: String? = nil, spin: [Int: Double]? = nil, flush: Double? = nil
  ) {
    self.expressionId = expressionId
    self.transitionMs = transitionMs
    self.transition = transition
    self.holdMs = holdMs
    self.eyeShape = eyeShape
    self.spin = spin
    self.flush = flush
  }
}

/// Emotion flush — Angry reddening, Shy blushing. See src/engine/types.ts.
public struct FlushSpec {
  public var mode: String
  public var color: String
  public var hi: String?
  public var lo: String?
  public var tauMs: Double
  public init(mode: String, color: String, hi: String? = nil, lo: String? = nil, tauMs: Double) {
    self.mode = mode
    self.color = color
    self.hi = hi
    self.lo = lo
    self.tauMs = tauMs
  }
}

/// A coloured fill laid OVER the body and clipped to it. Generic on purpose —
/// the blush uses it now, a per-topper colour fits it unchanged. See
/// src/engine/types.ts for why this is not unioned into the body path.
public struct Overlay {
  public var id: String
  public var o: Outline
  public var color: String
  public var opacity: Double
  /// Gaussian blur radius; 0 for everything but a cheek. The one authorised
  /// exception to RULES.md §1, and the one place the platforms may differ.
  public var blur: Double
}

public struct BlinkSpec {
  public var enabled: Bool
  public var initialDelayMs: Double
  public var minIntervalMs: Double
  public var maxIntervalMs: Double
  public var durationMs: Double
  public var double: Bool = false
}

public struct MotionSpec {
  public var id: String
  public var name: String
  public var bodyMotion: String
  public var motionScale: Double?
  public var eyeMotion: String
  public var hop: Bool = false
  public var wink: Bool = false
  public var flush: FlushSpec? = nil
  public var steps: [Step]
  public var blink: BlinkSpec
}

public struct TopperLoop {
  public var pts: [Vec3]
  public var hole: Bool = false
}

public struct TopperSpec {
  public var id: String
  public var label: String
  public var loops: [TopperLoop]
  public var thickness: Double = 0
}

public struct CharacterConfig: Codable {
  public var characterId: String
  public var eyeStyleId: String
  public var motionId: String
  public var topperId: String

  public var size: Double
  public var stretchX: Double
  public var stretchY: Double
  public var depth: Double
  public var perspective: Double

  public var turn: Double
  public var tilt: Double
  public var lean: Double

  public var bodyColor: String
  public var lightColor: String
  public var shadowColor: String
  public var shine: Double
  public var shadow: Double
  public var lightX: Double
  public var lightY: Double
  public var lightSpread: Double
  public var gloss: Double
  public var rim: Double
  public var rimColor: String

  public var eyeColor: String
  public var irisColor: String
  public var pupilColor: String
  public var glintColor: String
  public var eyeWidth: Double
  public var eyeHeight: Double
  public var eyeSpacing: Double
  public var eyeRaise: Double
  public var eyeAngle: Double
  public var irisSize: Double
  public var pupilSize: Double
  public var glintSize: Double
  /// Whether a MOOD is allowed to swap the eye outline — hearts on Happy,
  /// stars on Excited, gems on Thinking. On by default, because the default of
  /// a param is the constant it replaced; off, the mood plays unchanged and the
  /// eyes keep the style they were given.
  ///
  /// Declared HERE, between `glintSize` and `speed`, for the same reason
  /// `glide` names its own position: a struct's memberwise init takes its
  /// arguments in declaration order and `configLiteral` in src/export/swift.ts
  /// emits them `glintSize:, eyeMorph:, speed:`. Moving one without the other
  /// breaks every downloaded Xcode project and nothing in this package.
  ///
  /// It carries no default on purpose. A default would let a stale
  /// corpus/frames.json decode and quietly test the wrong thing — Swift does
  /// not apply property defaults for missing keys, so demanding it is what
  /// makes `npm run swift:check` fail loudly until the corpus is regenerated.
  public var eyeMorph: Bool

  public var speed: Double
  public var motionAmount: Double
  public var blink: Bool
  public var blinkRate: Double
  /// Whether a mood that reddens or blushes is allowed to.
  public var flush: Bool = true
  /// Whether a character that CAN glide does. On by default — PORTING.md §4:
  /// a param's default is the constant it replaced, and the design's ghost
  /// glides unconditionally. A no-op on every spec with no `glide` block.
  ///
  /// Declared HERE, between `flush` and `surfaceId`, because a struct's
  /// memberwise init takes its arguments in declaration order and
  /// `configLiteral` in src/export/swift.ts emits them `flush:, glide:,
  /// surfaceId:`. Reordering these two breaks every downloaded Xcode project
  /// and nothing in this package.
  public var glide: Bool = true
  /// What the body is made of — an id into SURFACES (Paint.swift). "solid" is
  /// every character that existed before glass and leaves the paint exactly as
  /// it was. Seeded from `CharacterSpec.surface` when a character is picked.
  public var surfaceId: String = "solid"
  /// Per-mood flush colour override, keyed by motion id. Sparse.
  public var flushColors: [String: String] = [:]
  public var motionParams: [String: [String: Double]]

  public var topperSize: Double
  public var topperSpread: Double
  /// Stretch up, anchored at the weld — see the note in src/engine/types.ts.
  public var topperHeight: Double
  /// Slide left / right, applied before the tilt.
  public var topperAcross: Double
  public var topperLift: Double
  public var topperTilt: Double
  public var topperDepth: Double
  /// The topper's own colour. Empty means it takes the body's gradient, which
  /// is the default and what it has always done. Set, it becomes an `Overlay`
  /// filled over the body and clipped to it — the one nonzero path is never
  /// split, so the weld stays seamless. See src/engine/types.ts.
  public var topperColor: String = ""

  // --- texture ---------------------------------------------------------
  //
  // Declared LAST, and every one of them carries a default. Both facts are
  // deliberate.
  //
  // Last, because a struct's memberwise init takes its arguments in
  // declaration order and `configLiteral` in src/export/swift.ts emits them in
  // that order — appending is the one edit that cannot break a downloaded
  // Xcode project that was generated before the field existed.
  //
  // Defaulted, unlike `eyeMorph`, because the opposite of what `eyeMorph`
  // wanted is true here: the committed corpus was recorded before textures
  // existed and must go on decoding unchanged. A default is what lets it, and
  // "none" is exactly the state those frames were recorded in.

  /// What is printed on the body — an id into TEXTURES (Textures.swift).
  public var textureId: String = "none"
  /// Per-layer colour overrides, keyed `<textureId>:<layerIndex>`. Sparse:
  /// absent means the texture's own authored colour.
  public var textureColors: [String: String] = [:]
  /// Multiplier on each layer's authored stroke width.
  public var textureWidth: Double = 1
  /// Multiplier on each layer's authored opacity.
  public var textureOpacity: Double = 1
  /// Multiplier on the subdivision frequency a texture asks for.
  public var textureDensity: Double = 1
}

/// Flat, already-quantized coordinates plus subpath boundaries — the same
/// contract as the TypeScript `Outline`. `ends[k]` is an index in POINTS.
public struct Outline {
  public var pts: [Double] = []
  public var ends: [Int] = []
  public init() {}
  public init(pts: [Double], ends: [Int]) {
    self.pts = pts
    self.ends = ends
  }
  public var isEmpty: Bool { return ends.isEmpty }
}

public struct EyeGeom {
  public var sclera: Outline
  public var op: Double
  public var iris: Outline?
  public var pupil: Outline?
  public var glint: Outline?
  public var pop: Double
}

public struct FrameTransform {
  public var tx: Double = 0
  public var ty: Double = 0
  public var rot: Double = 0
  public var sx: Double = 1
  public var sy: Double = 1
}

/// One drawn layer of the texture — a skin printed on the body's own surface.
///
/// Its own field rather than an `Overlay`: an overlay is a FILL with no width,
/// and these are stroked as often as filled. `closed` is a property of the
/// whole layer and not of each subpath, and that is not a simplification —
/// every layer the nine textures build is homogeneous.
///
/// An empty string for `fill` or `stroke` means "none". Not nil, so a renderer
/// never has to decide what absence means.
public struct TextureLayer {
  public var o: Outline
  /// Whether each subpath closes. Per LAYER by construction.
  public var closed: Bool
  /// "" means none.
  public var fill: String
  /// "" means none.
  public var stroke: String
  /// Stroke width in the character's own units, NOT in points: it is on the
  /// same grid as every coordinate, so the weave scales with the character.
  public var width: Double
  public var opacity: Double

  public init(
    o: Outline, closed: Bool, fill: String, stroke: String, width: Double, opacity: Double
  ) {
    self.o = o
    self.closed = closed
    self.fill = fill
    self.stroke = stroke
    self.width = width
    self.opacity = opacity
  }
}

public struct Frame {
  public var body: Outline
  public var transform: FrameTransform
  public var eyeL: EyeGeom?
  public var eyeR: EyeGeom?
  public var eyeC: EyeGeom?
  /// Coloured fills over the body, clipped to it. Empty on 28 of the 30 moods.
  public var overlays: [Overlay] = []
  /// The body ramp REPLACED for this frame — Angry reddening. Nil otherwise.
  public var ramp: (light: String, mid: String, dark: String)? = nil
  /// The texture's layers, back to front. Empty unless one is picked.
  public var texture: [TextureLayer] = []
}

public struct DragState {
  public var x: Double = 0
  public var y: Double = 0
  public var active: Bool = false
  public init(x: Double = 0, y: Double = 0, active: Bool = false) {
    self.x = x
    self.y = y
    self.active = active
  }
}

public struct RenderInput {
  public var config: CharacterConfig
  public var style: EyeStyleSpec
  public var topper: TopperSpec?
  public var drag: DragState
  public init(
    config: CharacterConfig, style: EyeStyleSpec, topper: TopperSpec?, drag: DragState
  ) {
    self.config = config
    self.style = style
    self.topper = topper
    self.drag = drag
  }
}
