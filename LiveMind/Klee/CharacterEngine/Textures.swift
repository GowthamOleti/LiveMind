import Foundation

// The texture catalog — a transcription of src/registry/textures.ts, in the
// same order and with the same numbers. Nine skins from design screen 34's
// texture strip; four of them animate.
//
// FOUR LAYERS, MAXIMUM, and each one is homogeneous — every subpath a layer
// carries is either closed (`poly`, `quad`, `disc`) or open (`line`). That is
// a property the sheet already has, and it is what lets one `Outline` per
// layer carry the geometry with a single `closed` flag.

/// One drawn layer: what it is made of, and how it is painted. `fill` and
/// `stroke` are empty strings for "none", the same contract the frame carries.
public struct TextureLayerSpec {
  public let name: String
  /// "poly" closes every subpath; "line" leaves them open.
  public let kind: String
  public let fill: String
  public let stroke: String
  public let w: Double
  public let op: Double

  public init(
    name: String, kind: String, fill: String = "", stroke: String = "", w: Double = 1,
    op: Double = 1
  ) {
    self.name = name
    self.kind = kind
    self.fill = fill
    self.stroke = stroke
    self.w = w
    self.op = op
  }
}

public struct TextureSpec {
  public let id: String
  public let label: String
  /// The body colour this texture was authored over. The studio seeds it when
  /// the texture is picked; a download has it baked already.
  public let base: String
  public let layers: [TextureLayerSpec]
  /// Places geometry into one sink per layer.
  public let build: (([TexSink], TexCtx) -> Void)?

  public init(
    id: String, label: String, base: String = "", layers: [TextureLayerSpec] = [],
    build: (([TexSink], TexCtx) -> Void)? = nil
  ) {
    self.id = id
    self.label = label
    self.base = base
    self.layers = layers
    self.build = build
  }
}

public let TEXTURES: [TextureSpec] = [
  TextureSpec(id: "none", label: "None"),

  TextureSpec(
    id: "hex", label: "Hex", base: "#d8201c",
    layers: [TextureLayerSpec(name: "Lines", kind: "poly", stroke: "#0b0d10", w: 0.9)],
    build: { L, cx in
      for c in cx.cells(8) { cx.poly(L[0], c.v, c.n) }
    }),

  TextureSpec(
    id: "camo", label: "Camo", base: "#3f4636",
    layers: [
      TextureLayerSpec(name: "Mid", kind: "poly", fill: "#5e6a46"),
      TextureLayerSpec(name: "Shadow", kind: "poly", fill: "#20241b"),
      TextureLayerSpec(name: "Sand", kind: "poly", fill: "#8c8b63"),
    ],
    build: { L, cx in
      for c in cx.cells(9) {
        let n = cx.noise(c.n, 3.1)
        if n > 1.15 {
          cx.poly(L[2], c.v, c.n)
        } else if n > -0.1 {
          cx.poly(L[0], c.v, c.n)
        } else if n < -1.5 {
          cx.poly(L[1], c.v, c.n)
        }
      }
    }),

  TextureSpec(
    id: "wire", label: "Wire", base: "#0b1a22",
    layers: [
      // The far side of the cage, seen through the body. `line` routes every
      // hidden run here, which is why this layer exists at all.
      TextureLayerSpec(name: "Far side", kind: "line", stroke: "#1f6e78", w: 0.9, op: 0.55),
      TextureLayerSpec(name: "Grid", kind: "line", stroke: "#3be0ce", w: 1.1),
      TextureLayerSpec(name: "Nodes", kind: "poly", fill: "#3be0ce", op: 0.9),
    ],
    build: { L, cx in
      for k in 1..<11 {
        let lat = -1.4 + Double(k) * 0.255
        var p: [Vec3] = []
        for i in 0...72 { p.append(cx.sp(lat, Double(i) / 72 * Double.pi * 2)) }
        cx.line(L[1], p, true, L[0])
      }
      for k in 0..<14 {
        let lon = Double(k) / 14 * Double.pi * 2
        var p: [Vec3] = []
        for i in 0...48 {
          p.append(cx.sp(-Double.pi / 2 + Double.pi * (Double(i) / 48), lon))
        }
        cx.line(L[1], p, false, L[0])
      }
      var k = 1
      while k < 11 {
        var j = 0
        while j < 14 {
          cx.disc(L[2], cx.sp(-1.4 + Double(k) * 0.255, Double(j) / 14 * Double.pi * 2), 0.03)
          j += 3
        }
        k += 3
      }
    }),

  TextureSpec(
    id: "lava", label: "Lava", base: "#1a0d0a",
    layers: [
      TextureLayerSpec(name: "Crust", kind: "poly", fill: "#31160f"),
      TextureLayerSpec(name: "Ember", kind: "poly", fill: "#b3300f"),
      TextureLayerSpec(name: "Flow", kind: "poly", fill: "#f2892b"),
      TextureLayerSpec(name: "Core", kind: "poly", fill: "#ffe28a"),
    ],
    build: { L, cx in
      for c in cx.cells(9) {
        let v = cx.noise(c.n, 2.6) + cx.noise(c.n, 6.1) * 0.4
        if v > 2.0 {
          cx.poly(L[3], c.v, c.n)
        } else if v > 1.1 {
          cx.poly(L[2], c.v, c.n)
        } else if v > 0.35 {
          cx.poly(L[1], c.v, c.n)
        } else if v > -0.9 {
          cx.poly(L[0], c.v, c.n)
        }
      }
    }),

  TextureSpec(
    id: "nebula", label: "Nebula", base: "#0b0a1c",
    layers: [
      TextureLayerSpec(name: "Deep", kind: "poly", fill: "#2b1c4a", op: 0.9),
      TextureLayerSpec(name: "Cloud", kind: "poly", fill: "#7b3e8f", op: 0.75),
      TextureLayerSpec(name: "Glow", kind: "poly", fill: "#d96ba0", op: 0.6),
      TextureLayerSpec(name: "Stars", kind: "poly", fill: "#fff6d8"),
    ],
    build: { L, cx in
      for c in cx.cells(9) {
        let n = cx.noise(c.n, 2.2) + 0.5 * cx.noise(c.n, 5.3)
        if n > 2.3 {
          cx.poly(L[2], c.v, c.n)
        } else if n > 1.1 {
          cx.poly(L[1], c.v, c.n)
        } else if n > -0.4 {
          cx.poly(L[0], c.v, c.n)
        }
      }
      for k in 0..<34 {
        let kd = Double(k)
        cx.disc(
          L[3], cx.sp(cx.hash(kd * 4.7) * 1.4, cx.hash(kd * 8.9 + 2) * Double.pi),
          0.012 + abs(cx.hash(kd * 2.3)) * 0.016)
      }
    }),

  TextureSpec(
    id: "lightning", label: "Lightning", base: "#0a0a14",
    layers: [
      TextureLayerSpec(name: "Glow", kind: "line", stroke: "#3b4e8f", w: 5, op: 0.55),
      TextureLayerSpec(name: "Bolt", kind: "line", stroke: "#cfe0ff", w: 1.6),
      TextureLayerSpec(name: "Strike", kind: "poly", fill: "#ffffff"),
    ],
    build: { L, cx in
      // Eight beats a second, and every bolt is a pure function of which beat
      // it is — so the same moment always draws the same storm, on any frame
      // rate and on a replay. RULES.md §2.
      let beat = (cx.t * 8).rounded(.down)
      for k in 0..<4 {
        let kd = Double(k)
        if cx.hash(beat * 5.3 + kd * 41) < -0.5 { continue }
        var lat = cx.hash(beat * 7.7 + kd * 13) * 1.3
        var lon = cx.hash(beat * 3.1 + kd * 29) * Double.pi
        var pts: [Vec3] = [cx.sp(lat, lon)]
        for j in 0..<7 {
          let jd = Double(j)
          lat = cx.cl(lat + cx.hash(beat * 2.7 + kd * 11 + jd) * 0.3 - 0.16)
          lon += 0.2 + cx.hash(beat * 4.1 + kd * 17 + jd) * 0.26
          pts.append(cx.sp(lat, lon))
        }
        cx.line(L[0], pts, false)
        cx.line(L[1], pts, false)
        cx.disc(L[2], pts[pts.count - 1], 0.03)
      }
    }),

  TextureSpec(
    id: "plasma", label: "Plasma", base: "#12002a",
    layers: [
      TextureLayerSpec(name: "Deep", kind: "poly", fill: "#3b0f6b"),
      TextureLayerSpec(name: "Mid", kind: "poly", fill: "#8b1e8c"),
      TextureLayerSpec(name: "Hot", kind: "poly", fill: "#e0457b"),
      TextureLayerSpec(name: "Core", kind: "poly", fill: "#ffd166"),
    ],
    build: { L, cx in
      for c in cx.cells(9) {
        let v =
          cx.noise(
            (c.n.0 + 0.3 * sin(cx.t * 0.5), c.n.1, c.n.2 + 0.3 * cos(cx.t * 0.4)), 2.4)
          + sin(cx.t * 0.9 + c.n.1 * 4)
        if v > 2.3 {
          cx.poly(L[3], c.v, c.n)
        } else if v > 1.2 {
          cx.poly(L[2], c.v, c.n)
        } else if v > 0 {
          cx.poly(L[1], c.v, c.n)
        } else if v > -1.4 {
          cx.poly(L[0], c.v, c.n)
        }
      }
    }),

  TextureSpec(
    id: "ripple", label: "Ripple grid", base: "#08131c",
    layers: [
      TextureLayerSpec(name: "Far side", kind: "line", stroke: "#1c4e66", w: 1, op: 0.6),
      TextureLayerSpec(name: "Grid", kind: "line", stroke: "#5cd2f0", w: 1.3),
    ],
    build: { L, cx in
      for k in 0..<12 {
        let base = -1.32 + Double(k) * 0.24
        var p: [Vec3] = []
        for i in 0...64 {
          let lon = Double(i) / 64 * Double.pi * 2
          p.append(cx.sp(cx.cl(base + 0.11 * sin(3 * lon + cx.t * 2 + Double(k) * 0.6)), lon))
        }
        cx.line(L[1], p, true, L[0])
      }
      for k in 0..<16 {
        let lon0 = Double(k) / 16 * Double.pi * 2
        var p: [Vec3] = []
        for i in 0...36 {
          let lat = -1.4 + 2.8 * (Double(i) / 36)
          p.append(cx.sp(lat, lon0 + 0.09 * sin(4 * lat + cx.t * 1.7)))
        }
        cx.line(L[1], p, false, L[0])
      }
    }),

  TextureSpec(
    id: "strobe", label: "Strobe", base: "#0b0b0f",
    layers: [
      TextureLayerSpec(name: "Off", kind: "poly", fill: "#1e2228"),
      TextureLayerSpec(name: "Dim", kind: "poly", fill: "#6e7a88"),
      TextureLayerSpec(name: "Lit", kind: "poly", fill: "#f5f8fa"),
    ],
    build: { L, cx in
      for r in 0..<11 {
        for c in 0..<15 {
          let ph = sin(cx.t * 4 + Double(r) * 0.9 + Double(c) * 0.6)
          cx.quad(
            L[ph > 0.7 ? 2 : (ph > 0 ? 1 : 0)], -1.35 + Double(r) * 0.255,
            Double(c) / 15 * Double.pi * 2, 0.115, 0.185)
        }
      }
    }),
]

public let TEXTURE_BY_ID: [String: TextureSpec] = Dictionary(
  uniqueKeysWithValues: TEXTURES.map { ($0.id, $0) })
