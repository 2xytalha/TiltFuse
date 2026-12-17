import Foundation

/// Single source of truth for visual size, collision shape, and match padding.
enum BlockLayout {
    static let side = 64.0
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

    static func spawnLanes(width: Double) -> [Double] {
        let margin = dragMargin + 5
        let span = max(0, width - 2 * margin)
        return (0..<4).map { margin + span * Double($0) / 3 }
    }

    static func starterPositions<R: RandomNumberGenerator>(using random: inout R) -> [PlayVector] {
        [36.0, 108, 180, 252, 324].shuffled(using: &random).prefix(4).map {
            PlayVector(x: $0 + Double.random(in: -2...2, using: &random), y: side/2+1)
        }
    }
}

/// Each elapsed slot can introduce exactly one block. Missed slots are not
/// stored, and matches never restart the spawn timer. High levels permit
/// overlapping descents, but each elapsed slot introduces only one block.
struct SpawnCadence: Sendable {
    static let interval = 1.65
    static func safetyCapacity(width: Double, height: Double) -> Int {
        // A larger portrait board needs a larger safety ceiling; normal
        // losses come from the visible danger zone rather than this limit.
        let area = width * height / (BlockLayout.side * BlockLayout.side)
        return min(80, max(36, Int(ceil(area)) + 5))
    }
    static let startingSpeed = 220.0
    static let acceleration = 260.0
    static let maximumSpeed = 430.0
    private var lastSlot = 0.0

    mutating func takeSlot(at time: Double, incomingCount: Int = 0,
                           difficulty: DifficultyProfile = .initial) -> Bool {
        // Recalculate against the current interval so a level change can
        // speed up the very next slot without accumulating missed spawns.
        guard incomingCount < difficulty.maximumIncoming, time >= lastSlot + difficulty.spawnInterval else { return false }
        lastSlot = time
        return true
    }

    static func approachSpeed(distanceFallen: Double, clearance: Double,
                              difficulty: DifficultyProfile = .initial) -> Double {
        // v² = v₀² + 2as: gravity-like acceleration from actual travel
        // rather than elapsed wall time. Brake only immediately before impact.
        let initial = difficulty.startingSpeed
        let falling = min(difficulty.maximumSpeed, sqrt(initial * initial +
                          2 * difficulty.acceleration * max(0, distanceFallen)))
        return min(falling, max(65, clearance * 30))
    }
}
