import Foundation

/// Progress is derived from play time and score, not wall time. The larger
/// milestone wins, so simultaneous score and time thresholds don't double-level.
struct DifficultyProfile: Equatable, Sendable {
    static let maximumLevel = 81
    static let initial = Self(level: 1, colorCount: 3)
    let level: Int
    let colorCount: Int

    static func at(score: Int64, elapsed: Double) -> Self {
        let scoreStep = Int(min(Int64(maximumLevel - 1), max(0, score) / 2_500))
        let seconds = elapsed.isFinite ? max(0, elapsed) : 0
        let timeStep = Int(min(Double(maximumLevel - 1), seconds / 30))
        let count: Int
        switch score {
        case 80_000...: count = 8
        case 50_000...: count = 7
        case 25_000...: count = 6
        case 12_500...: count = 5
        case 5_000...: count = 4
        default: count = 3
        }
        return Self(level: 1 + max(scoreStep, timeStep), colorCount: count)
    }

    private var step: Double { Double(level - 1) }
    var spawnInterval: Double {
        max(0.22, SpawnCadence.interval / (1 + 0.04 * step + 0.0015 * step * step))
    }
    var startingSpeed: Double { min(1_400, SpawnCadence.startingSpeed + 15 * step) }
    var acceleration: Double { min(3_300, SpawnCadence.acceleration + 38 * step) }
    var maximumSpeed: Double { min(2_600, SpawnCadence.maximumSpeed + 32 * step) }
    var maximumIncoming: Int { level >= 33 ? 3 : (level >= 13 ? 2 : 1) }

    var palette: [BlockColor] {
        Array([BlockColor.mint, .coral, .violet, .honey, .blue, .rose, .green, .orange].prefix(colorCount))
    }

    static func starterColors<R: RandomNumberGenerator>(using random: inout R) -> [BlockColor] {
        let palette = initial.palette
        // Four starting blocks, exactly three colors, never an automatic triple.
        return (palette + [palette.randomElement(using: &random) ?? .mint]).shuffled(using: &random)
    }
}
