import Foundation

/// Progress is derived from play time and score, not wall time. The larger
/// milestone wins, so simultaneous score and time thresholds don't double-level.
struct DifficultyProfile: Equatable, Sendable {
    static let maximumLevel = 12
    static let initial = Self(level: 1, colorCount: 3)
    let level: Int
    let colorCount: Int

    static func at(score: Int64, elapsed: Double) -> Self {
        let scoreStep = Int(min(Int64(maximumLevel - 1), max(0, score) / 2_500))
        let seconds = elapsed.isFinite ? max(0, elapsed) : 0
        let timeStep = Int(min(Double(maximumLevel - 1), seconds / 30))
        let count: Int
        switch score {
        case 45_000...: count = 8
        case 30_000...: count = 7
        case 20_000...: count = 6
        case 12_500...: count = 5
        case 5_000...: count = 4
        default: count = 3
        }
        return Self(level: 1 + max(scoreStep, timeStep), colorCount: count)
    }

    private var step: Double { Double(level - 1) }
    var spawnInterval: Double { max(1.0, SpawnCadence.interval - 0.065 * step) }
    var startingSpeed: Double { SpawnCadence.startingSpeed + 12 * step }
    var acceleration: Double { SpawnCadence.acceleration + 22 * step }
    var maximumSpeed: Double { SpawnCadence.maximumSpeed + 24 * step }

    var palette: [BlockColor] {
        Array([BlockColor.mint, .coral, .violet, .honey, .blue, .rose, .lime, .orange].prefix(colorCount))
    }

    static func starterColors<R: RandomNumberGenerator>(using random: inout R) -> [BlockColor] {
        let palette = initial.palette
        // Four starting blocks, exactly three colors, never an automatic triple.
        return (palette + [palette.randomElement(using: &random) ?? .mint]).shuffled(using: &random)
    }
}
