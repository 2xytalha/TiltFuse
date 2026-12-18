import Foundation

extension GameMode {
    var leaderboardID: String {
        switch self {
        case .endless: "droprush.endless.v1"
        case .blitz: "droprush.blitz.v1"
        case .daily: "droprush.daily.v1"
        }
    }
}

enum LeaderboardRules {
    static let dailyDuration: TimeInterval = 86_400

    static func utcStart(of date: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.startOfDay(for: date)
    }

    static func matchesDailyOccurrence(start: Date?, duration: TimeInterval, now: Date) -> Bool {
        guard let start else { return false }
        return start == utcStart(of: now) && duration == dailyDuration
    }
}

/// Only completed rounds are queued; the account and seed are fixed at completion.
struct LeaderboardSubmission: Codable, Equatable, Sendable {
    let playerID: String
    let mode: GameMode
    let score: Int64
    let dayUTC: UInt64?

    init?(playerID: String, mode: GameMode, score: Int64, dayUTC: UInt64?, now: Date) {
        guard !playerID.isEmpty, score > 0, Int(exactly: score) != nil else { return nil }
        if mode == .daily {
            guard dayUTC == DailyChallenge(date: now).dayUTC else { return nil }
        }
        self.playerID = playerID
        self.mode = mode
        self.score = score
        self.dayUTC = mode == .daily ? dayUTC : nil
    }

    func isCurrent(at now: Date) -> Bool {
        mode != .daily || dayUTC == DailyChallenge(date: now).dayUTC
    }

    func sharesBoard(with other: Self) -> Bool {
        playerID == other.playerID && mode == other.mode && dayUTC == other.dayUTC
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
