import Foundation

extension GameMode {
    var leaderboardID: String {
        switch self {
        case .endless: "droprush.endless.v1"
        case .blitz: "droprush.blitz.v1"
        case .daily: "droprush.daily.v1"
        case .weekly: "droprush.weekly.v1"
        }
    }
}

enum LeaderboardRules {
    static let dailyDuration: TimeInterval = 86_400

    // Deliberately generous. Endless and bonus-extended Blitz have no fixed duration.
    static func scoreCeiling(for mode: GameMode) -> Int64 {
        switch mode {
        case .daily: 100_000_000_000
        case .weekly: 1_000_000_000_000
        case .endless, .blitz: Int64.max / 4 - 1
        }
    }

    static func utcStart(of date: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.startOfDay(for: date)
    }

    static func weekStart(of date: Date) -> Date { WeeklyChallenge(date: date).start }

    static func occurrence(for mode: GameMode, at date: Date) -> UInt64? {
        switch mode {
        case .daily: DailyChallenge(date: date).dayUTC
        case .weekly: WeeklyChallenge(date: date).ranked ? WeeklyChallenge(date: date).weekUTC : nil
        case .endless, .blitz: nil
        }
    }

    static func matches(_ mode: GameMode, start: Date?, duration: TimeInterval,
                        now: Date, yesterday: Bool = false) -> Bool {
        if yesterday && mode != .daily { return false }
        switch mode {
        case .weekly: return WeeklyChallenge(date: now).ranked && start == weekStart(of: now) && duration == WeeklyChallenge.duration
        case .daily:
            let date = yesterday ? now.addingTimeInterval(-dailyDuration) : now
            return matchesDailyOccurrence(start: start, duration: duration, now: date)
        case .endless, .blitz: return true
        }
    }

    static func matchesDailyOccurrence(start: Date?, duration: TimeInterval, now: Date) -> Bool {
        guard let start else { return false }
        return start == utcStart(of: now) && duration == dailyDuration
    }
}

/// These are scoreboards, never physics modes or timed occurrences.
enum ArcadeBoard: String, Codable, CaseIterable, Sendable {
    case beat, merge
    var leaderboardID: String { "droprush." + rawValue + ".v1" }
    var minimum: Int64 { self == .merge ? 2048 : 1 }
    var bestKey: String { self == .merge ? NumberMerge.bestKey : BlockFit.bestKey }

    func accepts(_ score: Int64) -> Bool {
        (minimum...1_000_000_000).contains(score) && (self != .merge || score.isMultiple(of: 4))
    }
}

/// Physics rounds are final. Open-ended arcade boards can also post a score checkpoint.
struct LeaderboardSubmission: Codable, Equatable, Sendable {
    let playerID: String
    let mode: GameMode?
    let arcade: ArcadeBoard?
    let score: Int64
    let dayUTC: UInt64?

    init?(playerID: String, mode: GameMode, score: Int64, dayUTC: UInt64?, now: Date) {
        guard !playerID.isEmpty, score > 0, score <= LeaderboardRules.scoreCeiling(for: mode), Int(exactly: score) != nil else { return nil }
        let occurrence = LeaderboardRules.occurrence(for: mode, at: now)
        if mode == .weekly && occurrence == nil { return nil }
        if let occurrence, dayUTC != occurrence { return nil }
        self.playerID = playerID
        self.arcade = nil
        self.mode = mode
        self.score = score
        self.dayUTC = occurrence
    }

    init?(playerID: String, arcade: ArcadeBoard, score: Int64) {
        guard !playerID.isEmpty, arcade.accepts(score) else { return nil }
        self.playerID = playerID
        self.mode = nil
        self.arcade = arcade
        self.score = score
        self.dayUTC = nil
    }

    func isCurrent(at now: Date) -> Bool {
        guard !playerID.isEmpty else { return false }
        if let arcade { return mode == nil && dayUTC == nil && arcade.accepts(score) }
        guard let mode else { return false }
        return score > 0 && score <= LeaderboardRules.scoreCeiling(for: mode) &&
        (mode != .weekly || dayUTC != nil) && dayUTC == LeaderboardRules.occurrence(for: mode, at: now)
    }

    func sharesBoard(with other: Self) -> Bool {
        playerID == other.playerID && mode == other.mode && arcade == other.arcade && dayUTC == other.dayUTC
    }
}

struct LeaderboardQueue: Codable, Sendable {
    private(set) var entries: [LeaderboardSubmission] = []
    static let capacity = 60

    mutating func prune(at now: Date) {
        entries.removeAll { !$0.isCurrent(at: now) }
    }

    mutating func enqueue(_ item: LeaderboardSubmission, now: Date) {
        prune(at: now)
        guard item.isCurrent(at: now) else { return }
        if let index = entries.firstIndex(where: { $0.sharesBoard(with: item) }) {
            guard entries[index].score < item.score else { return }
            entries.remove(at: index)
        }
        entries.append(item)
        if entries.count > Self.capacity { entries.removeFirst(entries.count - Self.capacity) }
    }

    mutating func acknowledge(_ item: LeaderboardSubmission) {
        entries.removeAll { $0.sharesBoard(with: item) && $0.score <= item.score }
    }
}
