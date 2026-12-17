import Foundation

enum ColorMagnet {
    static let reach = 22.0
    static let captureReach = 38.0
    static let captureDuration = 0.42
    static let maximumCorrection = 310.0

    /// Returns the inward velocity change shared equally by two identical blocks.
    static func correction(gap: Double, relativeClosingSpeed: Double,
                           captured: Bool, delta: Double) -> Double {
        let range = captured ? captureReach : reach
        guard gap >= 0, gap < range, delta > 0 else { return 0 }
        let dt = min(delta, 1.0 / 30.0)
        let falloff = 1 - gap / range
        // Strongly absorb outward rebound after a collision. A fresh approach
        // receives a gentler pull that never accelerates an already fast throw.
        let pull = max(0, (captured ? 120.0 : 85.0) * falloff - max(0, relativeClosingSpeed))
        let rebound = captured ? max(0, -relativeClosingSpeed) * 0.48 : 0
        return min(maximumCorrection, rebound + pull * min(0.45, dt * 14) / 2)
    }
}
