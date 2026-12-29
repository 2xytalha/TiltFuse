import Foundation

/// A receipt has one stable bit per UTC action, including slots completed at
/// the original v1 rate. Unioning two devices can never pay the same slot twice.
private struct DayReceipt: Equatable, Sendable {
    static let visit: UInt8 = 1
    static let pickup: UInt8 = 2
    static func mission(_ slot: Int) -> UInt8 { 4 << slot }
    static func legacy(_ slot: Int) -> UInt8 { 32 << slot }

    var bits: UInt8
    func completed(_ slot: Int) -> Bool {
        bits & (Self.mission(slot) | Self.legacy(slot)) != 0
    }
    var completed: Int { Int(((bits >> 2 | bits >> 5) & 7).nonzeroBitCount) }
    var stars: Int {
        var amount = (bits & 3).nonzeroBitCount
        for slot in 0..<3 {
            if bits & Self.mission(slot) != 0 { amount += slot + 1 }
            else if bits & Self.legacy(slot) != 0 { amount += 1 }
        }
        if completed == 3 && bits & 28 != 0 { amount += 1 }
        return amount
    }
}

private struct Attendance: Codable, Equatable, Sendable {
    var lastDay: UInt64
    var count: Int
    var earnedAurora: Bool

    static func visit(_ today: UInt64, previous: Attendance?, shield: inout UInt64) -> Self {
        var count = 1
        if let previous, today > previous.lastDay {
            let gap = ordinal(today) - ordinal(previous.lastDay)
            let month = today / 100
            if gap == 1 || (gap == 2 && shield < month) {
                if gap == 2 { shield = month }
                count += min(previous.count, 999_999)
            }
        }
        return Self(lastDay: today, count: count, earnedAurora: previous?.earnedAurora == true || count >= 7)
    }

    // Gregorian day numbers. No locale, time-zone, DST, or month boundary
    // affects the gap. Called only at check-in and during a cloud merge.
    private static func ordinal(_ day: UInt64) -> Int {
        let month = Int(day / 100 % 100)
        let y = Int(day / 10_000) - (month < 3 ? 1 : 0)
        let m = month < 3 ? month + 9 : month - 3
        return 365 * y + y / 4 - y / 100 + y / 400 + (153 * m + 2) / 5 + Int(day % 100)
    }
}

private struct RewardJournal: Codable, Equatable, Sendable {
    var legacyStars = 0
    var imported: Attendance?
    var attendance: Attendance?
    var peak = 0
    var protectedMonth: UInt64 = 0
    var threeDays = false
    var visits: [UInt64: UInt8] = [:]
    var purchases: [Cosmetic: Int] = [:]
    var weekly: Set<Int> = []
    // Optional fields preserve every pre-1.4 receipt unchanged on decode.
    var careerLevel: Int?
    var weeklyTiers: [UInt64: WeeklyClaim]?
    var legacyWeekly: Set<Int>?
    var puzzles: Set<Int>?
    // Unlike visit and legacy mission stars, these receipts add spendable coins only.
    var arcadeClaims: [UInt64: UInt8]?
    var arcadeCoins: Int { arcadeClaims?.values.reduce(0) { $0 + $1.nonzeroBitCount } ?? 0 }

    struct WeeklyClaim: Codable, Equatable, Sendable {
        let event: Int
        let tier: WeeklyTier
    }

    var milestoneStars: Int { (careerLevel ?? 0) / CareerSummary.rewardInterval }

    var weeklyStars: Int {
        let claims = weeklyTiers ?? [:]
        var awardedEvents = legacyWeekly ?? weekly
        var result = 0
        for claim in claims.values {
            result += claim.tier.baseStars
            if claim.tier == .gold && !awardedEvents.insert(claim.event).inserted { result += 5 }
        }
        // Counting duplicate golds is independent of dictionary iteration order.
        return result
    }

    var total: Int {
        visits.values.reduce(legacyStars + (threeDays ? 5 : 0) + milestoneStars + weeklyStars + (puzzles?.count ?? 0)) { $0 + DayReceipt(bits: $1).stars }
    }

    mutating func credit(_ mask: UInt8, day: UInt64) -> Int {
        let before = visits[day, default: 0]
        let after = before | mask
        guard before != after else { return 0 }
        visits[day] = after
        return DayReceipt(bits: after).stars - DayReceipt(bits: before).stars
    }

    mutating func merge(_ other: Self) {
        legacyStars = max(legacyStars, other.legacyStars)
        threeDays = threeDays || other.threeDays
        if legacyWeekly != nil || other.legacyWeekly != nil {
            legacyWeekly = (legacyWeekly ?? weekly).union(other.legacyWeekly ?? other.weekly)
        }
        if let incoming = other.arcadeClaims {
            var claims = arcadeClaims ?? [:]
            claims.merge(incoming) { $0 | $1 }
            arcadeClaims = claims
        }
        weekly.formUnion(other.weekly)
        if let solved = other.puzzles { puzzles = (puzzles ?? []).union(solved) }
        if careerLevel != nil || other.careerLevel != nil {
            careerLevel = max(careerLevel ?? 0, other.careerLevel ?? 0)
        }
        if weeklyTiers != nil || other.weeklyTiers != nil {
            var claims = weeklyTiers ?? [:]
            claims.merge(other.weeklyTiers ?? [:]) { old, new in
                old.tier.rawValue >= new.tier.rawValue ? old : new
            }
            weeklyTiers = claims
        }
        visits.merge(other.visits) { $0 | $1 }
        purchases.merge(other.purchases, uniquingKeysWith: max)
        peak = max(peak, other.peak)

        // Two devices may have alternated daily check-ins. Rebuild the streak
        // from their union, carrying forward any shield already consumed.
        let previous = [attendance, other.attendance].compactMap { $0 }
        let newer: (Attendance, Attendance) -> Bool = {
            ($0.lastDay, $0.count) < ($1.lastDay, $1.count)
        }
        imported = [imported, other.imported].compactMap { $0 }.max(by: newer)
        var current = imported
        var shield: UInt64 = 0
        for day in visits.keys.sorted() where day > (current?.lastDay ?? 0) {
            guard visits[day, default: 0] & DayReceipt.visit != 0 else { continue }
            current = Attendance.visit(day, previous: current, shield: &shield)
            peak = max(peak, current?.count ?? 0)
            if let current, current.count >= 3 { threeDays = true }
        }
        protectedMonth = max(shield, protectedMonth, other.protectedMonth)
        attendance = (previous + [current].compactMap { $0 }).max(by: newer)
        if peak >= 7 { attendance?.earnedAurora = true }

    }
}

struct CollectionProgress: Codable, Equatable, Sendable {
    private(set) var day: UInt64
    private(set) var stars = 0
    private(set) var selected = BlockTheme.classic
    private(set) var trail = TrailStyle.classic
    private(set) var burst = BurstStyle.classic
    private(set) var field = FieldStyle.classic
    private(set) var counters: [MissionMetric: Int] = [:]
    private var journal = RewardJournal()
    private var arcadeCounts: [Int: Int]?

    var dailyCompletions: Int { completedMissions + (journal.arcadeClaims?[day]?.nonzeroBitCount ?? 0) }

    func arcadeCount(_ mission: ArcadeMission) -> Int {
        if (journal.arcadeClaims?[day] ?? 0) & mission.mask != 0 { return mission.target(day) }
        return min(max(0, arcadeCounts?[mission.id] ?? 0), mission.target(day) - 1)
    }

    @discardableResult
    mutating func recordArcade(_ mission: ArcadeMission, amount: Int, date: Date) -> Bool {
        refresh(date: date)
        let target = mission.target(day)
        let old = arcadeCount(mission)
        guard amount > 0, old < target, day == DailyChallenge(date: date).dayUTC else { return false }
        let next = min(target, old + min(amount, target))
        if arcadeCounts == nil { arcadeCounts = [:] }
        arcadeCounts?[mission.id] = next
        guard next == target else { return false }
        if journal.arcadeClaims == nil { journal.arcadeClaims = [:] }
        journal.arcadeClaims?[day, default: 0] |= mission.mask
        return true
    }


    init(date: Date) { day = DailyChallenge(date: date).dayUTC }

    var balance: Int { max(0, stars + journal.arcadeCoins - journal.purchases.values.reduce(0, +)) }
    var solvedPuzzles: Set<Int> { journal.puzzles ?? [] }
    mutating func solvePuzzle(_ index: Int) {
        guard Puzzle.levels.indices.contains(index), index == 0 || solvedPuzzles.contains(index - 1),
              !solvedPuzzles.contains(index) else { return }
        journal.puzzles = solvedPuzzles.union([index])
        stars += 1
    }
    var careerRewardStars: Int { journal.milestoneStars }
    func weeklyTier(for challenge: WeeklyChallenge) -> WeeklyTier? {
        journal.weeklyTiers?[challenge.weekUTC]?.tier
    }
    func weeklyGoldIsRepeat(for challenge: WeeklyChallenge) -> Bool {
        let event = challenge.event.rawValue
        if (journal.legacyWeekly ?? journal.weekly).contains(event) { return true }
        return (journal.weeklyTiers ?? [:]).contains { key, claim in
            key < challenge.weekUTC && claim.event == event && claim.tier == .gold
        }
    }
    var streak: Int { journal.attendance?.count ?? 0 }
    var bestStreak: Int { journal.peak }
    var hasShield: Bool { journal.protectedMonth < day / 100 }
    var canCollectStar: Bool { journal.visits[day, default: 0] & DayReceipt.pickup == 0 }
    var theme: BlockTheme { isUnlocked(selected) ? selected : .classic }
    var missions: [DailyMission] { DailyMission.list(day: day) }
    var completedMissions: Int { DayReceipt(bits: journal.visits[day, default: 0]).completed }
    var missionCount: Int { journal.visits.values.reduce(0) { $0 + DayReceipt(bits: $1).completed } }
    var completedMissionDays: Int {
        journal.visits.values.reduce(0) { $0 + (DayReceipt(bits: $1).completed == 3 ? 1 : 0) }
    }
    var ownedCount: Int { Cosmetic.all.filter { $0.gate != .earned(0) && owns($0) }.count }

    func isUnlocked(_ theme: BlockTheme) -> Bool { owns(.block(theme)) }
    func owns(_ item: Cosmetic) -> Bool {
        switch item.gate {
        case .earned(let required): stars >= required
        case .price: journal.purchases[item] != nil
        case .streak(let required): bestStreak >= required
        case .event(let index): journal.weekly.contains(index)
        }
    }

    @discardableResult
    mutating func awardWeekly(_ index: Int) -> Bool {
        guard Cosmetic.weeklyRewards.indices.contains(index) else { return false }
        guard journal.weekly.insert(index).inserted else { return false }
        if journal.legacyWeekly != nil { journal.legacyWeekly?.insert(index) }
        return true
    }

    @discardableResult
    mutating func awardCareer(level: Int) -> Int {
        let milestone = min(100, max(0, level)) / CareerSummary.rewardInterval * CareerSummary.rewardInterval
        guard milestone > (journal.careerLevel ?? 0) else { return 0 }
        let before = journal.milestoneStars
        journal.careerLevel = milestone
        let amount = journal.milestoneStars - before
        stars += amount
        return amount
    }

    /// Highest completed tier is a receipt per UTC week. Merging devices cannot
    /// double-pay a week; a gold unlock is permanent and later golds pay stars.
    @discardableResult
    mutating func awardWeekly(_ challenge: WeeklyChallenge, score: Int64, at date: Date) -> Bool {
        guard let reached = challenge.tier(score: score, at: date),
              reached.rawValue > (weeklyTier(for: challenge)?.rawValue ?? 0) else { return false }
        let before = journal.weeklyStars
        if journal.legacyWeekly == nil { journal.legacyWeekly = journal.weekly }
        var claims = journal.weeklyTiers ?? [:]
        claims[challenge.weekUTC] = RewardJournal.WeeklyClaim(event: challenge.event.rawValue, tier: reached)
        journal.weeklyTiers = claims
        if reached == .gold { journal.weekly.insert(challenge.event.rawValue) }
        stars += journal.weeklyStars - before
        return true
    }

    // Called for local or bounded deferred purchases, or inside the private
    // CloudKit compare-and-swap on the latest merged balance.
    @discardableResult
    mutating func purchase(_ item: Cosmetic) -> Bool {
        guard CosmeticCategory.allCases.contains(item.category) else { return false }
        guard case .price(let cost) = item.gate else { return false }
        if owns(item) { return true }
        guard balance >= cost else { return false }
        journal.purchases[item] = cost
        return true
    }

    @discardableResult
    mutating func equip(_ item: Cosmetic) -> Bool {
        guard owns(item) else { return false }
        switch item {
        case .block(let value): selected = value
        case .trail(let value): trail = value
        case .burst(let value): burst = value
        case .field(let value): field = value
        case .music, .sound: return false
        }
        return true
    }

    func wearing(_ category: CosmeticCategory) -> Cosmetic {
        switch category {
        case .blocks: .block(selected)
        case .trails: .trail(trail)
        case .bursts: .burst(burst)
        case .fields: .field(field)
        case .music: .music(.classic)
        case .sounds: .sound(.classic)
        }
    }

    @discardableResult
    mutating func select(_ theme: BlockTheme) -> Bool { equip(.block(theme)) }

    mutating func refresh(date: Date) {
        let today = DailyChallenge(date: date).dayUTC
        guard today > day else { return }
        day = today
        arcadeCounts = nil
        counters.removeAll(keepingCapacity: true)
    }

    @discardableResult
    mutating func checkIn(date: Date) -> Bool {
        refresh(date: date)
        guard DailyChallenge(date: date).dayUTC == day, day > (journal.attendance?.lastDay ?? 0) else { return false }
        let visit = Attendance.visit(day, previous: journal.attendance, shield: &journal.protectedMonth)
        journal.attendance = visit
        journal.peak = max(journal.peak, visit.count)
        stars += journal.credit(DayReceipt.visit, day: day)
        if !journal.threeDays && bestStreak >= 3 {
            journal.threeDays = true
            stars += 5
        }
        return true
    }

    @discardableResult
    mutating func collectStar(date: Date) -> Bool {
        refresh(date: date)
        guard canCollectStar, DailyChallenge(date: date).dayUTC == day else { return false }
        stars += journal.credit(DayReceipt.pickup, day: day)
        return true
    }

    func progress(for mission: DailyMission) -> Int {
        if let slot = missions.firstIndex(where: { $0.metric == mission.metric }),
           DayReceipt(bits: journal.visits[day, default: 0]).completed(slot) { return mission.target }
        return min(mission.target, max(0, counters[mission.metric, default: 0]))
    }

    @discardableResult
    mutating func record(_ event: MissionEvent, date: Date) -> Int {
        refresh(date: date)
        guard DailyChallenge(date: date).dayUTC == day, completedMissions < 3 else { return 0 }
        let initial = stars
        for (slot, mission) in missions.enumerated() {
            guard !DayReceipt(bits: journal.visits[day, default: 0]).completed(slot) else { continue }
            let old = min(mission.target, max(0, counters[mission.metric, default: 0]))
            if old >= mission.target {
                stars += journal.credit(DayReceipt.mission(slot), day: day)
                continue
            }
            let amount = min(mission.target, event.amount(for: mission.metric))
            let next = mission.metric == .peak ? max(old, amount) : min(mission.target, old + amount)
            guard next > old else { continue }
            counters[mission.metric] = next
            if next == mission.target { stars += journal.credit(DayReceipt.mission(slot), day: day) }
        }
        return stars - initial
    }

    // The equipment choices belong to this device. Counters use a conservative
    // maximum, never a sum, so replaying an identical snapshot is idempotent.
    mutating func merge(_ other: Self) {
        if other.day > day {
            day = other.day
            counters = other.counters
            arcadeCounts = other.arcadeCounts
        } else if other.day == day {
            counters.merge(other.counters, uniquingKeysWith: max)
            if let incoming = other.arcadeCounts {
                arcadeCounts = (arcadeCounts ?? [:]).merging(incoming, uniquingKeysWith: max)
            }
        }
        journal.merge(other.journal)
        stars = journal.total
        reconcileCalibratedMission()
    }

    // An unfinished peak-7 attempt with a recorded chain of six becomes a
    // completed peak-6 mission on upgrade. The slot receipt stays idempotent.
    private mutating func reconcileCalibratedMission() {
        guard day % 4 == 2 else { return }
        for (slot, mission) in missions.enumerated() where mission.metric == .peak &&
            counters[mission.metric, default: 0] >= mission.target &&
            !DayReceipt(bits: journal.visits[day, default: 0]).completed(slot) {
            stars += journal.credit(DayReceipt.mission(slot), day: day)
        }
    }

    // Changes between rewards are just three counters. Avoid repeatedly
    // serializing the full lifetime journal during a live round.
    struct Partial: Codable, Sendable {
        let day: UInt64
        let counters: [MissionMetric: Int]
    }

    var partial: Partial { Partial(day: day, counters: counters) }
    mutating func restorePartial(_ partial: Partial) {
        guard day == partial.day else { return }
        for mission in missions {
            let saved = partial.counters[mission.metric, default: 0]
            let migrated = day % 4 == 2 && mission.metric == .peak && saved == 6
            let amount = min(migrated ? mission.target : mission.target - 1, saved)
            if amount > progress(for: mission) { counters[mission.metric] = amount }
        }
        reconcileCalibratedMission()
    }

    private enum CodingKeys: String, CodingKey {
        case day, stars, selected, trail, burst, field, counters, journal, arcadeCounts
    }
    private struct Original: Decodable {
        let attendance: Attendance?
        let pickupDay: UInt64?
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        day = try values.decode(UInt64.self, forKey: .day)
        let saved = try values.decode(Int.self, forKey: .stars)
        guard (10_000_101...99_991_231).contains(day), saved >= 0 else {
            throw DecodingError.dataCorruptedError(forKey: .day, in: values, debugDescription: "Invalid collection")
        }
        selected = try values.decode(BlockTheme.self, forKey: .selected)
        let old = try values.decode([MissionMetric: Int].self, forKey: .counters)
        if values.contains(.journal) {
            journal = try values.decode(RewardJournal.self, forKey: .journal)
            arcadeCounts = try values.decodeIfPresent([Int: Int].self, forKey: .arcadeCounts)
            guard (journal.arcadeClaims ?? [:]).allSatisfy({ (10_000_101...day).contains($0.key) && (1...7).contains($0.value) }),
                  (arcadeCounts ?? [:]).allSatisfy({ ArcadeMission(rawValue: $0.key) != nil && (0...24).contains($0.value) }),
                  (0...1_000_000).contains(journal.legacyStars),
                  (journal.puzzles ?? []).allSatisfy({ Puzzle.levels.indices.contains($0) }),
                  journal.purchases.allSatisfy({ item, cost in
                      if case .price = item.gate { return (1...10_000).contains(cost) }
                      return false
                  }),
                  journal.visits.keys.allSatisfy({ (10_000_101...day).contains($0) }),
                  (0...100).contains(journal.careerLevel ?? 0),
                  (journal.careerLevel ?? 0).isMultiple(of: CareerSummary.rewardInterval),
                  journal.weekly.allSatisfy({ Cosmetic.weeklyRewards.indices.contains($0) }),
                  (journal.legacyWeekly ?? []).isSubset(of: journal.weekly),
                  (journal.weeklyTiers?.isEmpty != false || journal.legacyWeekly != nil),
                  journal.weekly == (journal.legacyWeekly ?? journal.weekly).union(
                      (journal.weeklyTiers ?? [:]).values.compactMap { $0.tier == .gold ? $0.event : nil }),
                  (journal.weeklyTiers ?? [:]).allSatisfy({ key, claim in
                      WeeklyChallenge.from(weekUTC: key)?.event.rawValue == claim.event &&
                          (claim.tier != .gold || journal.weekly.contains(claim.event))
                  }),
                  journal.total == saved else {
                throw DecodingError.dataCorruptedError(forKey: .journal, in: values, debugDescription: "Invalid rewards")
            }
            trail = try values.decode(TrailStyle.self, forKey: .trail)
            burst = try values.decode(BurstStyle.self, forKey: .burst)
            field = try values.decode(FieldStyle.self, forKey: .field)
            for mission in missions {
                if let value = old[mission.metric] { counters[mission.metric] = min(mission.target, max(0, value)) }
            }
        } else {
            guard saved <= 1_000_000 else {
                throw DecodingError.dataCorruptedError(forKey: .stars, in: values, debugDescription: "Invalid v1 stars")
            }
            let original = try Original(from: decoder)
            let visit = original.attendance
            journal.imported = visit
            journal.attendance = visit
            journal.peak = max(visit?.count ?? 0, visit?.earnedAurora == true || selected == .aurora ? 7 : 0)
            var mask: UInt8 = 0
            if visit?.lastDay == day { mask |= DayReceipt.visit }
            if original.pickupDay == day { mask |= DayReceipt.pickup }
            let prior = DailyMission.original(day: day)
            for (slot, mission) in missions.enumerated() {
                let previous = prior[slot]
                let amount = min(previous.target, max(0, old[previous.metric, default: 0]))
                if amount == previous.target {
                    mask |= DayReceipt.legacy(slot)
                    counters[mission.metric] = mission.target
                } else if amount > 0 && mission.target > 1 {
                    let equivalent = previous.metric == mission.metric ? amount : amount * mission.target / previous.target
                    counters[mission.metric] = min(mission.target - 1, max(1, equivalent))
                }
            }
            // Remove known current-day payouts from the imported base before
            // adding them to the common journal. Never debit old stars twice.
            if mask != 0 { journal.visits[day] = mask }
            journal.legacyStars = max(0, saved - DayReceipt(bits: mask).stars)
        }
        stars = journal.total
        reconcileCalibratedMission()
        journal.purchases = journal.purchases.filter { CosmeticCategory.allCases.contains($0.key.category) }
        if !isUnlocked(selected) { selected = .classic }
        if !owns(.trail(trail)) { trail = .classic }
        if !owns(.burst(burst)) { burst = .classic }
        if !owns(.field(field)) { field = .classic }
    }

    static func decode(_ data: Data?, date: Date) -> Self {
        guard let data, var decoded = try? JSONDecoder().decode(Self.self, from: data) else { return Self(date: date) }
        decoded.refresh(date: date)
        return decoded
    }
}
