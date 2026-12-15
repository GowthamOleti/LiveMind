import SwiftUI

/// The jump Ask makes when it is sent off: the hyperspace shader in
/// Hyperspace.metal, exactly as written, drawn in the Tide's colours.
///
/// The shader plays one pass of its cycle: the stars pull out into streaks, a
/// flash, the tunnel, and a flash on the way out. It is timed so that the last
/// flash is full at the moment the lift lands, which is when Ask opens. Ask's page
/// is white, so that last flash is carried all the way to white and the page
/// comes out of it.
struct AskJump: View {
    /// Seconds since Ask was sent off.
    var time: Double
    /// When the lift lands and Ask opens.
    var lands: Double
    var size: CGSize
    var look = Look.aurora

    /// The colours and the feel. Change these to change how the jump looks; the
    /// shader itself is not touched.
    struct Look {
        /// The body of the tunnel and the glow the stars leave.
        var tint: Color
        var stars: Color
        /// The hot centre, and the brightest streaks.
        var core: Color
        /// The flash going in.
        var flare: Color
        var tunnel = Tunnel.kessel
        var starLight = 1.4
        var density = 1.0
        var starSize = 1.0
        var streak = 1.0
        var warpGlow = 0.55
        var tunnelLight = 1.0
        /// Kept low: the tunnel reads as light on black, not as a haze.
        var tunnelGlow = 0.5
        var exposure = 1.05
        var vignette = 0.9
        /// The flash going in, over the shader's own. The shader's is tone-mapped
        /// and comes out grey; this takes it up to light.
        var veil = Color(red: 0.94, green: 0.91, blue: 1)

        /// The Tide's aurora, as it is on black: indigo for the tunnel, cyan and
        /// near-white stars, a lavender heart.
        static let aurora = Look(tint: Color(tideHex: 0x4B50C6),
                                 stars: Color(tideHex: 0x5AD8F7),
                                 core: Color(tideHex: 0xE6EEF8),
                                 flare: Color(tideHex: 0xD9C3F7))
    }

    /// The four tunnels the shader can draw.
    enum Tunnel: Double { case kessel = 0, rays, storm, shards }

    /// When each part of the jump happens. These are the shader's own sums, so
    /// the page and the shader agree on the moment.
    struct Line {
        let lands: Double
        var tunnel = 1.7
        /// Everything that is not tunnel. Speeding up, the two flashes and the
        /// slowing down share it 48, 10, 10 and 32 in a hundred; Ask opens at the
        /// end of the second flash, so the slowing down is never seen.
        var rest: Double { (lands - tunnel) / 0.68 }
        var cycle: Double { rest + tunnel }
        var accel: Double { rest * 0.48 }
        var flash: Double { rest * 0.10 }
        /// The tunnel ends and the flash out begins.
        var leaves: Double { accel + flash + tunnel }

        /// How bright the flash going in is at a moment: the shader's own sum.
        func flashIn(_ t: Double) -> Double {
            let fade = max(flash * 2, 0.12)
            if t < accel { return 0 }
            if t < accel + flash { return (t - accel) / flash }
            return max(0, 1 - (t - accel - flash) / fade)
        }
    }

    var body: some View {
        let line = Line(lands: lands)
        let t = min(max(time, 0), lands)
        ZStack {
            Rectangle()
                .fill(.black)
                .colorEffect(shader(t, line))
            // The flash in, on the shader's own curve: up over the flash, down
            // over twice that.
            look.veil.opacity(0.92 * line.flashIn(t))
            // The flash out, taken the rest of the way to the page's white.
            // It gets there early and holds, so the shader's grey is never the last word.
            Color.white.opacity(smooth((t - line.leaves) / (line.flash * 0.6)))
        }
        .frame(width: size.width, height: size.height)
        // The night comes up all at once, under the page as it clears.
        .opacity(smooth(time / 0.22))
        // The moment it jumps.
        .onChange(of: t >= line.accel) { _, jumped in
            if jumped { Haptics.medium() }
        }
    }

    private func shader(_ t: Double, _ line: Line) -> Shader {
        let args: [Shader.Argument] = [
            .boundingRect,
            .float(t),                  // time
            .float(1),                  // speed
            .float(line.cycle),
            .float(line.tunnel),
            .float(0),                  // pause
            .float(0),                  // start
            .float(0),                  // repeats: once
            .float(look.starLight),
            .float(look.density),
            .float(3),                  // star layers
            .float(look.starSize),
            .float(look.streak),
            .float(1),                  // star speed
            .float(1),                  // star spread
            .float(1),                  // twinkle
            .float(look.warpGlow),
            .float(look.tunnelLight),
            .float(look.tunnelGlow),
            .float(look.exposure),
            .float(look.vignette),
            .float(look.tunnel.rawValue),
            .color(look.tint), .color(look.stars), .color(look.core), .color(look.flare),
        ]
        return Shader(function: ShaderFunction(library: .default, name: "hyperspace"), arguments: args)
    }
}

private func smooth(_ x: Double) -> Double {
    let k = max(0, min(1, x))
    return k * k * (3 - 2 * k)
}
