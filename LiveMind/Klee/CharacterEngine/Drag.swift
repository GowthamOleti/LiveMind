import Foundation

// Drag, and the way it lets go. See src/engine/drag.ts — same constants, same
// arithmetic, so all three platforms settle at the same rate.

private let VELOCITY_TAU: Double = 90
private let RETURN_TAU: Double = 150
private let MAX_PITCH: Double = 70

public let DRAG_GAIN: Double = 0.55

/// A drag with momentum. A reference type on purpose: SwiftUI cannot be trusted
/// to persist a `@State` struct mutated from inside a `Canvas` draw closure —
/// which is exactly why the character used to stay where you left it on iOS and
/// return home everywhere else.
public final class DragMotion {
  public var x: Double = 0
  public var y: Double = 0
  public var active: Bool = false
  public var vx: Double = 0
  public var vy: Double = 0
  public init() {}

  public var state: DragState { DragState(x: x, y: y, active: active) }
}

public func stepDrag(_ d: DragMotion, _ dtMs: Double) {
  if d.active { return }
  let dt = min(max(dtMs, 0), 100)
  if dt <= 0 { return }

  d.x = max(-MAX_PITCH, min(MAX_PITCH, d.x + d.vx * dt))
  d.y += d.vy * dt

  let kv = exp(-dt / VELOCITY_TAU)
  let kr = exp(-dt / RETURN_TAU)
  d.vx *= kv
  d.vy *= kv
  d.x *= kr
  d.y *= kr

  if abs(d.vx) < 1e-4 { d.vx = 0 }
  if abs(d.vy) < 1e-4 { d.vy = 0 }
  if abs(d.x) < 0.02 { d.x = 0 }
  if abs(d.y) < 0.02 { d.y = 0 }
}

public func moveDrag(_ d: DragMotion, _ dxPx: Double, _ dyPx: Double, _ dtMs: Double) {
  let dx = dxPx * DRAG_GAIN
  let dy = dyPx * DRAG_GAIN
  d.y += dx
  d.x = max(-MAX_PITCH, min(MAX_PITCH, d.x - dy))
  let dt = max(dtMs, 1)
  d.vx = -dy / dt
  d.vy = dx / dt
}
