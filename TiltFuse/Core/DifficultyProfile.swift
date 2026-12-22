import Foundation

/// Only active survival time drives the pace, palette and multiplier floor.
struct DifficultyProfile: Equatable, Sendable, Codable {
    private static let unlockSteps = [2, 5, 10, 20, 32, 42, 56, 70]
    static let maximumLevel = 81
    private var legacyTiming: Bool?
    var secondsPerLevel: Int { legacyTiming == true ? 20 : 15 }

    enum Stage: Equatable, Sendable, Codable {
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
        guard !isDaily, level < Self.maximumLevel else { return nil }
        return Goal(level: level + 1,
                    seconds: level * secondsPerLevel)
    }

    static let initial = Self(level: 1, colorCount: 3, paceStep: 0)
    let level: Int
    let colorCount: Int
    private let paceStep: Int
    private var isDaily = false

    // Fixed v1 drop speed and palette. No leveling or rescue weights.
    static let daily = Self(level: 1, colorCount: 4, paceStep: 6, isDaily: true)

    static func at(elapsed: Double, legacy: Bool = false) -> Self {
        let seconds = elapsed.isFinite ? max(0, elapsed) : 0
        let step = Int(min(Double(maximumLevel - 1), seconds / (legacy ? 20 : 15)))
        let count = 3 + Self.unlockSteps.prefix { $0 <= step }.count
        return Self(level: 1 + step, colorCount: count, paceStep: step, legacyTiming: legacy ? true : nil)
    }

    // A short, capped ramp with no stage changes or passive score boosts.
    static func blitz(elapsed: Double) -> Self {
        let fraction = min(1, max(0, elapsed / Double(BlitzRound.duration)))
        return Self(level: 1, colorCount: 4, paceStep: 10 + Int(18 * fraction))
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

    var spawnInterval: Double {
        isDaily ? DailyRound.interval : SpawnCadence.interval - (SpawnCadence.interval - 0.36) * pace
    }
    var startingSpeed: Double { SpawnCadence.startingSpeed + 365 * pace }
    var acceleration: Double { SpawnCadence.acceleration + 840 * pace }
    var maximumSpeed: Double { SpawnCadence.maximumSpeed + 810 * pace }
    var maximumIncoming: Int { stage == .hard ? 3 : 2 }

    var palette: [BlockColor] {
        if isDaily { return DailySequence.palette }
        return Array([BlockColor.mint, .coral, .violet, .honey, .blue, .rose, .green, .orange, .lime, .indigo, .ice].prefix(colorCount))
    }

    static func starterColors<R: RandomNumberGenerator>(using random: inout R) -> [BlockColor] {
        let palette = initial.palette
        // Four starting blocks, exactly three colors, never an automatic triple.
        return (palette + [palette.randomElement(using: &random) ?? .mint]).shuffled(using: &random)
    }
}

/// Numeric levels update the HUD and pace without pausing. Only a change of
/// difficulty stage can request a board reset and preparation break.
struct StageSignals: Codable, Sendable {
    static let reminderInterval = 25.0
    enum Event: Equatable {
        case intro
        case transition(DifficultyProfile.Stage)
        case reminder
    }

    private var previous: DifficultyProfile?
    private var nextReminder = Double.infinity
    private var quietUntil = 0.0

    mutating func advance(_ profile: DifficultyProfile, elapsed: Double) -> Event? {
        defer { previous = profile }
        guard let previous else {
            if profile.stage == .hard { nextReminder = elapsed + Self.reminderInterval }
            return profile.stage == .opening ? .intro : nil
        }
        if previous.stage != profile.stage {
            nextReminder = profile.stage == .hard ? elapsed + Self.reminderInterval : .infinity
            switch (previous.stage, profile.stage) {
            case (.opening, .medium), (.medium, .hard): return .transition(profile.stage)
            default: return nil
            }
        }
        // Avoid an independent danger reminder landing on the same level
        // boundary, including frame-time rounding just after the tick.
        if previous.level != profile.level { quietUntil = elapsed + 2 }
        guard elapsed >= nextReminder else { return nil }
        nextReminder = elapsed + Self.reminderInterval
        return elapsed >= quietUntil ? .reminder : nil
    }
}
