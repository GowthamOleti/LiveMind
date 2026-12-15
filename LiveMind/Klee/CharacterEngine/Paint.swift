import Foundation

// The surface catalog — what the body is MADE of.
//
// A surface is pure declaration, like an eye style: a list of gradient stops and
// nothing else. It never mentions a character, so every material works on every
// body. Mirrors src/registry/surfaces.ts; it lives here rather than in a file of
// its own because MetalForge's `character/swift-engine.ts` names the Swift files
// it copies explicitly.
//
// THE ONE RULE FOR A NEW SURFACE. RULES.md §3 forbids asking a renderer to
// interpolate a visible distance: SVG interpolates gradient stops in
// non-premultiplied sRGB and Skia premultiplies, and for a pair of adjacent
// stops the two answers differ by `dAlpha * dRGB * t(1-t)`, peaking at
// `dAlpha * dRGB / 4`. Every opaque ramp satisfies it trivially (dAlpha = 0).
// Glass does not, which is why it ships seven stops and not the design's five:
// two of the design's four segments break the 2/255 bar (6.12 and 2.88), and
// each is split at its midpoint with `mix()` — our own sRGB lerp. The worst
// residual is 1.56/255. An inserted stop is the colour the authored ramp already
// passes through at that offset, so this is not re-authoring (PORTING.md §4).
public let SURFACES: [SurfaceSpec] = [
  // No stops — the body keeps the three-stop light/mid/dark ramp every character
  // has always had. `stops` stays nil, which is what keeps this addition
  // invisible to the corpus.
  SurfaceSpec(id: "solid", label: "Solid"),
]

public let SURFACE_BY_ID: [String: SurfaceSpec] = {
  var m: [String: SurfaceSpec] = [:]
  for s in SURFACES { m[s.id] = s }
  return m
}()

/// One stop of the body ramp, already resolved against the user's body colour.
public struct PaintStop {
  public var offset: Double
  public var color: String
  public var opacity: Double
}

public struct GlossPaint {
  public var cx: Double
  public var cy: Double
  public var r: Double
  public var color: String
  public var opacity: Double
}

public struct RimPaint {
  public var r: Double
  public var inner: Double
  public var color: String
  public var opacity: Double
}

public struct BodyPaint {
  public var light: String
  public var mid: String
  public var dark: String
  public var cx: Double
  public var cy: Double
  public var r: Double
  public var scaleX: Double
  public var scaleY: Double
  public var gloss: GlossPaint?
  public var rim: RimPaint?
  /// The ramp, REPLACED by a surface material. Nil — not empty — for every solid
  /// character, which is the whole design of this field: `JSON.stringify` drops
  /// undefined keys on the JS side, so the corpus's committed paint records did
  /// not move when glass arrived. Every renderer reads
  /// `stops ?? [light@0, mid@0.5, dark@1]`.
  public var stops: [PaintStop]?
  /// Set to `false` — and ONLY to false — when the body must not draw its own
  /// hairline self-stroke. Nil means it does, which is every character that
  /// existed before a translucent surface did.
  ///
  /// The body is ONE nonzero path of ~49 loops. An opaque fill composites once
  /// and the internal loop boundaries are invisible; a TRANSLUCENT one lets the
  /// stroke trace every ring and meridian, printing the whole depth stack as
  /// seams through the glass. The design suppresses exactly this.
  ///
  /// Every renderer must therefore test `seam != false`, never a truthiness test.
  public var seam: Bool?
}

private var extentCache: [String: Double] = [:]

public func bodyExtent(_ spec: CharacterSpec) -> Double {
  if let hit = extentCache[spec.id] { return hit }
  var m: Double = 0
  for p in shapePoints(spec.shape, spec.shapeArgs, 1) {
    let r = (p.0 * p.0 + p.1 * p.1).squareRoot()
    if r > m { m = r }
  }
  extentCache[spec.id] = m
  return m
}

public func bodyPaint(_ cfg: CharacterConfig, _ spec: CharacterSpec) -> BodyPaint {
  let base = max(spec.erX, spec.erY) * 1.5
  let cx = base * cfg.lightX
  let cy = base * cfg.lightY
  // The surface material, if this config picked one. A nil colour in a stop
  // means "the body colour the user chose", which is what keeps the Surface
  // section's Body picker meaningful on a glass character.
  let surface = SURFACE_BY_ID[cfg.surfaceId]
  let stops = surface?.stops?.map {
    PaintStop(offset: $0.offset, color: $0.color ?? cfg.bodyColor, opacity: $0.opacity)
  }
  return BodyPaint(
    light: mixHex(cfg.bodyColor, cfg.lightColor, cfg.shine),
    mid: cfg.bodyColor,
    dark: mixHex(cfg.bodyColor, cfg.shadowColor, cfg.shadow),
    cx: cx,
    cy: cy,
    r: base * cfg.lightSpread,
    scaleX: cfg.stretchX,
    scaleY: cfg.stretchY,
    gloss: cfg.gloss > 0
      ? GlossPaint(
        cx: cx, cy: cy, r: base * 0.46 * cfg.lightSpread, color: cfg.lightColor,
        opacity: cfg.gloss)
      : nil,
    rim: cfg.rim > 0
      ? RimPaint(r: bodyExtent(spec) * 1.01, inner: 0.76, color: cfg.rimColor, opacity: cfg.rim)
      : nil,
    stops: stops,
    // Any translucency at all suppresses the self-stroke. Written only when it
    // is false, so a solid character's paint is what it was before surfaces.
    seam: (stops?.contains { $0.opacity < 1 } ?? false) ? false : nil
  )
}

// --- per-mood knobs --------------------------------------------------------

public let MOTION_KNOB_DEFAULT: Double = 1

public func motionParam(_ params: [String: Double]?, _ id: String) -> Double {
  guard let p = params, let v = p[id] else { return MOTION_KNOB_DEFAULT }
  return v
}
