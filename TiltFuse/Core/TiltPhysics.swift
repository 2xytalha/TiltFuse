import Foundation

/// Interface orientation follows the app window, even when rotation is locked.
enum TiltAxis: Sendable {
    case upright, inverted, homeLeft, homeRight

    func horizontal(x: Double, y: Double) -> Double {
        switch self {
        case .upright: x
        case .inverted: -x
        case .homeLeft: y
        case .homeRight: -y
        }
    }
}

/// Screen-relative gravity. Ignore roll noise
/// around neutral, low-pass the remaining signal and retain downward pull
/// even at the maximum sideways tilt.
struct TiltPhysics: Sendable {
    static let deadZone = 0.045
    static let saturation = 0.72
    private(set) var tilt = 0.0

    mutating func update(gravityX: Double?, delta: Double) {
        let value = gravityX ?? 0
        let raw = value.isFinite ? value : 0
        let magnitude = min(1, max(0, (abs(raw) - Self.deadZone) / (Self.saturation - Self.deadZone)))
        let target = raw < 0 ? -magnitude : magnitude
        let dt = delta.isFinite ? min(0.05, max(0, delta)) : 0
        tilt += (target - tilt) * (1 - exp(-dt * 13))
        if abs(tilt) < 0.0001 && target == 0 { tilt = 0 }
    }

    var gravity: PlayVector {
        let base = -JuiceTuning.gravity
        let x = tilt * 0.89
        return .init(x: base * x, y: -base * sqrt(max(0, 1 - x*x)))
    }

    /// Guided incoming blocks have their own vertical speed limiter. Apply
    /// the same tilt as lateral steering, easing at the side walls.
    func incomingHorizontalSpeed(verticalSpeed: Double, previous: Double,
                                 centerX: Double, width: Double, delta: Double) -> Double {
        let target = tilt * min(265, max(0, verticalSpeed) * 0.82)
        let dt = delta.isFinite ? min(0.05, max(0, delta)) : 0
        let smoothed = previous + (target - previous) * (1 - exp(-dt * 9))
        let margin = BlockLayout.side/2 + 1.5
        let left = max(0, centerX-margin) * 12
        let right = max(0, width-margin-centerX) * 12
        return min(right, max(-left, smoothed))
    }
}
