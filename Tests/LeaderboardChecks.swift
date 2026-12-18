import Foundation

enum LeaderboardChecks {
    static func run() {
        let ids = GameMode.allCases.map(\.leaderboardID)
        precondition(Set(ids).count == 3)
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
        print("PASS leaderboard IDs, UTC occurrence, score eligibility and account-scoped offline queue")
    }
}
