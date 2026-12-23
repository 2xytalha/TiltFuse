import Foundation

enum GameMode: CaseIterable, Hashable, Sendable, Codable {
    case endless, blitz, daily, weekly

    static let primary: [Self] = [.endless, .blitz, .daily]
    var timed: Bool { self == .blitz || self == .weekly }

    var title: GameText {
        switch self {
        case .endless: .endless
        case .blitz: .blitz
        case .daily: .daily
        case .weekly: .weekly
        }
    }

    var recordLabel: GameText {
        switch self {
        case .endless: .highScore
        case .blitz: .blitzBest
        case .daily: .dailyBest
        case .weekly: .weeklyBest
        }
    }

    var comboWindow: Double {
        switch self {
        case .endless, .daily: 3.0
        case .blitz, .weekly: 2.5
        }
    }

    var usesOverflow: Bool { timed || self == .daily }

    func recordKey(on challenge: DailyChallenge? = nil) -> String {
        switch self {
        case .endless: "tiltfuse.highScore" // Keep existing records.
        case .blitz: "tiltfuse.blitz.highScore"
        case .weekly: WeeklyChallenge(date: .now).recordKey
        case .daily: (challenge ?? DailyChallenge(date: .now)).recordKey
        }
    }

    func profile(at elapsed: Double) -> DifficultyProfile {
        switch self {
        case .endless: .at(elapsed: elapsed)
        case .blitz, .weekly: .blitz(elapsed: elapsed)
        case .daily: .daily
        }
    }
}

/// Resolve the key once, so a round spanning UTC midnight still belongs to its seed.
struct ModeRecord: Sendable {
    private let key: String

    init(_ mode: GameMode, on challenge: DailyChallenge? = nil, week: WeeklyChallenge? = nil) {
        if mode == .weekly, let week { key = week.recordKey }
        else { key = mode.recordKey(on: challenge) }
    }

    func best(in defaults: UserDefaults = .standard) -> Int64 {
        Int64(defaults.integer(forKey: key))
    }

    @discardableResult
    func submit(_ score: Int64, in defaults: UserDefaults = .standard) -> Bool {
        guard score > best(in: defaults) else { return false }
        defaults.set(score, forKey: key)
        return true
    }
}

/// The deadline uses active time, including hitstop but excluding pauses.
struct BlitzRound: Sendable {
    static let duration = 120
    static let feverTarget = 5
    static let pointSeconds = 0.5
    static let rewardSeconds = 5
    private(set) var fever = 0
    private(set) var bonusSeconds = 0.0
    var deadline: Double { Double(Self.duration) + bonusSeconds }

    func remaining(at elapsed: Double) -> Int {
        Int(max(0, deadline - elapsed).rounded(.up))
    }

    @discardableResult
    mutating func collectTimeBonus(at elapsed: Double) -> Bool {
        guard elapsed < deadline else { return false }
        bonusSeconds += FlyByBonus.extraSeconds
        return true
    }

    // A resolution can contain several clusters, but advances the chain only once.
    mutating func recordResolution(multiplier: Int, elapsed: Double) {
        guard elapsed < deadline, multiplier >= 2 else { return }
        fever += 1
        bonusSeconds += Self.pointSeconds
        if fever == Self.feverTarget {
            fever = 0
            bonusSeconds += Double(Self.rewardSeconds)
        }
    }
}

/// Only live, unheld, non-fusing tiles above the line are supplied each frame.
/// Dropping a tile from that snapshot cancels just its own countdown.
struct BoardOverflow {
    struct Sample {
        let id: BlockID
        let resting: Bool
        let speed: Double
        let spin: Double
    }

    private var slowSince: [BlockID: Double] = [:]
    private var deadlines: [BlockID: Double] = [:]

    mutating func rescue(_ id: BlockID) {
        slowSince.removeValue(forKey: id)
        deadlines.removeValue(forKey: id)
    }

    mutating func inspect(_ samples: [Sample], at time: Double) -> Int? {
        if samples.isEmpty {
            slowSince.removeAll(keepingCapacity: true)
            deadlines.removeAll(keepingCapacity: true)
            return nil
        }
        let live = Set(samples.map(\.id))
        slowSince = slowSince.filter { live.contains($0.key) }
        deadlines = deadlines.filter { live.contains($0.key) }
        for tile in samples where deadlines[tile.id] == nil {
            if tile.resting {
                deadlines[tile.id] = time + 3
            } else if tile.speed < 0.12 * BlockLayout.side && abs(tile.spin) < 0.15 {
                let start = slowSince[tile.id] ?? time
                slowSince[tile.id] = start
                if time >= start + 0.15 { deadlines[tile.id] = start + 0.15 + 3 }
            } else {
                slowSince.removeValue(forKey: tile.id)
            }
        }
        guard let first = deadlines.values.min() else { return nil }
        return min(3, Int(max(0, first - time).rounded(.up)))
    }
}
