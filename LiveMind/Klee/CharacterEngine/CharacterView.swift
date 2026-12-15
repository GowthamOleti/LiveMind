#if canImport(SwiftUI)
  import SwiftUI

  @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
  extension Color {
    /// Explicitly sRGB. SwiftUI does not guarantee which space a `Color`
    /// interpolates in, and the web and Skia both work in sRGB — so the space is
    /// named here rather than inherited from whatever the view hierarchy is
    /// doing. RULES.md §3.
    static func srgbHex(_ hex: String, opacity: Double = 1) -> Color {
      let s = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
      let n = Int(s, radix: 16) ?? 0
      return Color(
        .sRGB,
        red: Double((n >> 16) & 255) / 255,
        green: Double((n >> 8) & 255) / 255,
        blue: Double(n & 255) / 255,
        opacity: opacity)
    }
  }

  @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
  func makePath(_ o: Outline?) -> Path {
    var path = Path()
    guard let o = o, !o.ends.isEmpty else { return path }
    var start = 0
    for end in o.ends {
      path.move(to: CGPoint(x: o.pts[start * 2], y: o.pts[start * 2 + 1]))
      var i = start + 1
      while i < end {
        path.addLine(to: CGPoint(x: o.pts[i * 2], y: o.pts[i * 2 + 1]))
        i += 1
      }
      path.closeSubpath()
      start = end
    }
    return path
  }

  /// The same walk, leaving every subpath OPEN.
  ///
  /// The texture's wireframe layers are runs of line, not regions, and a run
  /// that closes draws a chord back to where it started — a visible extra edge
  /// across the head. Its own function rather than a flag on `makePath`,
  /// because that one is on the body's path and runs every frame.
  @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
  func makeOpenPath(_ o: Outline?) -> Path {
    var path = Path()
    guard let o = o, !o.ends.isEmpty else { return path }
    var start = 0
    for end in o.ends {
      path.move(to: CGPoint(x: o.pts[start * 2], y: o.pts[start * 2 + 1]))
      var i = start + 1
      while i < end {
        path.addLine(to: CGPoint(x: o.pts[i * 2], y: o.pts[i * 2 + 1]))
        i += 1
      }
      start = end
    }
    return path
  }

  /// The character.
  ///
  ///     CharacterView()
  ///     CharacterView(mood: "spin")
  ///
  /// It draws itself and nothing else — no background, transparent everywhere,
  /// so it sits on whatever the app already has.
  @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
  public struct CharacterView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public var spec: CharacterSpec
    public var config: CharacterConfig
    public var mood: String?
    /// What the character is saying. THE TWO ARE THE TWO SECTIONS: naming a
    /// `mood` shows no glyph, naming a `says` plays that impression and the
    /// mood it comes with. Nil on both is whatever was exported.
    public var says: String?
    public var interactive: Bool
    /// Draw the texture this character was exported wearing. On by default,
    /// because the default of a param is the value it replaced.
    ///
    /// It works by putting the texture id back to "none", which is the same
    /// thing the studio's own picker does, so "off" is not a second rendering
    /// path: it is the character with no texture. The React Native and web
    /// components take the same flag, spelled the same.
    public var texture: Bool
    /// The baked catalogue — see `Impression.swift`. Nil is a character that
    /// says nothing and draws exactly what it drew before this existed.
    public var impression: BakedImpression?

    /// The stage is drawn far larger than the design's own tile, so it needs a
    /// finer slicing — see PORTING.md §1.
    private let detail: Double = 3

    /// Everything the draw loop mutates, in ONE reference type.
    ///
    /// `@State` structs mutated from inside a `Canvas` closure are not kept by
    /// SwiftUI — that is why the drag never decayed here while it did on the
    /// other two platforms. A class survives the draw.
    private final class Runtime {
      var avatar: KleeAvatar?
      let drag = DragMotion()
      /// The impression runs on its own clock, started when the view first draws.
      var impStartMs: Double = -1
      /// What was being said when the clock last started.
      var impSaid: String = ""
      var lastFrameMs: Double = -1
      var lastTranslation: CGSize = .zero
      var lastMoveMs: Double = -1
    }

    @State private var rt = Runtime()

    public init(
      spec: CharacterSpec, config: CharacterConfig, mood: String? = nil, says: String? = nil,
      interactive: Bool = true, texture: Bool = true, impression: BakedImpression? = nil
    ) {
      self.spec = spec
      self.config = config
      self.mood = mood
      self.says = says
      self.interactive = interactive
      self.texture = texture
      self.impression = impression
    }

    private var effective: CharacterConfig {
      var c = config
      // The texture toggle is applied to the CONFIG rather than to the drawing,
      // so "off" costs nothing to compute as well as nothing to paint.
      if !texture { c.textureId = "none" }
      // An explicit mood wins. Otherwise, if something is being said, it brings
      // its own mood — an impression is the cross AND the head shake.
      if let m = mood {
        c.motionId = m
        return c
      }
      if let imp = impression, let item = imp.plan(says: says, mood: nil) {
        c.motionId = item.motionId
        return c
      }
      return c
    }

    public var body: some View {
      let cfg = effective
      let paint = bodyPaint(cfg, spec)
      let style = EYE_STYLE_BY_ID[cfg.eyeStyleId] ?? EYE_STYLES[0]
      let motion = MOTION_BY_ID[cfg.motionId] ?? MOTIONS[0]
      let topper = topperById(cfg.topperId, detail)

      return GeometryReader { geo in
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
          Canvas { ctx, size in
            if rt.avatar == nil { rt.avatar = createAvatar(spec, motion, true, 4.3, detail) }
            let A = rt.avatar!
            if A.motion.id != motion.id { play(A, motion) }

            let now = timeline.date.timeIntervalSince1970 * 1000
            // Elapsed time, so the settle is the same at 60Hz and 120Hz. The
            // rule itself lives in the engine, shared with the other two.
            let dt = rt.lastFrameMs < 0 ? 0 : now - rt.lastFrameMs
            rt.lastFrameMs = now
            stepDrag(rt.drag, dt)

            let frame = computeFrame(
              A, now,
              RenderInput(config: cfg, style: style, topper: topper, drag: rt.drag.state))

            // The box is computed, never assumed — a Canvas clips to its bounds
            // and the design's own -150..150 is smaller than the character.
            let extent = contentExtent(spec, cfg, topper, motion)
            // An impression floats ABOVE the head, so the box grows upward —
            // and sideways to match, because a Canvas fits by its smaller side
            // and a taller box would otherwise shrink the character rather than
            // making room. Reserved for the MAXIMUM allowed glyph, so no
            // setting ever rescales the character. Same rule as the web's.
            var impTop = extent
            var impHalf = extent
            if let imp = impression {
              let reserve =
                impressionReach(
                  rim: imp.input.rim, size: IMPRESSION_SIZE_MAX, height: IMPRESSION_HEIGHT_MAX)
                / max(cfg.size, 1e-6)
              impTop = max(extent, reserve)
              impHalf = (impTop + extent) / 2
            }
            let k = min(size.width, size.height) / (impHalf * 2)
            ctx.translateBy(x: size.width / 2, y: size.height / 2 + (impTop - extent) / 2 * k)
            ctx.scaleBy(x: k, y: k)

            // The one transform a platform is handed, and it is a value the
            // engine computed — not a modifier this view invented. RULES.md §1.
            ctx.translateBy(x: frame.transform.tx, y: frame.transform.ty)
            ctx.rotate(by: .degrees(frame.transform.rot))
            ctx.scaleBy(x: frame.transform.sx, y: frame.transform.sy)

            // Behind the body, so the droplets are born inside the skull and
            // climb out through the crown.
            //
            // The gooey merge is a blur followed by a steep alpha threshold —
            // the second named exception to RULES.md §1, and the exact analogue
            // of the web's feGaussianBlur + feColorMatrix and of Skia's Blur +
            // ColorMatrix. `drawLayer` is what gives the two filters something
            // to composite against; the layer holds only the impression.
            if let imp = impression, let item = imp.plan(says: says, mood: mood) {
              // A new thing to say starts its own cycle, rather than inking in
              // halfway through the last sentence.
              if rt.impStartMs < 0 || rt.impSaid != item.id {
                rt.impStartMs = now
                rt.impSaid = item.id
              }
              let f = impressionFrame(
                item.plan,
                ImpressionInput(
                  rim: imp.input.rim, size: imp.input.size, height: imp.input.height,
                  drops: imp.input.drops, t: (now - rt.impStartMs) * imp.speed))
              // THE NESTING IS THE WHOLE TRICK. A filter added to a
              // GraphicsContext applies to each drawing operation made with it,
              // so putting the pair inside the layer blurs every droplet on its
              // own — soft edges, no merge, and a threshold with nothing to bite
              // on. The filters belong on the OUTER context; `drawLayer`
              // composites the droplets and the glyph into one image first, and
              // the blur-then-cut then runs over that image. That is what turns
              // two overlapping droplets into one blob with a neck.
              // TWO NESTED LAYERS, and the nesting is the whole trick.
              //
              // A filter added to a GraphicsContext applies to each drawing
              // operation made with it — so a blur added beside the droplets
              // blurs every droplet on its own: soft edges, no merge, and a
              // threshold with nothing to bite on. Each filter needs its own
              // `drawLayer` to composite against, and the two must run in a
              // definite order (SwiftUI does not promise one for two filters on
              // the same context). Outermost is the cut, so the pipeline reads
              // draw -> composite -> blur -> composite -> threshold, which is
              // exactly what the web's feGaussianBlur + feColorMatrix does and
              // what Skia's MakeColorFilter(matrix, MakeBlur(...)) does.
              var cut = ctx
              cut.addFilter(.alphaThreshold(min: 0.458, color: .srgbHex(imp.ink)))
              cut.drawLayer { blurred in
              var goo = blurred
              goo.addFilter(.blur(radius: 4.5))
              goo.drawLayer { layer in
                for d in f.drops {
                  layer.fill(
                    Path(ellipseIn: CGRect(x: d.x - d.r, y: d.y - d.r, width: d.r * 2, height: d.r * 2)),
                    with: .color(.srgbHex(imp.ink)))
                }
                if let g = f.glyph {
                  var gc = layer
                  gc.opacity = f.glyphOpacity
                  gc.fill(makePath(g), with: .color(.srgbHex(imp.ink)))
                }
              }
              }
            }

            var body = makePath(frame.body)
            body = body.applying(.identity)

            // The emotion flush's ramp REPLACES the config's three stops while
            // Angry reddens. The colours were mixed by the engine (RULES.md §3),
            // so this picks one of two finished answers and never blends.
            let rampLight = frame.ramp?.light ?? paint.light
            let rampMid = frame.ramp?.mid ?? paint.mid
            let rampDark = frame.ramp?.dark ?? paint.dark
            // A surface material replaces the ramp wholesale; without one this is
            // the three-stop light/mid/dark every character has always had. Only
            // the three-stop form takes the flush retint, because the flush is a
            // light/mid/dark idea and a glass body is the documented
            // cfg.flush = false state. See BodyPaint.stops in Paint.swift.
            let ramp =
              paint.stops.map { st in
                Gradient(
                  stops: st.map {
                    .init(color: .srgbHex($0.color, opacity: $0.opacity), location: $0.offset)
                  })
              }
              ?? Gradient(stops: [
                .init(color: .srgbHex(rampLight), location: 0),
                .init(color: .srgbHex(rampMid), location: 0.5),
                .init(color: .srgbHex(rampDark), location: 1),
              ])

            // SwiftUI has no gradient matrix, so the CONTEXT is scaled and the
            // path is un-scaled into it. That is exactly what the web's
            // gradientTransform means, and it keeps a stretched head lit by an
            // ellipse on all three platforms rather than a circle on this one.
            func fillScaled(_ p: Path, _ shading: GraphicsContext.Shading) {
              var c = ctx
              c.scaleBy(x: paint.scaleX, y: paint.scaleY)
              let inv = CGAffineTransform(scaleX: 1 / paint.scaleX, y: 1 / paint.scaleY)
              c.fill(p.applying(inv), with: shading)
            }

            let bodyShading = GraphicsContext.Shading.radialGradient(
              ramp, center: CGPoint(x: paint.cx, y: paint.cy), startRadius: 0,
              endRadius: paint.r)

            fillScaled(body, bodyShading)

            // The body's hairline self-stroke, which closes the gaps between
            // slices. Suppressed by a TRANSLUCENT surface and only by one: the
            // body is one nonzero path of ~49 loops, and a stroke on a
            // see-through fill traces every ring and meridian, printing the whole
            // depth stack as seams through the glass. Tested as `!= false`, never
            // as a truthiness test — absent means "draw it". See BodyPaint.seam.
            if paint.seam != false {
              var strokeCtx = ctx
              strokeCtx.scaleBy(x: paint.scaleX, y: paint.scaleY)
              let inv = CGAffineTransform(scaleX: 1 / paint.scaleX, y: 1 / paint.scaleY)
              strokeCtx.stroke(
                body.applying(inv), with: bodyShading,
                style: StrokeStyle(lineWidth: 3 / max(paint.scaleX, paint.scaleY), lineCap: .round, lineJoin: .round))
            }

            // The texture, over the body and UNDER the light washes, so a lit
            // head shades its own skin rather than wearing flat ink on top of
            // its highlight. Clipped to the body, which is operation (4).
            //
            // A layer is either filled or stroked, never both — the engine
            // sends one of the two as an empty string. Iterate the list; the
            // draw order IS the array order, back to front.
            if !frame.texture.isEmpty {
              var texCtx = ctx
              texCtx.clip(to: body)
              for L in frame.texture {
                texCtx.opacity = L.opacity
                if L.stroke.isEmpty {
                  texCtx.fill(makePath(L.o), with: .color(.srgbHex(L.fill)))
                } else {
                  texCtx.stroke(
                    L.closed ? makePath(L.o) : makeOpenPath(L.o),
                    with: .color(.srgbHex(L.stroke)),
                    style: StrokeStyle(lineWidth: L.width, lineCap: .round, lineJoin: .round))
                }
              }
            }

            if let rim = paint.rim {
              let g = Gradient(stops: [
                .init(color: .srgbHex(rim.color, opacity: 0), location: rim.inner),
                .init(color: .srgbHex(rim.color, opacity: rim.opacity), location: 1),
              ])
              fillScaled(
                body,
                .radialGradient(g, center: .zero, startRadius: 0, endRadius: rim.r))
            }
            if let gloss = paint.gloss {
              let g = Gradient(stops: [
                .init(color: .srgbHex(gloss.color, opacity: gloss.opacity), location: 0),
                .init(color: .srgbHex(gloss.color, opacity: gloss.opacity * 0.3), location: 0.45),
                .init(color: .srgbHex(gloss.color, opacity: 0), location: 1),
              ])
              fillScaled(
                body,
                .radialGradient(
                  g, center: CGPoint(x: gloss.cx, y: gloss.cy), startRadius: 0,
                  endRadius: gloss.r))
            }

            // Operation (4): clip to the body path, eye layers only.
            var eyeCtx = ctx
            eyeCtx.clip(to: body)
            // Shy's blush, under the eyes and inside the head's clip. The blur
            // is the one authorised exception to RULES.md §1 — see Overlay.blur
            // in Types.swift — and the only place the three platforms are not
            // expected to agree at the pixel bar.
            for v in frame.overlays {
              var layer = eyeCtx
              layer.opacity = v.opacity
              if v.blur > 0 { layer.addFilter(.blur(radius: v.blur)) }
              layer.fill(makePath(v.o), with: .color(.srgbHex(v.color)))
            }
            for g in [frame.eyeL, frame.eyeR, frame.eyeC] {
              guard let g = g else { continue }
              eyeCtx.opacity = g.op
              eyeCtx.fill(makePath(g.sclera), with: .color(.srgbHex(cfg.eyeColor)))
              eyeCtx.opacity = g.pop
              if let p = g.iris { eyeCtx.fill(makePath(p), with: .color(.srgbHex(cfg.irisColor))) }
              if let p = g.pupil {
                eyeCtx.fill(makePath(p), with: .color(.srgbHex(cfg.pupilColor)))
              }
              if let p = g.glint {
                eyeCtx.fill(makePath(p), with: .color(.srgbHex(cfg.glintColor)))
              }
            }
          }
          .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(Color.clear)
        .contentShape(Rectangle())
        .gesture(interactive ? dragGesture : nil)
      }
    }

    private var dragGesture: some Gesture {
      DragGesture()
        .onChanged { v in
          let now = Date().timeIntervalSince1970 * 1000
          let dt = rt.lastMoveMs < 0 ? 16 : now - rt.lastMoveMs
          rt.lastMoveMs = now
          rt.drag.active = true
          moveDrag(
            rt.drag,
            v.translation.width - rt.lastTranslation.width,
            v.translation.height - rt.lastTranslation.height,
            dt)
          rt.lastTranslation = v.translation
        }
        .onEnded { _ in
          rt.drag.active = false
          rt.lastTranslation = .zero
          rt.lastMoveMs = -1
        }
    }
  }
#endif
