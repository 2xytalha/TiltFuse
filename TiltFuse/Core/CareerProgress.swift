import Foundation

/// Only this small accumulator travels with an unfinished Endless run. The
/// stream contains a random installation token and a mode, never a player ID.
struct CareerRound: Codable, Equatable, Sendable {
    fileprivate var stream = ""
    fileprivate var sequence = 0
    fileprivate(set) var blocks = 0
    fileprivate(set) var crosses = 0
    fileprivate(set) var clears = 0

    mutating func record(_ resolution: MissionEvent) {
        blocks = Self.add(blocks, resolution.blocks)
        crosses = Self.add(crosses, resolution.crosses)
        clears = Self.add(clears, resolution.clears)
    }

    fileprivate static func add(_ a: Int, _ b: Int) -> Int {
        let cap = 1_000_000_000
        return min(cap, min(cap, max(0, a)) + min(cap, max(0, b)))
    }
}

enum CareerTitle: CaseIterable, Sendable {
    case rookie, matcher, challenger, expert, master, rushLegend

    static func at(level: Int) -> Self {
        switch level {
        case 100...: .rushLegend
        case 75...: .master
        case 50...: .expert
        case 25...: .challenger
        case 10...: .matcher
        default: .rookie
        }
    }
}

enum CareerBadge: String, CaseIterable, Identifiable, Sendable {
    case firstRush, chainReaction, unstoppable, blastOff, crossfire
    case cleanSweep, starfall, breaker, demolition, highRoller
    case millionaire, survivor, overdrive, speedDemon, extraTime
    case perfectDay, dedicated, allRounder, collector, trendsetter
    case regular, taskmaster, sevenStars, personalBest, rushLegend
    case chainTen, chainMaster, beatThousand, beatMaster, mergeRank, mergeCrown

    var id: String { "droprush.achievement.\(rawValue).v1" }
    var goal: Int {
        switch self {
        case .firstRush, .blastOff, .cleanSweep, .perfectDay: 1
        case .chainReaction, .allRounder: 4
        case .unstoppable, .collector: 8
        case .crossfire, .rushLegend: 100
        case .starfall: 25
        case .breaker: 1_000
        case .demolition: 10_000
        case .highRoller: 100_000
        case .millionaire: 1_000_000
        case .survivor: 600
        case .overdrive: 51
        case .speedDemon: 40_000
        case .extraTime: 20
        case .dedicated, .sevenStars: 7
        case .trendsetter: 18
        case .regular: 14
        case .taskmaster: 30
        case .personalBest, .chainTen: 10
        case .chainMaster: 60
        case .beatThousand: 1000
        case .beatMaster: 5000
        case .mergeRank, .mergeCrown: 2048
        }
    }
}

/// Per-installation, per-mode growing counter. The sequence is the completed
/// round count. A stale checkpoint can never claim the same finish again.
private struct CareerStream: Codable, Sendable, Equatable {
    var rounds = 0
    var blocks = 0
    var crosses = 0
    var clears = 0
    var records = 0

    mutating func add(_ other: Self) {
        rounds = CareerRound.add(rounds, other.rounds)
        blocks = CareerRound.add(blocks, other.blocks)
        crosses = CareerRound.add(crosses, other.crosses)
        clears = CareerRound.add(clears, other.clears)
        records = CareerRound.add(records, other.records)
    }

    mutating func merge(_ other: Self) {
        rounds = max(rounds, other.rounds)
        blocks = max(blocks, other.blocks)
        crosses = max(crosses, other.crosses)
        clears = max(clears, other.clears)
        records = max(records, other.records)
    }
}

/// Collection totals are projections of the merged day ledger. Never add
/// per-device mission counts, since two devices can finish the same task.
struct CareerCollection: Sendable, Equatable, Codable {
    var owned = 0
    var missions = 0
    var days = 0
    var streak = 0
    var solved: Int?

    init() {}

    init(_ storage: CollectionProgress) {
        if !storage.solvedPuzzles.isEmpty { solved = storage.solvedPuzzles.count }
        owned = storage.ownedCount
        missions = storage.missionCount
        days = storage.completedMissionDays
        streak = storage.bestStreak
    }

    mutating func merge(_ other: Self) {
        if let count = other.solved { solved = max(solved ?? 0, count) }
        owned = max(owned, other.owned)
        missions = max(missions, other.missions)
        days = max(days, other.days)
        streak = max(streak, other.streak)
    }
}

struct CareerProgress: Codable, Equatable, Sendable {
    private var streams: [String: CareerStream] = [:]
    private var modes: Set<String> = []
    private var collection = CareerCollection()
    private var bestCombo = 0
    private var bestScore = 0
    private var endlessSeconds = 0
    private var endlessLevel = 0
    // Optional to preserve the original career payload. Personal records never add across devices.
    private var beatBest: Int?
    private var mergeBest: Int?
    private var mergeTile: Int?

    mutating func trackArcade(beat: Int, merge: Int, tile: Int) {
        var changed = false
        if beat > (beatBest ?? 0), beat <= 1_000_000_000 { beatBest = beat; changed = true }
        if merge > (mergeBest ?? 0), merge <= 1_000_000_000 { mergeBest = merge; changed = true }
        if tile > (mergeTile ?? 0), tile <= NumberMerge.maxTile, tile.nonzeroBitCount == 1 {
            mergeTile = tile
            changed = true
        }
        if changed { unlock() }
    }

    private var blitzScore = 0
    private var blitzBonus = 0
    private var completedDays: Set<Int> = []
    private var earned: Set<String> = []
    // Remember Game Center's highest displayed percentages without turning
    // rounded percentage values into fabricated block counts or extra XP.
    private var reported: [String: Int] = [:]

    func begin(installation: String, mode: GameMode) -> CareerRound {
        let key = installation + "/" + mode.leaderboardID
        return CareerRound(stream: key, sequence: CareerRound.add(streams[key]?.rounds ?? 0, 1))
    }

    mutating func track(_ projection: CareerCollection) {
        let old = collection
        collection.merge(projection)
        if old != collection { unlock() }
    }

    @discardableResult
    mutating func finish(_ run: CareerRound, mode: GameMode, score: Int64, combo: Int,
                         seconds: Int, level: Int, personalBest: Bool, daily: DailyResult?) -> Bool {
        // An empty round must not be a source of unlimited passive XP.
        guard score > 0, run.stream.hasSuffix("/" + mode.leaderboardID) else { return false }
        var tally = streams[run.stream] ?? CareerStream()
        guard tally.rounds < 1_000_000_000, run.sequence == tally.rounds + 1 else { return false }
        tally.add(CareerStream(rounds: 1, blocks: run.blocks, crosses: run.crosses, clears: run.clears,
                               records: personalBest ? 1 : 0))
        streams[run.stream] = tally
        modes.insert(mode.leaderboardID)
        bestScore = max(bestScore, Int(clamping: score))
        bestCombo = max(bestCombo, combo)
        switch mode {
        case .endless:
            endlessSeconds = max(endlessSeconds, seconds)
            endlessLevel = max(endlessLevel, level)
        case .blitz:
            blitzScore = max(blitzScore, Int(clamping: score))
            blitzBonus = max(blitzBonus, max(0, seconds) - BlitzRound.duration)
        case .daily:
            if let daily, daily.outcome == .complete, daily.drops == DailyRound.limit,
               let day = Self.dayNumber(daily.challenge.dayUTC), day >= (completedDays.max() ?? 0) {
                completedDays.insert(day)
            }
        case .weekly: break
        }
        unlock()
        return true
    }

    mutating func merge(_ other: Self) {
        for (id, totals) in other.streams { streams[id, default: CareerStream()].merge(totals) }
        modes.formUnion(other.modes)
        collection.merge(other.collection)
        bestCombo = max(bestCombo, other.bestCombo)
        bestScore = max(bestScore, other.bestScore)
        endlessSeconds = max(endlessSeconds, other.endlessSeconds)
        endlessLevel = max(endlessLevel, other.endlessLevel)
        blitzScore = max(blitzScore, other.blitzScore)
        blitzBonus = max(blitzBonus, other.blitzBonus)
        completedDays.formUnion(other.completedDays)
        trackArcade(beat: other.beatBest ?? 0, merge: other.mergeBest ?? 0, tile: other.mergeTile ?? 0)
        earned.formUnion(other.earned)
        reported.merge(other.reported) { max($0, $1) }
        unlock()
    }

    /// Incoming Game Center progress in basis points. An unlocked badge is a
    /// set membership, so local, CloudKit and GameKit can deliver it in any order.
    mutating func restoreAchievements(_ values: [String: Int]) {
        for badge in CareerBadge.allCases {
            guard let points = values[badge.id], (1...10_000).contains(points) else { continue }
            if points >= 10_000 { earned.insert(badge.id) }
            else if points > reported[badge.id, default: 0] { reported[badge.id] = points }
        }
        unlock()
    }

    private mutating func unlock() {
        let current = summary
        for badge in CareerBadge.allCases where current.meetsGoal(badge) {
            earned.insert(badge.id)
        }
        // A badge bonus itself can cross the final XP threshold.
        if !earned.contains(CareerBadge.rushLegend.id), summary.level == 100 {
            earned.insert(CareerBadge.rushLegend.id)
        }
    }

    private static func dayNumber(_ utc: UInt64) -> Int? {
        guard (19_700_101...99_991_231).contains(utc) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let parts = DateComponents(year: Int(utc / 10_000), month: Int(utc / 100 % 100), day: Int(utc % 100))
        guard let date = calendar.date(from: parts) else { return nil }
        return Int(date.timeIntervalSince1970 / 86_400)
    }

    func dailyStreak(at date: Date) -> Int {
        let today = Int(floor(date.timeIntervalSince1970 / 86_400))
        let last = completedDays.contains(today) ? today : today - 1
        var count = 0
        while completedDays.contains(last - count) { count += 1 }
        return count
    }

    private var longestDailyStreak: Int {
        var longest = 0
        for day in completedDays where day > Int.min && day < Int.max && !completedDays.contains(day - 1) {
            var length = 1
            while day < Int.max - length && completedDays.contains(day + length) { length += 1 }
            longest = max(longest, length)
        }
        return longest
    }

    var summary: CareerSummary {
        var totals = CareerStream()
        for stream in streams.values { totals.add(stream) }
        let xp = totals.rounds * 25 + totals.blocks + totals.crosses * 4 + totals.clears * 10
            + totals.records * 40 + min(1_000_000_000, max(0, collection.missions)) * 30 + earned.count * 50
        let level = CareerSummary.level(for: xp)
        return CareerSummary(xp: xp, level: level, earned: earned, reported: reported, values: [
            .firstRush: totals.rounds, .chainReaction: bestCombo, .unstoppable: bestCombo,
            .blastOff: totals.crosses, .crossfire: totals.crosses, .cleanSweep: totals.clears,
            .starfall: totals.clears, .breaker: totals.blocks, .demolition: totals.blocks,
            .highRoller: bestScore, .millionaire: bestScore, .survivor: endlessSeconds,
            .overdrive: endlessLevel, .speedDemon: blitzScore, .extraTime: blitzBonus,
            .perfectDay: completedDays.count, .dedicated: longestDailyStreak,
            .allRounder: modes.count, .collector: collection.owned, .trendsetter: collection.owned,
            .regular: collection.streak, .taskmaster: collection.missions, .sevenStars: collection.days,
            .personalBest: totals.records, .rushLegend: level,
            .chainTen: collection.solved ?? 0, .chainMaster: collection.solved ?? 0,
            .beatThousand: beatBest ?? 0, .beatMaster: beatBest ?? 0,
            .mergeRank: mergeBest ?? 0, .mergeCrown: mergeTile ?? 0
        ])
    }
}

struct CareerSummary: Equatable, Sendable {
    let xp: Int
    let level: Int
    let earned: Set<String>
    fileprivate let reported: [String: Int]
    fileprivate let values: [CareerBadge: Int]

    static func threshold(_ level: Int) -> Int {
        let n = min(100, max(1, level)) - 1
        return n * (120 + n * 8)
    }

    static func level(for xp: Int) -> Int {
        var low = 1, high = 100
        while low < high {
            let middle = (low + high + 1) / 2
            if threshold(middle) <= xp { low = middle } else { high = middle - 1 }
        }
        return low
    }

    static let rewardInterval = 5
    static let frameLevels = [25, 50, 75, 100]

    /// Unrounded scored-round total from the merged per-installation ledger.
    /// Do not derive this from XP or Game Center achievement percentages.
    var completedRounds: Int { values[.firstRush, default: 0] }

    var milestoneStars: Int { level / Self.rewardInterval }
    var unlockedFrames: [Int] { Self.frameLevels.filter { $0 <= level } }
    static func rankLevel(for level: Int) -> Int? {
        frameLevels.last { $0 <= level }
    }
    var activeFrame: Int? { Self.rankLevel(for: level) }

    static func rankFraction(level: Int, progress: Double) -> Double {
        min(1, max(0, (Double(level) + min(1, max(0, progress))) / 100))
    }
    var nextRewardLevel: Int? {
        level < 100 ? min(100, (level / Self.rewardInterval + 1) * Self.rewardInterval) : nil
    }

    var title: CareerTitle { .at(level: level) }
    var nextXP: Int { Self.threshold(level + 1) }
    var fraction: Double {
        guard level < 100 else { return 1 }
        let start = Self.threshold(level)
        return Double(xp - start) / Double(nextXP - start)
    }

    fileprivate func meetsGoal(_ badge: CareerBadge) -> Bool {
        values[badge, default: 0] >= badge.goal
    }

    func basisPoints(_ badge: CareerBadge) -> Int {
        if earned.contains(badge.id) { return 10_000 }
        let actual = max(0, min(badge.goal, values[badge, default: 0]))
        return max(reported[badge.id, default: 0], actual * 10_000 / badge.goal)
    }

    var reports: [String: Int] {
        Dictionary(uniqueKeysWithValues: CareerBadge.allCases.map { ($0.id, basisPoints($0)) })
    }
}

enum DailyInvite {
    static func link(for challenge: DailyChallenge) -> URL {
        URL(string: "droprush://daily/v\(DailyChallenge.rulesVersion)/\(challenge.dayUTC)")!
    }

    /// Never accept scores, arbitrary seeds, dates or redirects from a share.
    static func accepts(_ url: URL, now: Date, associatedDomain: String? = nil) -> Bool {
        let challenge = DailyChallenge(date: now)
        if url.absoluteString == link(for: challenge).absoluteString { return true }
        // Until the verified AASA deployment exists, callers leave the domain nil.
        guard let associatedDomain, let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme == "https", parts.host == associatedDomain, parts.user == nil, parts.password == nil,
              parts.port == nil, parts.query == nil, parts.fragment == nil else { return false }
        return parts.percentEncodedPath == "/daily/v\(DailyChallenge.rulesVersion)/\(challenge.dayUTC)"
    }
}

#if UNSIGNED_PREVIEW
extension CareerSummary {
    static func preview(xp: Int, badges: Int) -> Self {
        Self(xp: xp, level: level(for: xp), earned: Set(CareerBadge.allCases.prefix(badges).map(\.id)),
             reported: [:], values: [:])
    }
}
#endif
