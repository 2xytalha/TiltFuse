import Foundation

/// Single source of truth for visual size, collision shape, and match padding.
enum BlockLayout {
    static let side = 47.0
    static let chamferFraction = 0.12
    static let faceInset = 1.0
    static let matchPadding = 9.5
    static let cornerPadding = 7.5
    static let minimumFaceOverlap = side * 0.15
    static let scanInterval = 1.0 / 60.0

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
/// stored, and matches never restart the spawn timer. An in-flight block
/// may defer the next slot, but never accumulate extra spawns.
struct SpawnCadence: Sendable {
    static let interval = 1.65
    static let maximumBlocks = 36
    static let startingSpeed = 220.0
    static let acceleration = 260.0
    static let maximumSpeed = 430.0
    private(set) var nextSlot = SpawnCadence.interval

    mutating func takeSlot(at time: Double, incoming: Bool = false) -> Bool {
        guard !incoming, time >= nextSlot else { return false }
        nextSlot = time + Self.interval
        return true
    }

    static func approachSpeed(distanceFallen: Double, clearance: Double) -> Double {
        // v² = v₀² + 2as: gravity-like acceleration from actual travel
        // rather than elapsed wall time. Brake only immediately before impact.
        let falling = min(maximumSpeed, sqrt(startingSpeed * startingSpeed +
                          2 * acceleration * max(0, distanceFallen)))
        return min(falling, max(65, clearance * 30))
    }
}
