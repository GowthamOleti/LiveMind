import Foundation

public func buildExprs(_ n: Pose) -> [String: Pose] {
  func X(_ f: (inout Pose) -> Void) -> Pose {
    var p = n
    f(&p)
    return p
  }
  var e: [String: Pose] = [:]

  e["neutral"] = n
  e["perk"] = X {
    $0.heightLeft = n.heightLeft * 1.2
    $0.heightRight = n.heightRight * 1.2
    $0.widthLeft = n.widthLeft * 1.05
    $0.widthRight = n.widthRight * 1.05
    $0.spacing = n.spacing * 1.14
    $0.headX = 7
    $0.positionYLeft = n.positionYLeft - 2
    $0.positionYRight = n.positionYRight - 2
  }
  e["squintHappy"] = X {
    $0.heightLeft = max(10, n.heightLeft * 0.32)
    $0.heightRight = max(10, n.heightRight * 0.32)
    $0.widthLeft = n.widthLeft * 1.2
    $0.widthRight = n.widthRight * 1.2
    $0.leftAngle = n.leftAngle - 9
    $0.rightAngle = n.rightAngle + 9
    $0.headX = 4
    $0.positionYLeft = n.positionYLeft + 3
    $0.positionYRight = n.positionYRight + 3
  }
  e["drowsy"] = X {
    $0.heightLeft = max(9, n.heightLeft * 0.34)
    $0.heightRight = max(9, n.heightRight * 0.34)
    $0.headX = -5
    $0.positionYLeft = n.positionYLeft + 2
    $0.positionYRight = n.positionYRight + 2
  }
  e["drowsyLeft"] = X {
    $0.heightLeft = max(9, n.heightLeft * 0.34)
    $0.heightRight = max(9, n.heightRight * 0.34)
    $0.headX = -3
    $0.headZ = -11
    $0.headY = 7
    $0.positionYLeft = n.positionYLeft + 2
    $0.positionYRight = n.positionYRight + 2
  }
  e["drowsyRight"] = X {
    $0.heightLeft = max(9, n.heightLeft * 0.34)
    $0.heightRight = max(9, n.heightRight * 0.34)
    $0.headX = -3
    $0.headZ = 11
    $0.headY = -7
    $0.positionYLeft = n.positionYLeft + 2
    $0.positionYRight = n.positionYRight + 2
  }
  e["scanRight"] = X {
    $0.headY = -30
    $0.headZ = -3
  }
  e["scanLeft"] = X {
    $0.headY = 30
    $0.headZ = 3
  }
  e["scanUp"] = X {
    $0.headX = 16
    $0.heightLeft = n.heightLeft * 1.08
    $0.heightRight = n.heightRight * 1.08
  }
  e["sleep"] = X {
    $0.heightLeft = 6
    $0.heightRight = 6
    $0.widthLeft = n.widthLeft * 1.15
    $0.widthRight = n.widthRight * 1.15
    $0.headX = -9
    $0.positionYLeft = n.positionYLeft + 5
    $0.positionYRight = n.positionYRight + 5
  }
  e["sleepDrift"] = X {
    $0.heightLeft = 6
    $0.heightRight = 6
    $0.widthLeft = n.widthLeft * 1.15
    $0.widthRight = n.widthRight * 1.15
    $0.headX = -11
    $0.headY = 9
    $0.headZ = -5
    $0.positionYLeft = n.positionYLeft + 5
    $0.positionYRight = n.positionYRight + 5
  }
  e["tiltLeft"] = X {
    $0.headZ = -8
    $0.headY = 6
  }
  e["tiltRight"] = X {
    $0.headZ = 8
    $0.headY = -6
  }
  e["peekRight"] = X {
    $0.positionXLeft = n.positionXLeft + 34
    $0.positionXRight = n.positionXRight + 34
    $0.headY = -10
  }
  e["peekLeft"] = X {
    $0.positionXLeft = n.positionXLeft - 34
    $0.positionXRight = n.positionXRight - 34
    $0.headY = 10
  }
  e["rollLeft"] = X {
    $0.headZ = -14
    $0.headY = 24
  }
  e["rollRight"] = X {
    $0.headZ = 14
    $0.headY = -24
  }
  e["turnRight"] = X {
    $0.headY = -24
    $0.headZ = -5
    $0.headX = 4
  }
  e["turnLeft"] = X {
    $0.headY = 24
    $0.headZ = 5
    $0.headX = 4
  }
  e["wobble"] = X {
    $0.headZ = 10
    $0.heightLeft = n.heightLeft * 0.7
    $0.heightRight = n.heightRight * 0.7
  }
  e["glanceRight"] = X {
    $0.headY = -16
    $0.headZ = -2
    $0.positionXLeft = n.positionXLeft + 2
    $0.positionXRight = n.positionXRight + 2
  }
  e["glanceLeft"] = X {
    $0.headY = 16
    $0.headZ = 2
    $0.positionXLeft = n.positionXLeft - 2
    $0.positionXRight = n.positionXRight - 2
  }
  e["lookUp"] = X {
    $0.headX = 13
    $0.headY = 9
    $0.heightLeft = n.heightLeft * 0.92
    $0.heightRight = n.heightRight * 0.92
    $0.positionYLeft = n.positionYLeft - 3
    $0.positionYRight = n.positionYRight - 3
  }
  e["attentive"] = X {
    $0.heightLeft = n.heightLeft * 1.12
    $0.heightRight = n.heightRight * 1.12
    $0.widthLeft = n.widthLeft * 1.08
    $0.widthRight = n.widthRight * 1.08
    $0.spacing = n.spacing * 1.06
    $0.headX = 3
  }
  e["tiltCurious"] = X {
    $0.headZ = 9
    $0.headY = -7
    $0.headX = 5
    $0.heightLeft = n.heightLeft * 1.15
    $0.heightRight = n.heightRight * 0.95
  }
  e["shyAway"] = X {
    $0.headY = 14
    $0.positionXLeft = n.positionXLeft - 6
    $0.positionXRight = n.positionXRight - 6
    $0.heightLeft = n.heightLeft * 0.78
    $0.heightRight = n.heightRight * 0.78
    $0.positionYLeft = n.positionYLeft + 2
    $0.positionYRight = n.positionYRight + 2
  }
  e["shyPeek"] = X {
    $0.headY = -5
    $0.heightLeft = n.heightLeft * 1.05
    $0.heightRight = n.heightRight * 1.05
  }
  e["sad"] = X {
    $0.heightLeft = n.heightLeft * 0.72
    $0.heightRight = n.heightRight * 0.72
    $0.headX = -7
    $0.positionYLeft = n.positionYLeft + 4
    $0.positionYRight = n.positionYRight + 4
    $0.leftAngle = n.leftAngle + 12
    $0.rightAngle = n.rightAngle - 12
  }
  e["sadLower"] = X {
    $0.heightLeft = n.heightLeft * 0.6
    $0.heightRight = n.heightRight * 0.6
    $0.headX = -11
    $0.headY = 8
    $0.headZ = -4
    $0.positionYLeft = n.positionYLeft + 6
    $0.positionYRight = n.positionYRight + 6
    $0.leftAngle = n.leftAngle + 12
    $0.rightAngle = n.rightAngle - 12
  }
  e["angry"] = X {
    $0.heightLeft = n.heightLeft * 0.8
    $0.heightRight = n.heightRight * 0.8
    $0.widthLeft = n.widthLeft * 1.06
    $0.widthRight = n.widthRight * 1.06
    $0.spacing = n.spacing * 0.94
    $0.headX = -4
    $0.leftAngle = n.leftAngle - 15
    $0.rightAngle = n.rightAngle + 15
  }
  e["angryHard"] = X {
    $0.heightLeft = n.heightLeft * 0.6
    $0.heightRight = n.heightRight * 0.6
    $0.widthLeft = n.widthLeft * 1.1
    $0.widthRight = n.widthRight * 1.1
    $0.spacing = n.spacing * 0.9
    $0.headX = -7
    $0.leftAngle = n.leftAngle - 19
    $0.rightAngle = n.rightAngle + 19
  }
  e["surprised"] = X {
    $0.heightLeft = n.heightLeft * 1.5
    $0.heightRight = n.heightRight * 1.5
    $0.widthLeft = n.widthLeft * 1.18
    $0.widthRight = n.widthRight * 1.18
    $0.spacing = n.spacing * 1.12
    $0.headX = 8
    $0.positionYLeft = n.positionYLeft - 3
    $0.positionYRight = n.positionYRight - 3
  }
  e["confused"] = X {
    $0.headZ = 13
    $0.headY = -9
    $0.headX = 3
    $0.heightLeft = n.heightLeft * 1.22
    $0.heightRight = n.heightRight * 0.78
  }
  e["confusedFlip"] = X {
    $0.headZ = -11
    $0.headY = 8
    $0.headX = 2
    $0.heightLeft = n.heightLeft * 0.8
    $0.heightRight = n.heightRight * 1.2
  }
  e["tiltCuriousR"] = X {
    $0.headZ = -9
    $0.headY = 7
    $0.headX = 5
    $0.heightLeft = n.heightLeft * 0.95
    $0.heightRight = n.heightRight * 1.15
  }
  e["yawnWide"] = X {
    $0.heightLeft = n.heightLeft * 1.55
    $0.heightRight = n.heightRight * 1.55
    $0.widthLeft = n.widthLeft * 1.1
    $0.widthRight = n.widthRight * 1.1
    $0.headX = -13
    $0.positionYLeft = n.positionYLeft + 2
    $0.positionYRight = n.positionYRight + 2
  }
  e["boredSide"] = X {
    $0.heightLeft = max(9, n.heightLeft * 0.42)
    $0.heightRight = max(9, n.heightRight * 0.42)
    $0.headY = 13
    $0.headZ = 7
    $0.positionXLeft = n.positionXLeft + 8
    $0.positionXRight = n.positionXRight + 8
  }
  e["narrowSquint"] = X {
    $0.heightLeft = max(8, n.heightLeft * 0.4)
    $0.heightRight = max(8, n.heightRight * 0.4)
    $0.widthLeft = n.widthLeft * 1.12
    $0.widthRight = n.widthRight * 1.12
  }
  e["sideEye"] = X {
    $0.positionXLeft = n.positionXLeft + 13
    $0.positionXRight = n.positionXRight + 13
    $0.headY = -7
    $0.heightLeft = n.heightLeft * 0.88
    $0.heightRight = n.heightRight * 0.88
  }
  e["sideEyeL"] = X {
    $0.positionXLeft = n.positionXLeft - 13
    $0.positionXRight = n.positionXRight - 13
    $0.headY = 7
    $0.heightLeft = n.heightLeft * 0.88
    $0.heightRight = n.heightRight * 0.88
  }
  e["nodDown"] = X {
    $0.headX = -16
    $0.heightLeft = n.heightLeft * 0.9
    $0.heightRight = n.heightRight * 0.9
  }
  e["nodUp"] = X { $0.headX = 9 }
  e["lookDown"] = X {
    $0.headX = -15
    $0.heightLeft = n.heightLeft * 0.85
    $0.heightRight = n.heightRight * 0.85
    $0.positionYLeft = n.positionYLeft + 3
    $0.positionYRight = n.positionYRight + 3
  }
  e["shakeL"] = X {
    $0.headY = 20
    $0.headZ = 3
  }
  e["shakeR"] = X {
    $0.headY = -20
    $0.headZ = -3
  }
  e["wide"] = X {
    $0.spacing = n.spacing * 1.3
    $0.heightLeft = n.heightLeft * 1.18
    $0.heightRight = n.heightRight * 1.18
    $0.widthLeft = n.widthLeft * 1.1
    $0.widthRight = n.widthRight * 1.1
    $0.headX = 5
  }
  e["widePop"] = X {
    $0.spacing = n.spacing * 1.38
    $0.heightLeft = n.heightLeft * 1.34
    $0.heightRight = n.heightRight * 1.34
    $0.widthLeft = n.widthLeft * 1.18
    $0.widthRight = n.widthRight * 1.18
    $0.headX = 8
  }
  e["wideTiltL"] = X {
    $0.spacing = n.spacing * 1.3
    $0.heightLeft = n.heightLeft * 1.18
    $0.heightRight = n.heightRight * 1.18
    $0.headZ = -9
    $0.headY = 7
  }
  e["wideTiltR"] = X {
    $0.spacing = n.spacing * 1.3
    $0.heightLeft = n.heightLeft * 1.18
    $0.heightRight = n.heightRight * 1.18
    $0.headZ = 9
    $0.headY = -7
  }
  e["wideSmall"] = X {
    $0.spacing = n.spacing * 1.22
    $0.heightLeft = n.heightLeft * 0.82
    $0.heightRight = n.heightRight * 0.82
    $0.widthLeft = n.widthLeft * 0.9
    $0.widthRight = n.widthRight * 0.9
  }
  return e
}
