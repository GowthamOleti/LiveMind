import Foundation

// The vocabulary: eye styles, motions and (via Toppers.swift) toppers.
// The character catalogue lives in Characters.swift, which a download does not
// get — see the note there.

public let EYE_STYLES: [EyeStyleSpec] = {
  let plain = EyeStyleSpec()
  plain.id = "plain"
  plain.label = "Plain"

  // 44 · Sheet order, and the same numbers as src/registry/eyeStyles.ts.
  let visorSlit = EyeStyleSpec()
  visorSlit.id = "visorSlit"
  visorSlit.label = "Visor slit"
  visorSlit.sclera = "bar"
  visorSlit.scale = 1.5
  visorSlit.sy = 0.38
  visorSlit.pr = 0.24
  visorSlit.spacing = 1.22

  // 49
  let scowl = EyeStyleSpec()
  scowl.id = "scowl"
  scowl.label = "Scowl"
  scowl.sclera = "lidL"
  scowl.scale = 1.46
  scowl.sy = 1.4
  scowl.pr = 0.22
  scowl.px = 0.26
  scowl.py = 0.28
  scowl.spacing = 0.86
  let scowlRight = EyeStyleSpec()
  scowlRight.sclera = "lidR"
  scowl.R = scowlRight

  // 34 · The symbiote lenses off design screen 34 — a sharp tip at the OUTER
  // top and a broad rounded inner-bottom, held far apart. The one style with no
  // sheet number: it is an inline style on the sheet's own HERO avatar, so it
  // goes LAST rather than in sheet order. The sheet strokes these lenses at 7
  // units and that is dropped — RULES.md §1 bans stroke. `cap: 2.6` is inert on
  // all ten characters and is transcribed anyway (PORTING.md §4).
  let venom = EyeStyleSpec()
  venom.id = "venom"
  venom.label = "Venom"
  venom.sclera = "venomL"
  venom.scale = 1.7
  venom.sy = 1.15
  venom.spacing = 2.3
  venom.cap = 2.6
  let venomRight = EyeStyleSpec()
  venomRight.sclera = "venomR"
  venom.R = venomRight

  return [plain, visorSlit, scowl, venom]
}()

public let EYE_STYLE_BY_ID: [String: EyeStyleSpec] = {
  var m: [String: EyeStyleSpec] = [:]
  for s in EYE_STYLES { m[s.id] = s }
  return m
}()

// The mood catalog — the design project's own thirty, in its own order.
//
// Transcribed, not authored: every number is reference/Characters.dc.html's own
// `this.ANIMS`, and this file and src/registry/motions.ts were emitted from the
// SAME evaluated object, so the two ports cannot disagree by a typo.
//
// A motion id is PUBLIC API — it is the string an app passes as `mood`.
public let MOTIONS: [MotionSpec] = [
  MotionSpec(
    id: "idle", name: "Idle", bodyMotion: "slowDrift", motionScale: nil,
    eyeMotion: "microSaccades", hop: false, wink: false,
    steps: [
      Step("neutral", 500, "smooth", 5200),
      Step("glanceRight", 500, "smooth", 3600),
      Step("neutral", 500, "smooth", 5200),
      Step("glanceLeft", 500, "smooth", 3600),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2600, minIntervalMs: 3400,
      maxIntervalMs: 6200, durationMs: 280)),
  MotionSpec(
    id: "listening", name: "Listening", bodyMotion: "slowDrift", motionScale: nil,
    eyeMotion: "microSaccades", hop: false, wink: false,
    steps: [
      Step("attentive", 420, "smooth", 3200),
      Step("tiltCurious", 520, "smooth", 2800, eyeShape: "flower"),
      Step("attentive", 420, "smooth", 3200),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 3200, minIntervalMs: 4800,
      maxIntervalMs: 7200, durationMs: 240)),
  MotionSpec(
    id: "thinking", name: "Thinking", bodyMotion: "slowDrift", motionScale: nil,
    eyeMotion: "microSaccades", hop: false, wink: false,
    steps: [
      Step("lookUp", 600, "smooth", 3600, eyeShape: "gem"),
      Step("glanceLeft", 600, "smooth", 2600, eyeShape: "gem"),
      Step("lookUp", 600, "smooth", 3600, eyeShape: "gem"),
      Step("neutral", 600, "smooth", 2200),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2100, minIntervalMs: 2800,
      maxIntervalMs: 5000, durationMs: 260)),
  MotionSpec(
    id: "excited", name: "Excited", bodyMotion: "shake", motionScale: nil,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("squintHappy", 220, "snappy", 900),
      Step("widePop", 280, "spring", 1000, eyeShape: "star"),
      Step("wide", 300, "smooth", 700, eyeShape: "star"),
      Step("squintHappy", 240, "snappy", 900),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1200, minIntervalMs: 1800,
      maxIntervalMs: 3600, durationMs: 220)),
  MotionSpec(
    id: "happy", name: "Happy", bodyMotion: "slowDrift", motionScale: 0.7,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("squintHappy", 260, "snappy", 1500),
      Step("wide", 420, "spring", 1200, eyeShape: "heart"),
      Step("squintHappy", 300, "snappy", 1500),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1800, minIntervalMs: 2600,
      maxIntervalMs: 4400, durationMs: 200)),
  MotionSpec(
    id: "sad", name: "Sad", bodyMotion: "slowDrift", motionScale: 0.7,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("sad", 700, "smooth", 2400),
      Step("sadLower", 900, "smooth", 2400),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2200, minIntervalMs: 3400,
      maxIntervalMs: 5600, durationMs: 360)),
  MotionSpec(
    id: "angry", name: "Angry", bodyMotion: "shake", motionScale: 0.45,
    eyeMotion: "none", hop: false, wink: false,
    flush: FlushSpec(mode: "face", color: "#E0393E", hi: "#F06A4F", lo: "#8E1F1B", tauMs: 950),
    steps: [
      Step("angry", 240, "snappy", 1400, flush: 0.55),
      // No wedge morph — Angry keeps its own eyes. See motions.ts.
      Step("angryHard", 240, "snappy", 2100, flush: 1),
      Step("neutral", 1300, "smooth", 2100, flush: 0),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1600, minIntervalMs: 2400,
      maxIntervalMs: 4200, durationMs: 160)),
  MotionSpec(
    id: "surprised", name: "Surprised", bodyMotion: "none", motionScale: nil,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("surprised", 130, "snappy", 1100, eyeShape: "diamond"),
      Step("neutral", 420, "smooth", 1300),
      Step("surprised", 130, "snappy", 900, eyeShape: "diamond"),
      Step("perk", 360, "smooth", 1200),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2600, minIntervalMs: 3600,
      maxIntervalMs: 5600, durationMs: 160)),
  MotionSpec(
    id: "confused", name: "Confused", bodyMotion: "slowDrift", motionScale: 0.8,
    eyeMotion: "microSaccades", hop: false, wink: false,
    steps: [
      Step("confused", 420, "smooth", 1700),
      Step("confusedFlip", 560, "smooth", 1700),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1900, minIntervalMs: 2600,
      maxIntervalMs: 4600, durationMs: 240)),
  MotionSpec(
    id: "curious", name: "Curious", bodyMotion: "slowDrift", motionScale: 0.8,
    eyeMotion: "microSaccades", hop: false, wink: false,
    steps: [
      Step("tiltCurious", 380, "smooth", 1500),
      Step("perk", 300, "snappy", 1000, eyeShape: "sparkle"),
      Step("tiltCuriousR", 380, "smooth", 1500),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1700, minIntervalMs: 2400,
      maxIntervalMs: 4200, durationMs: 220)),
  MotionSpec(
    id: "shy", name: "Shy", bodyMotion: "slowDrift", motionScale: 0.6,
    eyeMotion: "none", hop: false, wink: false,
    flush: FlushSpec(mode: "cheeks", color: "#F2A9C4", tauMs: 650),
    steps: [
      Step("neutral", 500, "smooth", 2400, flush: 0.12),
      Step("shyAway", 700, "smooth", 3000, flush: 1),
      Step("shyPeek", 500, "smooth", 1800, flush: 0.55),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2200, minIntervalMs: 3000,
      maxIntervalMs: 5200, durationMs: 260)),
  MotionSpec(
    id: "wink", name: "Winking", bodyMotion: "slowDrift", motionScale: 0.8,
    eyeMotion: "microSaccades", hop: false, wink: true,
    steps: [
      Step("neutral", 400, "smooth", 2200),
      Step("tiltLeft", 320, "smooth", 1400),
      Step("neutral", 400, "smooth", 2200),
      Step("tiltRight", 320, "smooth", 1400),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1600, minIntervalMs: 2200,
      maxIntervalMs: 4200, durationMs: 260)),
  MotionSpec(
    id: "squint", name: "Squint", bodyMotion: "slowDrift", motionScale: 0.6,
    eyeMotion: "microSaccades", hop: false, wink: false,
    steps: [
      Step("narrowSquint", 420, "smooth", 2200),
      Step("neutral", 420, "smooth", 1000),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2400, minIntervalMs: 3200,
      maxIntervalMs: 5000, durationMs: 200)),
  MotionSpec(
    id: "sideEye", name: "Side-eye", bodyMotion: "slowDrift", motionScale: 0.6,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("sideEye", 620, "smooth", 2300, eyeShape: "lens"),
      Step("neutral", 460, "smooth", 1100),
      Step("sideEyeL", 620, "smooth", 2300, eyeShape: "lens"),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2200, minIntervalMs: 3000,
      maxIntervalMs: 5200, durationMs: 240)),
  MotionSpec(
    id: "alert", name: "Alert", bodyMotion: "shake", motionScale: 0.3,
    eyeMotion: "microSaccades", hop: false, wink: false,
    steps: [
      Step("perk", 160, "snappy", 1200),
      Step("scanRight", 180, "snappy", 520),
      Step("scanLeft", 180, "snappy", 520),
      Step("perk", 180, "snappy", 800),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1400, minIntervalMs: 2000,
      maxIntervalMs: 3400, durationMs: 150)),
  MotionSpec(
    id: "scan", name: "Scan", bodyMotion: "shake", motionScale: 0.28,
    eyeMotion: "microSaccades", hop: false, wink: false,
    steps: [
      Step("scanRight", 150, "snappy", 560),
      Step("scanLeft", 150, "snappy", 560),
      Step("scanUp", 140, "snappy", 400),
      Step("neutral", 170, "snappy", 820),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1300, minIntervalMs: 1500,
      maxIntervalMs: 2800, durationMs: 170, double: true)),
  MotionSpec(
    id: "lookAround", name: "Look around", bodyMotion: "slowDrift", motionScale: 0.7,
    eyeMotion: "microSaccades", hop: false, wink: false,
    steps: [
      Step("lookUp", 560, "smooth", 1100),
      Step("glanceRight", 520, "smooth", 1000),
      Step("lookDown", 520, "smooth", 1000),
      Step("glanceLeft", 520, "smooth", 1000),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1800, minIntervalMs: 2600,
      maxIntervalMs: 4400, durationMs: 240)),
  MotionSpec(
    id: "peek", name: "Peeking", bodyMotion: "slowDrift", motionScale: 0.7,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("neutral", 500, "smooth", 2000),
      Step("peekRight", 650, "smooth", 2600),
      Step("neutral", 500, "smooth", 1600),
      Step("peekLeft", 650, "smooth", 2600),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2400, minIntervalMs: 3200,
      maxIntervalMs: 5600, durationMs: 260)),
  MotionSpec(
    id: "nod", name: "Nod yes", bodyMotion: "none", motionScale: nil,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("nodDown", 190, "snappy", 90),
      Step("nodUp", 210, "snappy", 130),
      Step("nodDown", 190, "snappy", 90),
      Step("neutral", 300, "smooth", 1300),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2000, minIntervalMs: 2800,
      maxIntervalMs: 4600, durationMs: 220)),
  MotionSpec(
    id: "shakeNo", name: "Shake no", bodyMotion: "none", motionScale: nil,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("shakeL", 180, "snappy", 70),
      Step("shakeR", 180, "snappy", 70),
      Step("shakeL", 180, "snappy", 70),
      Step("neutral", 280, "smooth", 1200),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2000, minIntervalMs: 2800,
      maxIntervalMs: 4600, durationMs: 220)),
  MotionSpec(
    id: "bored", name: "Bored", bodyMotion: "slowDrift", motionScale: 1.1,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("drowsy", 800, "smooth", 2200),
      Step("boredSide", 900, "smooth", 2600),
      Step("drowsy", 800, "smooth", 1800),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2600, minIntervalMs: 3400,
      maxIntervalMs: 5400, durationMs: 380)),
  MotionSpec(
    id: "sleepy", name: "Sleepy", bodyMotion: "slowDrift", motionScale: 1.3,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("drowsy", 1200, "smooth", 2000),
      Step("narrowSquint", 900, "smooth", 900),
      Step("drowsy", 1100, "smooth", 2400),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1800, minIntervalMs: 2400,
      maxIntervalMs: 3800, durationMs: 620)),
  MotionSpec(
    id: "yawn", name: "Yawn", bodyMotion: "slowDrift", motionScale: 1.1,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("drowsy", 600, "smooth", 900),
      Step("yawnWide", 380, "snappy", 1000),
      Step("drowsy", 700, "smooth", 1500),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2400, minIntervalMs: 3000,
      maxIntervalMs: 4600, durationMs: 420)),
  MotionSpec(
    id: "sleep", name: "Sleeping", bodyMotion: "slowDrift", motionScale: 1.4,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("sleep", 1500, "smooth", 4600),
      Step("sleepDrift", 1500, "smooth", 5000),
    ],
    blink: BlinkSpec(
      enabled: false, initialDelayMs: 0, minIntervalMs: 0,
      maxIntervalMs: 0, durationMs: 0)),
  MotionSpec(
    id: "meditate", name: "Meditate", bodyMotion: "slowDrift", motionScale: 1.2,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("drowsy", 1400, "smooth", 2200),
      Step("drowsyLeft", 1800, "smooth", 2600),
      Step("drowsy", 1400, "smooth", 2200),
      Step("drowsyRight", 1800, "smooth", 2600),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2000, minIntervalMs: 2600,
      maxIntervalMs: 4200, durationMs: 700)),
  MotionSpec(
    id: "bounce", name: "Bouncing", bodyMotion: "none", motionScale: nil,
    eyeMotion: "none", hop: true, wink: false,
    steps: [
      Step("neutral", 400, "smooth", 1100),
      Step("turnRight", 520, "smooth", 900),
      Step("perk", 260, "snappy", 900),
      Step("turnLeft", 520, "smooth", 900),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2000, minIntervalMs: 3000,
      maxIntervalMs: 5200, durationMs: 240)),
  MotionSpec(
    id: "dance", name: "Dancing", bodyMotion: "none", motionScale: nil,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("rollLeft", 260, "snappy", 380),
      Step("rollRight", 260, "snappy", 380),
      Step("rollLeft", 260, "snappy", 380),
      Step("squintHappy", 220, "snappy", 700),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1600, minIntervalMs: 2200,
      maxIntervalMs: 4000, durationMs: 200)),
  MotionSpec(
    id: "spin", name: "Spin", bodyMotion: "shake", motionScale: 0.2,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("neutral", 300, "smooth", 1600),
      Step("perk", 220, "snappy", 420),
      Step("neutral", 1100, "smooth", 300, spin: [1: 360]),
      // Changed in the design's 2026-08-16 revision — was squintHappy
      // 240/snappy/900. The one already-proved mood the re-pull edited, landed
      // as its own re-baseline. See src/registry/motions.ts.
      Step("widePop", 260, "spring", 900, eyeShape: "star"),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1400, minIntervalMs: 2200,
      maxIntervalMs: 4200, durationMs: 220)),
  MotionSpec(
    id: "tumble", name: "Tumble", bodyMotion: "none", motionScale: nil,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("neutral", 300, "smooth", 800),
      Step("perk", 200, "snappy", 300),
      Step("neutral", 1250, "smooth", 260, spin: [0: 360]),
      Step("squintHappy", 260, "snappy", 900),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 1500, minIntervalMs: 2400,
      maxIntervalMs: 4200, durationMs: 200)),
  MotionSpec(
    id: "dizzy", name: "Dizzy", bodyMotion: "slowDrift", motionScale: 1,
    eyeMotion: "none", hop: false, wink: false,
    steps: [
      Step("neutral", 400, "smooth", 1800),
      Step("neutral", 1300, "smooth", 200, spin: [12: 360, 13: -360]),
      Step("wobble", 420, "smooth", 1500, eyeShape: "cross"),
    ],
    blink: BlinkSpec(
      enabled: true, initialDelayMs: 2600, minIntervalMs: 3400,
      maxIntervalMs: 5600, durationMs: 240)),
]

public let MOTION_BY_ID: [String: MotionSpec] = {
  var m: [String: MotionSpec] = [:]
  for x in MOTIONS { m[x.id] = x }
  return m
}()
