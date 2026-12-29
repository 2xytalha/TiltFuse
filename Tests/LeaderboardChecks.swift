import Foundation

enum LeaderboardChecks {
    static func run() {
        let ids = GameMode.allCases.map(\.leaderboardID)
        precondition(Set(ids).count == 4)
        precondition(GameMode.weekly.leaderboardID == "droprush.weekly.v1")
        let before = Date(timeIntervalSince1970: 1_800_057_599)
        let after = LeaderboardRules.utcStart(of: before).addingTimeInterval(86_400)
        let start = LeaderboardRules.utcStart(of: before)
        let day = DailyChallenge(date: before).dayUTC
        precondition(DailyChallenge(date: after).dayUTC != day)
        precondition(LeaderboardRules.matchesDailyOccurrence(start: start, duration: 86_400, now: before))
        precondition(!LeaderboardRules.matchesDailyOccurrence(start: start, duration: 86_400, now: after))
        precondition(!LeaderboardRules.matchesDailyOccurrence(start: start.addingTimeInterval(3_600), duration: 86_400, now: before))
        precondition(!LeaderboardRules.matchesDailyOccurrence(start: start, duration: 43_200, now: before))
        precondition(LeaderboardSubmission(playerID: "a", mode: .daily, score: 100, dayUTC: day, now: after) == nil)
        precondition(LeaderboardSubmission(playerID: "a", mode: .endless, score: 0, dayUTC: nil, now: before) == nil)
        precondition(LeaderboardSubmission(playerID: "", mode: .blitz, score: 100, dayUTC: nil, now: before) == nil)
        for mode in GameMode.allCases {
            let occurrence = LeaderboardRules.occurrence(for: mode, at: before)
            let cap = LeaderboardRules.scoreCeiling(for: mode)
            precondition(LeaderboardSubmission(playerID: "a", mode: mode, score: cap, dayUTC: occurrence, now: before) != nil)
            precondition(LeaderboardSubmission(playerID: "a", mode: mode, score: cap + 1, dayUTC: occurrence, now: before) == nil)
        }
        var queue = LeaderboardQueue()
        let first = LeaderboardSubmission(playerID: "a", mode: .endless, score: 100, dayUTC: nil, now: before)!
        let better = LeaderboardSubmission(playerID: "a", mode: .endless, score: 200, dayUTC: nil, now: before)!
        let other = LeaderboardSubmission(playerID: "b", mode: .endless, score: 50, dayUTC: nil, now: before)!
        let daily = LeaderboardSubmission(playerID: "a", mode: .daily, score: 300, dayUTC: day, now: before)!
        for item in [first, better, first, other, daily] { queue.enqueue(item, now: before) }
        precondition(queue.entries.count == 3)
        queue.acknowledge(first) // A slower network response cannot delete the newer high score.
        precondition(queue.entries.contains(better))
        queue.prune(at: after)
        precondition(queue.entries == [better, other])
        let encoded = try! JSONEncoder().encode(queue)
        let decoded = try! JSONDecoder().decode(LeaderboardQueue.self, from: encoded)
        precondition(decoded.entries == queue.entries)
        queue.acknowledge(better)
        precondition(queue.entries == [other])
        precondition(ArcadeBoard.merge.leaderboardID == "droprush.merge.v1")
        precondition(ArcadeBoard.beat.leaderboardID == "droprush.beat.v1")
        precondition(Set(ids + ArcadeBoard.allCases.map(\.leaderboardID)).count == 6)
        precondition(LeaderboardSubmission(playerID: "a", arcade: .merge, score: 2044) == nil)
        precondition(LeaderboardSubmission(playerID: "a", arcade: .merge, score: 2047) == nil)
        precondition(LeaderboardSubmission(playerID: "a", arcade: .merge, score: 2049) == nil)
        precondition(LeaderboardSubmission(playerID: "a", arcade: .beat, score: 0) == nil)
        precondition(LeaderboardSubmission(playerID: "a", arcade: .beat, score: 1_000_000_001) == nil)
        let merge = LeaderboardSubmission(playerID: "a", arcade: .merge, score: 2048)!
        let beat = LeaderboardSubmission(playerID: "a", arcade: .beat, score: 2048)!
        let switched = LeaderboardSubmission(playerID: "b", arcade: .merge, score: 2048)!
        let upgraded = LeaderboardSubmission(playerID: "a", arcade: .merge, score: 2052)!
        var mixed = LeaderboardQueue()
        for item in [first, merge, switched, beat, upgraded, merge] { mixed.enqueue(item, now: before) }
        mixed.acknowledge(merge)
        precondition(mixed.entries == [first, switched, beat, upgraded])
        let stored = try! JSONEncoder().encode(mixed)
        let restored = try! JSONDecoder().decode(LeaderboardQueue.self, from: stored)
        precondition(restored.entries == mixed.entries)
        print("PASS six board identities, 2048 threshold and independent account queues")
        weeklyCases(before)
        let official = WeeklyChallenge.firstRankedStart
        let preview = official.addingTimeInterval(-1)
        precondition(!LeaderboardRules.matches(.weekly, start: LeaderboardRules.weekStart(of: preview),
                                               duration: WeeklyChallenge.duration, now: preview))
        precondition(LeaderboardSubmission(playerID: "a", mode: .weekly, score: 100,
                                           dayUTC: WeeklyChallenge(date: preview).weekUTC, now: preview) == nil)
        precondition(LeaderboardRules.matches(.weekly, start: official, duration: WeeklyChallenge.duration, now: official))
        precondition(LeaderboardRules.matches(.daily, start: start, duration: 86_400, now: after, yesterday: true))
        precondition(!LeaderboardRules.matches(.daily, start: start.addingTimeInterval(-86_400),
                                               duration: 86_400, now: after, yesterday: true))
        precondition(!LeaderboardRules.matches(.daily, start: after, duration: 86_400, now: after, yesterday: true))
        print("PASS leaderboard IDs, UTC occurrence, score eligibility and account-scoped offline queue")
    }

    private static func weeklyCases(_ now: Date) {
        let start = LeaderboardRules.weekStart(of: now)
        let end = start.addingTimeInterval(604_800)
        let monday = DailyChallenge(date: start).dayUTC
        precondition(LeaderboardRules.matches(.weekly, start: start, duration: 604_800, now: now))
        precondition(!LeaderboardRules.matches(.weekly, start: start, duration: 86_400, now: now))
        precondition(!LeaderboardRules.matches(.weekly, start: start, duration: 604_800, now: end))
        precondition(!LeaderboardRules.matches(.weekly, start: start.addingTimeInterval(3600),
                                               duration: 604_800, now: now))
        precondition(LeaderboardSubmission(playerID: "a", mode: .weekly, score: 25, dayUTC: nil, now: now) == nil)
        let item = LeaderboardSubmission(playerID: "a", mode: .weekly, score: 25, dayUTC: monday, now: now)!
        var queue = LeaderboardQueue()
        queue.enqueue(item, now: end.addingTimeInterval(-1))
        precondition(queue.entries == [item])
        queue.prune(at: end)
        precondition(queue.entries.isEmpty)
        precondition(LeaderboardSubmission(playerID: "a", mode: .weekly, score: 25, dayUTC: monday, now: end) == nil)
    }
}
