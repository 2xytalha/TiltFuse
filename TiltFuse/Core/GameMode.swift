import Foundation

enum GameMode: CaseIterable, Hashable, Sendable {
    case endless, blitz, daily

    var title: String {
        switch self {
        case .endless: "Endless Flow"
        case .blitz: "2-Minute Blitz"
        case .daily: "Daily Seed"
        }
    }

    var comboWindow: Double {
        switch self {
        case .endless, .daily: 3.0
        case .blitz: 2.5
        }
    }

    var usesOverflow: Bool { self == .blitz || self == .daily }

    func recordKey(on challenge: DailyChallenge? = nil) -> String {
        switch self {
        case .endless: "tiltfuse.highScore" // Keep existing records.
        case .blitz: "tiltfuse.blitz.highScore"
        case .daily: (challenge ?? DailyChallenge(date: .now)).recordKey
        }
    }

    func profile(at elapsed: Double) -> DifficultyProfile {
        switch self {
        case .endless: .at(elapsed: elapsed)
        case .blitz: .blitz(elapsed: elapsed)
        case .daily: .daily
        }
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

    static func bonusText(_ seconds: Double) -> String {
        seconds.formatted(.number.precision(.fractionLength(0...1)))
    }

    func remaining(at elapsed: Double) -> Int {
        Int(max(0, deadline - elapsed).rounded(.up))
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
