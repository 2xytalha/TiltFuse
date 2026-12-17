import Foundation

/// Only active survival time drives the pace, palette and multiplier floor.
struct DifficultyProfile: Equatable, Sendable {
    private static let unlockSteps = [2, 5, 10, 20, 32, 42, 56, 70]
    static let maximumLevel = 81
    private static let secondsPerLevel = 20

    enum Stage: Equatable, Sendable {
        case opening, medium, hard
    }

    var stage: Stage {
        switch level {
        case 41...: .hard
        case 11...: .medium
        default: .opening
        }
    }

    struct Goal: Sendable {
        let level: Int
        let seconds: Int
        func remaining(at elapsed: Int) -> Int { max(0, seconds - elapsed) }
        var factor: ScoreFactor { ScoreFactor(level: level, chain: 1) }
    }

    var nextGoal: Goal? {
        guard level < Self.maximumLevel else { return nil }
        return Goal(level: level + 1,
                    seconds: level * Self.secondsPerLevel)
    }

    static let initial = Self(level: 1, colorCount: 3, paceStep: 0)
    let level: Int
    let colorCount: Int
    private let paceStep: Int

    static func at(elapsed: Double) -> Self {
        let seconds = elapsed.isFinite ? max(0, elapsed) : 0
        let step = Int(min(Double(maximumLevel - 1), seconds / Double(secondsPerLevel)))
        let count = 3 + Self.unlockSteps.prefix { $0 <= step }.count
        return Self(level: 1 + step, colorCount: count, paceStep: step)
    }

    // Reach a noticeable pace early and taper the increase near the cap.
    private var pace: Double {
        let base = pow(Double(paceStep) / Double(Self.maximumLevel - 1), 0.55)
        // Each stage takes a small fraction of the remaining headroom.
        let boost: Double = switch stage {
        case .opening: 0
        case .medium: 0.04
        case .hard: 0.08
        }
        return base + boost * (1 - base)
    }

    var spawnInterval: Double { SpawnCadence.interval - (SpawnCadence.interval - 0.36) * pace }
    var startingSpeed: Double { SpawnCadence.startingSpeed + 365 * pace }
    var acceleration: Double { SpawnCadence.acceleration + 840 * pace }
    var maximumSpeed: Double { SpawnCadence.maximumSpeed + 810 * pace }
    var maximumIncoming: Int { stage == .hard ? 3 : 2 }

    var palette: [BlockColor] {
        Array([BlockColor.mint, .coral, .violet, .honey, .blue, .rose, .green, .orange, .lime, .indigo, .ice].prefix(colorCount))
    }

    static func starterColors<R: RandomNumberGenerator>(using random: inout R) -> [BlockColor] {
        let palette = initial.palette
        // Four starting blocks, exactly three colors, never an automatic triple.
        return (palette + [palette.randomElement(using: &random) ?? .mint]).shuffled(using: &random)
    }
}

/// A scheduled reminder must never replace an actual level transition.
struct StageSignals {
    static let reminderInterval = 25.0
    enum Event: Equatable {
        case announce(DifficultyProfile.Stage)
        case levelUp
        case reminder
    }

    private var previous: DifficultyProfile?
    private var nextReminder = Double.infinity

    mutating func advance(_ profile: DifficultyProfile, elapsed: Double) -> Event? {
        defer { previous = profile }
        if previous?.stage != profile.stage {
            nextReminder = profile.stage == .hard ? elapsed + Self.reminderInterval : .infinity
            return .announce(profile.stage)
        }
        if previous?.level != profile.level {
            if elapsed >= nextReminder { nextReminder = elapsed + Self.reminderInterval }
            return .levelUp
        }
        if elapsed >= nextReminder {
            nextReminder = elapsed + Self.reminderInterval
            return .reminder
        }
        return nil
    }
}
