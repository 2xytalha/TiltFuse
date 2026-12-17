import Foundation

/// Single source of truth for visual size, collision shape, and match padding.
enum BlockLayout {
    static let side = 47.0
    static let chamferFraction = 0.12
    static let faceInset = 1.0
    static let matchPadding = 7.5
    static let scanInterval = 1.0 / 30.0
    static let confirmationTime = 0.03

    // Conservative radius for any rotation, including the visible square.
    static let radius = side / sqrt(2)
    static let dragMargin = ceil(radius) + 2
    static let spawnClearance = 2 * radius + 2

    static func starterPositions<R: RandomNumberGenerator>(using random: inout R) -> [PlayVector] {
        [32.0, 91, 150, 209, 268, 327].shuffled(using: &random).prefix(4).map {
            PlayVector(x: $0 + Double.random(in: -3...3, using: &random), y: side/2+1)
        }
    }
}

/// Each elapsed slot can introduce exactly one block. Missed slots are not
/// stored, and matches never restart the spawn timer.
struct SpawnCadence: Sendable {
    static let interval = 2.6
    static let maximumBlocks = 36
    static let descentSpeed = 240.0
    private(set) var nextSlot = SpawnCadence.interval

    mutating func takeSlot(at time: Double) -> Bool {
        guard time >= nextSlot else { return false }
        nextSlot = time + Self.interval
        return true
    }

    static func approachSpeed(clearance: Double) -> Double {
        // Slow only in the last few points before touching a surface.
        min(descentSpeed, max(36, clearance * 18))
    }
}
