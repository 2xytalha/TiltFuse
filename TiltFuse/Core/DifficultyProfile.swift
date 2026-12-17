import Foundation

/// Progress is derived from play time and score, not wall time. The larger
/// milestone wins, so simultaneous score and time thresholds don't double-level.
struct DifficultyProfile: Equatable, Sendable {
    static let maximumLevel = 81
    static let initial = Self(level: 1, colorCount: 3, paceStep: 0)
    let level: Int
    let colorCount: Int
    private let paceStep: Int

    static func at(score: Int64, elapsed: Double) -> Self {
        let scoreStep = Int(min(Int64(maximumLevel - 1), max(0, score) / 2_500))
        let seconds = elapsed.isFinite ? max(0, elapsed) : 0
        let timeStep = Int(min(Double(maximumLevel - 1), seconds / 20))
        let count: Int
        switch score {
        case 80_000...: count = 8
        case 50_000...: count = 7
        case 25_000...: count = 6
        case 12_500...: count = 5
        case 5_000...: count = 4
        default: count = 3
        }
        let step = max(scoreStep, timeStep)
        return Self(level: 1 + step, colorCount: count, paceStep: step)
    }

    // Reach a noticeable pace early and taper the increase near the cap.
    private var pace: Double { pow(Double(paceStep) / Double(Self.maximumLevel - 1), 0.55) }

    var spawnInterval: Double { SpawnCadence.interval - (SpawnCadence.interval - 0.46) * pace }
    var startingSpeed: Double { SpawnCadence.startingSpeed + 335 * pace }
    var acceleration: Double { SpawnCadence.acceleration + 760 * pace }
    var maximumSpeed: Double { SpawnCadence.maximumSpeed + 740 * pace }
    var maximumIncoming: Int { level >= 10 ? 2 : 1 }

    var palette: [BlockColor] {
        Array([BlockColor.mint, .coral, .violet, .honey, .blue, .rose, .green, .orange].prefix(colorCount))
    }

    static func starterColors<R: RandomNumberGenerator>(using random: inout R) -> [BlockColor] {
        let palette = initial.palette
        // Four starting blocks, exactly three colors, never an automatic triple.
        return (palette + [palette.randomElement(using: &random) ?? .mint]).shuffled(using: &random)
    }
}
