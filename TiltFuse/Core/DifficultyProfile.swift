import Foundation

/// Progress is derived from play time and score, not wall time. The larger
/// milestone wins, so simultaneous score and time thresholds don't double-level.
struct DifficultyProfile: Equatable, Sendable {
    private static let unlockSteps = [2, 5, 10, 20, 32, 42, 56, 70]
    static let maximumLevel = 81
    static let initial = Self(level: 1, colorCount: 3, paceStep: 0)
    let level: Int
    let colorCount: Int
    private let paceStep: Int

    static func at(score: Int64, elapsed: Double) -> Self {
        let scoreStep = Int(min(Int64(maximumLevel - 1), max(0, score) / 2_500))
        let seconds = elapsed.isFinite ? max(0, elapsed) : 0
        let timeStep = Int(min(Double(maximumLevel - 1), seconds / 20))
        let step = max(scoreStep, timeStep)
        let count = 3 + Self.unlockSteps.prefix { $0 <= step }.count
        return Self(level: 1 + step, colorCount: count, paceStep: step)
    }

    // Reach a noticeable pace early and taper the increase near the cap.
    private var pace: Double { pow(Double(paceStep) / Double(Self.maximumLevel - 1), 0.55) }

    var spawnInterval: Double { SpawnCadence.interval - (SpawnCadence.interval - 0.36) * pace }
    var startingSpeed: Double { SpawnCadence.startingSpeed + 365 * pace }
    var acceleration: Double { SpawnCadence.acceleration + 840 * pace }
    var maximumSpeed: Double { SpawnCadence.maximumSpeed + 810 * pace }
    var maximumIncoming: Int { level >= 41 ? 3 : 2 }

    var palette: [BlockColor] {
        Array([BlockColor.mint, .coral, .violet, .honey, .blue, .rose, .green, .orange, .lime, .indigo, .ice].prefix(colorCount))
    }

    static func starterColors<R: RandomNumberGenerator>(using random: inout R) -> [BlockColor] {
        let palette = initial.palette
        // Four starting blocks, exactly three colors, never an automatic triple.
        return (palette + [palette.randomElement(using: &random) ?? .mint]).shuffled(using: &random)
    }
}
