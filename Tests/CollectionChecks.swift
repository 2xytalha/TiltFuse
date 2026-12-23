import Foundation

enum CollectionChecks {
    private static let start = Date(timeIntervalSince1970: 1_798_761_600) // Jan 1, 2027 UTC
    private static func date(_ day: Int) -> Date { start.addingTimeInterval(Double(day) * 86_400) }

    private static func finish(_ progress: inout CollectionProgress, on date: Date) {
        for mode in [GameMode.endless, .blitz, .daily] {
            let event = MissionEvent.resolution(sizes: [3, 4, 5], extra: 7, chain: 7, mode: mode)
            for _ in 0..<12 { progress.record(event, date: date) }
        }
        progress.record(.finished, date: date)
        precondition(progress.missions.allSatisfy { progress.progress(for: $0) == $0.target })
    }

    static func run() {
        var progress = CollectionProgress(date: start)
        precondition(progress.theme == .classic && progress.stars == 0 && progress.balance == 0)
        precondition(!progress.select(.neon) && !progress.select(.satin))
        precondition(BlockTheme.allCases.compactMap(\.starsRequired) == [0, 2, 5, 9, 15])
        precondition(progress.missions.map(\.reward) == [1, 2, 3])
        precondition(Set(progress.missions.map(\.metric)).count == 3)
        precondition(DailyMission.list(day: progress.day) == progress.missions)

        let match = MissionEvent.resolution(sizes: [3, 4, 5], extra: 7, chain: 2)
        precondition(match.matches == 3 && match.blocks == 19 && match.specials == 1 && match.combos == 1)
        precondition(match.crosses == 1 && match.clears == 1 && match.peak == 2)
        precondition(match.amount(for: .blitzCombos) == 0 && match.amount(for: .endlessBlocks) == 19)
        let invalid = MissionEvent.resolution(sizes: [0, 2], extra: 1_000, chain: 9)
        precondition(invalid.matches == 0 && invalid.blocks == 0 && invalid.specials == 0 && invalid.combos == 0)
        precondition(progress.record(invalid, date: start) == 0 && progress.counters.isEmpty)
        for i in 0..<12 {
            let now = date(i)
            let prior = progress.stars
            precondition(progress.checkIn(date: now))
            precondition(!progress.checkIn(date: now) && !progress.checkIn(date: date(i - 1)))
            if let combo = progress.missions.first(where: { $0.metric == .peak }) {
                for _ in 0..<10 { progress.record(match, date: now) }
                precondition(progress.progress(for: combo) == 2)
            }
            finish(&progress, on: now)
            finish(&progress, on: now)
            precondition(progress.stars == prior + 8 + (i == 2 ? 5 : 0))
            precondition(progress.missionCount == (i + 1) * 3 && progress.completedMissionDays == i + 1)
            precondition(progress.collectStar(date: now) && !progress.collectStar(date: now))
            precondition(progress.record(match, date: date(i - 1)) == 0)
            let data = try! JSONEncoder().encode(progress)
            precondition(CollectionProgress.decode(data, date: now) == progress)
        }
        precondition(progress.select(.aurora))
        let next = CollectionProgress.decode(try! JSONEncoder().encode(progress), date: date(12))
        precondition(next.counters.isEmpty && next.theme == .aurora && next.stars == progress.stars)
        precondition(next.day == DailyChallenge(date: date(12)).dayUTC)
        precondition(CollectionProgress.decode(Data("bad".utf8), date: start).theme == .classic)
        print("PASS three mission tiers, mode filters, best combo, eight daily stars, bonus pickup, UTC rollover")
        migration()
        streaks()
        purchases()
        cloud()
        languages()
    }

    private static func migration() {
        // Genuine v1 fields, with the non-string-keyed dictionary's alternating array representation.
        let raw = Data("""
        {"day":20270101,"stars":22,"selected":"aurora","pickupDay":20270101,
         "attendance":{"lastDay":20270101,"count":2,"earnedAurora":true},"counters":["rounds",2]}
        """.utf8)
        var old = CollectionProgress.decode(raw, date: start)
        precondition(old.stars == 22 && old.balance == 22 && old.theme == .aurora && old.isUnlocked(.jelly))
        precondition(old.streak == 2 && !old.checkIn(date: start) && !old.collectStar(date: start))
        precondition(old.completedMissions == 1)
        precondition(old.record(.finished, date: date(-1)) == 0)
        let migrated = CollectionProgress.decode(try! JSONEncoder().encode(old), date: start)
        old.merge(migrated)
        precondition(old == migrated)
        precondition(old.purchase(.trail(.rainbow)) && old.balance == 2)
        precondition(old.select(.jelly) && old.isUnlocked(.aurora))
        let original = Data(#"{"day":20270101,"stars":5,"selected":"crystal","counters":[]}"#.utf8)
        var early = CollectionProgress.decode(original, date: start)
        precondition(early.theme == .crystal && early.stars == 5 && early.checkIn(date: start))
        precondition(early.streak == 1 && early.stars == 6)
        let partial = CollectionProgress.Partial(day: early.day, counters: [early.missions[1].metric: Int.max])
        early.restorePartial(partial)
        precondition(early.progress(for: early.missions[1]) == early.missions[1].target - 1)
        early.refresh(date: date(1))
        early.restorePartial(partial)
        precondition(early.counters.isEmpty)
        print("PASS v1 migration, prior payouts, pre-streak saves, partial mission checkpoint, permanent unlocks")
    }

    private static func streaks() {
        var visits = CollectionProgress(date: date(-1))
        precondition(visits.checkIn(date: date(-1)))
        precondition(visits.checkIn(date: start) && visits.streak == 2)
        precondition(visits.checkIn(date: date(2)) && visits.streak == 3 && visits.stars == 8)
        precondition(!visits.hasShield)
        precondition(visits.checkIn(date: date(4)) && visits.streak == 1)
        for i in 5...103 { visits.checkIn(date: date(i)) }
        precondition(visits.streak == 100 && visits.stars == 108)
        precondition(visits.owns(.block(.aurora)) && visits.owns(.trail(.borealis)))
        precondition(visits.owns(.block(.opal)) && visits.owns(.burst(.lotus)))
        let legendary = Cosmetic.all.filter { $0.gate == .streak(100) }
        precondition(legendary.count == 4 && legendary.allSatisfy { visits.owns($0) })
        precondition(visits.hasShield && visits.checkIn(date: date(105)) && visits.streak == 101)
        precondition(visits.checkIn(date: date(110)) && visits.streak == 1 && visits.bestStreak == 101)
        precondition(legendary.allSatisfy { visits.owns($0) })
        precondition(!visits.checkIn(date: start) && visits.record(.finished, date: start) == 0)
        print("PASS streak milestones through 100, one-time rewards, monthly protection, clock rewind and year boundary")
    }

    private static func purchases() {
        let paid = Cosmetic.all.filter { if case .price = $0.gate { return true }; return false }
        precondition(paid.count == 12 && Set(Cosmetic.all).count == Cosmetic.all.count)
        var wallet = CollectionProgress(date: start)
        precondition(!wallet.purchase(.block(.obsidian)) && !wallet.equip(.trail(.rainbow)))
        for i in 0..<110 { wallet.checkIn(date: date(i)); finish(&wallet, on: date(i)) }
        for item in paid {
            guard case .price(let cost) = item.gate else { preconditionFailure() }
            let before = wallet.balance, lifetime = wallet.stars
            precondition(wallet.purchase(item) && wallet.purchase(item))
            precondition(wallet.equip(item) && wallet.wearing(item.category) == item)
            precondition(wallet.balance == before - cost && wallet.stars == lifetime && wallet.isUnlocked(.jelly))
        }
        precondition(!wallet.awardWeekly(-1) && !wallet.awardWeekly(6))
        for i in 0..<6 {
            let item = Cosmetic.weekly(i)
            precondition(item.gate == .event(i) && !wallet.owns(item))
            precondition(wallet.awardWeekly(i) && !wallet.awardWeekly(i) && wallet.equip(item))
        }
        precondition(wallet.ownedCount == Cosmetic.all.count - 4)
        precondition(CollectionProgress.decode(try! JSONEncoder().encode(wallet), date: start) == wallet)
        print("PASS catalog, equipment, immutable receipts, six weekly rewards, lifetime and spendable balances")
    }

    private static func cloud() {
        var left = CollectionProgress(date: start)
        var right = left
        for offset in [0, 2, 4] { left.checkIn(date: date(offset)); finish(&left, on: date(offset)) }
        for offset in [1, 2, 3] { right.checkIn(date: date(offset)); finish(&right, on: date(offset)) }
        precondition(left.purchase(.trail(.rainbow)) && right.purchase(.trail(.rainbow)))
        precondition(left.equip(.trail(.rainbow)))
        right.awardWeekly(2)
        let previous = left
        left.merge(right)
        right.merge(previous)
        precondition(left.streak == 5 && right.streak == 5 && left.stars == 45 && right.stars == 45)
        precondition(left.trail == .rainbow && right.trail == .classic)
        precondition(left.balance == 25 && right.balance == 25 && left.owns(.trail(.pulse)))
        let joined = left
        left.merge(right)
        precondition(joined == left)
        precondition(left.purchase(.field(.ocean)) && left.balance == 5)
        right.merge(left)
        precondition(!right.purchase(.burst(.confetti)) && right.balance == 5)
        print("PASS merged UTC reward receipts, cross-device visits, purchase replay and stale balance rejection")
    }

    private static func languages() {
        for language in GameLanguage.allCases {
            precondition(CollectionCopy.allCases.allSatisfy { !$0.text(language).isEmpty })
            precondition(Cosmetic.all.allSatisfy { !$0.name(language).isEmpty })
            precondition(CosmeticCategory.allCases.allSatisfy { !$0.name(language).isEmpty })
            for i in 0..<12 {
                let missions = DailyMission.list(day: UInt64(20_270_101 + i))
                precondition(missions.allSatisfy { !$0.title(language).isEmpty })
            }
        }
        print("PASS all seven languages for collection, cosmetics and missions")
    }
}
