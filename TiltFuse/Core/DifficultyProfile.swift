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
        // Time offers a gentle early nudge; score governs the middle
        // and advanced phases even after a long low-scoring game.
        return Self(level: 1 + max(scoreStep, timeStep), colorCount: count,
                    paceStep: max(scoreStep, min(timeStep, 8)))
    }

    /// Three joined smoothstep curves: 0–50k, 50k–150k, 150k–200k.
    /// Each segment has a zero slope at its boundaries and a finite cap.
    private var pace: Double {
        func smooth(_ x: Double) -> Double {
            let t = min(1, max(0, x))
            return t*t*(3-2*t)
        }
        let equivalentScore = Double(paceStep) * 2_500
        if equivalentScore <= 50_000 { return 0.28 * smooth(equivalentScore/50_000) }
        if equivalentScore <= 150_000 { return 0.28 + 0.50 * smooth((equivalentScore-50_000)/100_000) }
        return 0.78 + 0.22 * smooth((equivalentScore-150_000)/50_000)
    }

    var spawnInterval: Double { SpawnCadence.interval - (SpawnCadence.interval-0.62) * pace }
    var startingSpeed: Double { SpawnCadence.startingSpeed + 300 * pace }
    var acceleration: Double { SpawnCadence.acceleration + 640 * pace }
    var maximumSpeed: Double { SpawnCadence.maximumSpeed + 620 * pace }
    var maximumIncoming: Int { pace >= 0.28 ? 2 : 1 }

    var palette: [BlockColor] {
        Array([BlockColor.mint, .coral, .violet, .honey, .blue, .rose, .green, .orange].prefix(colorCount))
    }

    static func starterColors<R: RandomNumberGenerator>(using random: inout R) -> [BlockColor] {
        let palette = initial.palette
        // Four starting blocks, exactly three colors, never an automatic triple.
        return (palette + [palette.randomElement(using: &random) ?? .mint]).shuffled(using: &random)
    }
}
