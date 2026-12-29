import Foundation

enum WeeklyChecks {
    static func run() {
        let monday = Date(timeIntervalSince1970: 1_797_811_200)
        let first = WeeklyChallenge(date: monday)
        precondition(first.start == monday && first.weekUTC == 20_261_221 && first.event == .zeroGravity)
        precondition(first.secondsRemaining(at: monday) == 604_800)
        let lastInstant = first.end.addingTimeInterval(-0.01)
        precondition(WeeklyChallenge(date: lastInstant) == first && first.secondsRemaining(at: lastInstant) == 1)
        precondition(!first.isCurrent(at: first.end) && first.secondsRemaining(at: first.end) == 0)
        precondition(WeeklyChallenge(date: monday.addingTimeInterval(-1)).event == .bombFestival)
        let second = WeeklyChallenge(date: first.end)
        precondition(second.weekUTC == 20_261_228 && second.start == first.end)
        precondition(WeeklyChallenge(date: second.start.addingTimeInterval(5 * 86_400)) == second)
        precondition(WeeklyChallenge(date: second.end).weekUTC == 20_270_104)
        precondition(WeeklyChallenge(date: Date(timeIntervalSince1970: 1_709_164_800)).weekUTC == 20_240_226)
        precondition(WeeklyChallenge(date: Date(timeIntervalSince1970: 1_773_014_399)).weekUTC == 20_260_302)
        precondition(WeeklyChallenge(date: Date(timeIntervalSince1970: 1_773_014_400)).weekUTC == 20_260_309)
        precondition(WeeklyChallenge.roundSeconds == BlitzRound.duration)
        precondition(GameMode.weekly.usesOverflow && GameMode.weekly.timed && !GameMode.primary.contains(.weekly))
        verifyRecords(first, second)
        verifyRotation(monday)
        verifyTierReceipts(monday)
        verifyMechanics()
        for language in GameLanguage.allCases {
            for key in WeeklyCopy.allCases { precondition(!key.text(language).isEmpty) }
            let titles = Set(WeeklyEvent.allCases.map { $0.title(in: language) })
            let rules = Set(WeeklyEvent.allCases.map { $0.rules(in: language) })
            let compact = Set(WeeklyEvent.allCases.map { $0.compactTitle(in: language) })
            precondition(titles.count == 6 && rules.count == 6 && compact.count == 6)
        }
        print("PASS Monday UTC, DST and year boundaries, weekly records, six rules, expired and duplicate rewards")
    }

    private static func verifyRecords(_ first: WeeklyChallenge, _ second: WeeklyChallenge) {
        let name = "weekly-tests-" + UUID().uuidString
        guard let defaults = UserDefaults(suiteName: name) else { preconditionFailure("test defaults") }
        defer { defaults.removePersistentDomain(forName: name) }
        let original = ModeRecord(.weekly, week: first)
        let next = ModeRecord(.weekly, week: second)
        precondition(original.submit(12_345, in: defaults))
        precondition(!original.submit(12_344, in: defaults))
        precondition(next.best(in: defaults) == 0)
        precondition(next.submit(700, in: defaults))
        precondition(original.best(in: defaults) == 12_345 && next.best(in: defaults) == 700)
        precondition(ModeRecord(.blitz).best(in: defaults) == 0)
    }

    private static func verifyRotation(_ monday: Date) {
        var collection = CollectionProgress(date: monday)
        var keys: Set<String> = []
        for n in 0..<24 {
            let date = monday.addingTimeInterval(Double(n) * WeeklyChallenge.duration)
            let week = WeeklyChallenge(date: date)
            let event = week.event
            precondition(event.rawValue == n % 6 && keys.insert(week.recordKey).inserted)
            if [6,9,10].contains(n % 12) {
                precondition(week.remix != nil && !week.ranked)
                precondition(LeaderboardRules.occurrence(for: .weekly, at: date) == nil)
                precondition(week.tripleBlast == (n % 12 == 6))
                precondition(week.scoringEvent.comboWindow == (n % 12 == 9 ? 4 : 2.5))
                precondition(week.tier(score: week.target * 3 / 5, at: date) == .bronze)
                precondition(week.tier(score: week.target * 4 / 5, at: date) == .silver)
            } else { precondition(week.remix == nil) }
            precondition(!week.qualifies(score: week.target - 1, at: date))
            precondition(week.qualifies(score: week.target, at: date))
            precondition(!week.qualifies(score: .max, at: week.end))
            precondition(!week.qualifies(score: .max, at: date.addingTimeInterval(-1)))
            let granted = collection.awardWeekly(event.rawValue)
            precondition(granted == (n < 6))
            precondition(collection.owns(Cosmetic.weekly(event.rawValue)))
            precondition(!collection.awardWeekly(event.rawValue))
        }
        precondition(!collection.awardWeekly(-1) && !collection.awardWeekly(6))
        precondition(collection.balance == 0 && collection.stars == 0)
    }

    private static func verifyTierReceipts(_ preview: Date) {
        let first = WeeklyChallenge(date: preview)
        let officialDate = first.end
        let official = WeeklyChallenge(date: officialDate)
        precondition(!first.ranked && official.ranked && official.start == WeeklyChallenge.firstRankedStart)
        precondition(official.weekUTC == 20_261_228 && official.event == .rainbowRush)
        precondition(WeeklyChallenge.from(weekUTC: official.weekUTC) == official)
        precondition(WeeklyChallenge.from(weekUTC: 20_261_229) == nil)
        precondition(WeeklyChallenge.from(weekUTC: 20_261_232) == nil)
        let bronze = WeeklyTier.bronze.target(for: official.event)
        let silver = WeeklyTier.silver.target(for: official.event)
        let gold = official.event.target
        precondition(official.tier(score: bronze - 1, at: officialDate) == nil)
        precondition(official.tier(score: bronze, at: officialDate) == .bronze)
        precondition(official.tier(score: silver, at: officialDate) == .silver)
        precondition(official.tier(score: gold, at: officialDate) == .gold)
        precondition(official.tier(score: gold, at: official.end) == nil)
        var left = CollectionProgress(date: officialDate)
        var right = left
        precondition(left.awardWeekly(official, score: bronze, at: officialDate) && left.stars == 1)
        precondition(!left.awardWeekly(official, score: bronze, at: officialDate))
        precondition(left.awardWeekly(official, score: silver, at: officialDate) && left.stars == 3)
        precondition(right.awardWeekly(official, score: gold, at: officialDate) && right.stars == 3)
        left.merge(right)
        precondition(left.stars == 3 && left.weeklyTier(for: official) == .gold)
        precondition(left.owns(Cosmetic.weekly(official.event.rawValue)))
        precondition(!left.weeklyGoldIsRepeat(for: official))
        let same = left
        left.merge(right)
        precondition(left == same)
        precondition(!left.awardWeekly(official, score: gold, at: officialDate))
        let repeatDate = officialDate.addingTimeInterval(6 * WeeklyChallenge.duration)
        let repeatWeek = WeeklyChallenge(date: repeatDate)
        precondition(repeatWeek.event == official.event)
        precondition(left.awardWeekly(repeatWeek, score: gold, at: repeatDate))
        precondition(left.stars == 11 && left.weeklyGoldIsRepeat(for: repeatWeek))
        precondition(!left.awardWeekly(repeatWeek, score: gold, at: repeatDate))
        // Two devices may win the same cosmetic in different weeks without sync.
        var independent = CollectionProgress(date: repeatDate)
        precondition(independent.awardWeekly(repeatWeek, score: gold, at: repeatDate))
        independent.merge(right)
        precondition(independent.stars == 11)
        // Legacy entitlement: the very first tiered gold gives the repeat bonus.
        var legacy = CollectionProgress(date: officialDate)
        precondition(legacy.awardWeekly(official.event.rawValue))
        precondition(legacy.awardWeekly(official, score: gold, at: officialDate))
        precondition(legacy.stars == 8 && legacy.weeklyGoldIsRepeat(for: official))
        let encoded = try! JSONEncoder().encode(left)
        precondition((try! JSONDecoder().decode(CollectionProgress.self, from: encoded)) == left)
        print("PASS Bronze/Silver/Gold milestones, repeat rewards, preview, independent devices and save round-trip")
    }

    private static func verifyMechanics() {
        let down = PlayVector(x: 1, y: -9)
        for event in WeeklyEvent.allCases {
            precondition(Set(event.palette).count == (event == .rainbowRush ? 6 : 4))
            precondition(event.gravity(down, elapsed: 8.99) == down)
            precondition(event.gravity(down, elapsed: 9) == (event == .zeroGravity ? .zero : down))
            precondition(event.gravity(down, elapsed: 12) == down)
            precondition(event.gravity(down, elapsed: 119.99) == (event == .zeroGravity ? .zero : down))
            precondition(event.gravity(down, elapsed: 120) == down)
            precondition(event.immediateOverflow == (event == .oneLife))
            precondition(event.tripleBlast == (event == .bombFestival))
            precondition(FlyByBonus.available(in: .weekly, profile: event.profile(at: 60)).isEmpty)
            precondition(FlyByBonus.interval(in: .weekly, profile: event.profile(at: 0)) == nil)
            var scoring = RoundScoring(mode: .weekly, event: event)
            scoring.resolve(sizes: [3], at: 0, frenzy: true)
            scoring.resolve(sizes: [3], at: 3.5)
            precondition(scoring.multiplier == (event == .comboMadness ? 2 : 1))
            precondition(scoring.score == (event == .comboMadness ? 900 : 600))
            scoring.expire(at: 7.5)
            precondition(scoring.multiplier == 1)
        }
        precondition(WeeklyEvent.speedStorm.profile(at: 60) == DifficultyProfile.blitz(elapsed: 120))
        precondition(WeeklyEvent.speedStorm.profile(at: 0).spawnInterval < DifficultyProfile.blitz(elapsed: 0).spawnInterval)
        precondition(WeeklyEvent.rainbowRush.profile(at: 90).spawnInterval > DifficultyProfile.blitz(elapsed: 90).spawnInterval)
        var standard = RoundScoring(mode: .endless, event: .comboMadness)
        standard.resolve(sizes: [3], at: 0)
        standard.resolve(sizes: [3], at: 3.5)
        precondition(standard.multiplier == 1)
    }
}
