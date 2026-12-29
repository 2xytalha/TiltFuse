import Foundation

enum CareerChecks {
    static func run() {
        let ids = CareerBadge.allCases.map(\.id)
        precondition(ids.count == 31 && Set(ids).count == ids.count)
        let ranks: [(Int, CareerTitle)] = [(1, .rookie), (9, .rookie), (10, .matcher), (24, .matcher),
                                           (25, .challenger), (49, .challenger), (50, .expert),
                                           (74, .expert), (75, .master), (99, .master), (100, .rushLegend)]
        for (level, title) in ranks {
            precondition(CareerTitle.at(level: level) == title)
            let threshold = CareerSummary.threshold(level)
            precondition(CareerSummary.level(for: threshold) == level)
            if level > 1 { precondition(CareerSummary.level(for: threshold - 1) == level - 1) }
        }
        precondition(CareerSummary.level(for: Int.max) == 100)
        precondition(GameLanguage.tr.streakLength(0) == "0 gün")
        precondition(GameLanguage.en.streakLength(1) == "1 day")
        precondition(GameLanguage.en.streakLength(7) == "7 days")
        for language in GameLanguage.allCases {
            for badge in CareerBadge.allCases {
                precondition(!badge.name(language).isEmpty && !badge.detail(language).isEmpty)
                precondition(!badge.symbol.isEmpty && badge.goal > 0)
            }
            for title in CareerTitle.allCases { precondition(!title.text(language).isEmpty) }
            for item in CareerCopy.allCases { precondition(!item.text(language).isEmpty) }
        }
        checkAwards()
        checkDaily()
        checkCatalog()
        print("PASS career tiers, XP, checkpoint receipts, 31 achievements, cloud merges, daily streaks and invites")
    }

    private static func checkAwards() {
        var a = CareerProgress()
        var run = a.begin(installation: "phone", mode: .endless)
        run.record(.resolution(sizes: [3, 4, 5], extra: 2, chain: 4))
        let saved = try! JSONEncoder().encode(run)
        let restored = try! JSONDecoder().decode(CareerRound.self, from: saved)
        precondition(run == restored)
        precondition(!a.finish(run, mode: .endless, score: 0, combo: 4, seconds: 5, level: 2,
                               personalBest: false, daily: nil))
        precondition(a.summary.xp == 0 && a.summary.completedRounds == 0)
        precondition(a.finish(restored, mode: .endless, score: 30_000, combo: 4, seconds: 5, level: 2,
                              personalBest: true, daily: nil))
        precondition(a.summary.earned == Set([CareerBadge.firstRush, .chainReaction, .blastOff, .cleanSweep].map(\.id)))
        precondition(a.summary.xp == 25 + 14 + 4 + 10 + 40 + 4 * 50)
        precondition(a.summary.completedRounds == 1)
        let once = a
        precondition(!a.finish(run, mode: .endless, score: 90_000, combo: 8, seconds: 800, level: 55,
                               personalBest: true, daily: nil))
        precondition(a == once)
        var projected = CareerCollection()
        projected.missions = 3
        a.track(projected)
        a.track(projected)
        precondition(a.summary.xp == once.summary.xp + 90)

        var b = once
        let blitz = b.begin(installation: "tablet", mode: .blitz)
        precondition(b.finish(blitz, mode: .blitz, score: 40_000, combo: 2, seconds: 140, level: 1,
                              personalBest: false, daily: nil))
        b.track(projected)
        b.restoreAchievements([CareerBadge.collector.id: 10_000, CareerBadge.regular.id: 2375, "unrelated": 10_000])
        let c = a
        a.merge(b)
        b.merge(c)
        precondition(a == b && a.summary.completedRounds == 2)
        a.merge(b)
        a.restoreAchievements([CareerBadge.collector.id: 10_000, CareerBadge.regular.id: 1120])
        precondition(a == b)
        precondition(a.summary.xp == c.summary.xp + 25 + 3 * 50)
        precondition(a.summary.basisPoints(.collector) == 10_000 && a.summary.basisPoints(.regular) == 2375)
        precondition(a.summary.basisPoints(.extraTime) == 10_000 && a.summary.basisPoints(.speedDemon) == 10_000)
        let data = try! JSONEncoder().encode(a)
        let roundTrip = try! JSONDecoder().decode(CareerProgress.self, from: data)
        precondition(roundTrip == a)
        projected.missions = 4000
        a.track(projected)
        precondition(a.summary.title == .rushLegend && a.summary.earned.contains(CareerBadge.rushLegend.id))
        precondition(a.summary.fraction == 1)
        precondition(a.summary.milestoneStars == 20)
        precondition(a.summary.activeFrame == 100)
        precondition(a.summary.unlockedFrames == [25, 50, 75, 100])
        precondition(a.summary.nextRewardLevel == nil)
        let initial = CareerProgress().summary
        precondition(initial.activeFrame == nil && initial.nextRewardLevel == 5 && initial.milestoneStars == 0)
    }

    private static func checkDaily() {
        let start = Date(timeIntervalSince1970: 1_798_675_200)
        var phone = CareerProgress(), tablet = CareerProgress()
        for day in 0..<7 {
            let date = start.addingTimeInterval(Double(day) * 86_400)
            let challenge = DailyChallenge(date: date)
            let url = DailyInvite.link(for: challenge)
            precondition(DailyInvite.accepts(url, now: date))
            let https = URL(string: "https://example.com/daily/v\(DailyChallenge.rulesVersion)/\(challenge.dayUTC)")!
            precondition(!DailyInvite.accepts(https, now: date))
            precondition(DailyInvite.accepts(https, now: date, associatedDomain: "example.com"))
            precondition(!DailyInvite.accepts(https, now: date, associatedDomain: "example.org"))
            precondition(!DailyInvite.accepts(URL(string: https.absoluteString + "?score=1")!, now: date, associatedDomain: "example.com"))
            precondition(!DailyInvite.accepts(url, now: date.addingTimeInterval(86_400)))
            precondition(!DailyInvite.accepts(URL(string: url.absoluteString + "?score=999")!, now: date))
            let result = DailyResult(challenge: challenge, score: 200, bestCombo: 1, drops: 100, outcome: .complete)
            if day.isMultiple(of: 2) {
                let session = phone.begin(installation: "one", mode: .daily)
                phone.finish(session, mode: .daily, score: 200, combo: 1, seconds: 133, level: 1,
                             personalBest: true, daily: result)
            } else {
                let session = tablet.begin(installation: "two", mode: .daily)
                tablet.finish(session, mode: .daily, score: 200, combo: 1, seconds: 133, level: 1,
                              personalBest: true, daily: result)
            }
        }
        phone.merge(tablet)
        let last = start.addingTimeInterval(6 * 86_400)
        precondition(phone.dailyStreak(at: last) == 7)
        precondition(phone.dailyStreak(at: last.addingTimeInterval(86_400)) == 7)
        precondition(phone.dailyStreak(at: last.addingTimeInterval(2 * 86_400)) == 0)
        precondition(phone.summary.earned.contains(CareerBadge.dedicated.id))
        let again = DailyResult(challenge: DailyChallenge(date: last), score: 500, bestCombo: 2,
                                drops: 100, outcome: .complete)
        let repeatRun = phone.begin(installation: "one", mode: .daily)
        phone.finish(repeatRun, mode: .daily, score: 500, combo: 2, seconds: 140, level: 1,
                     personalBest: true, daily: again)
        precondition(phone.dailyStreak(at: last) == 7)
        let overflow = DailyResult(challenge: DailyChallenge(date: last.addingTimeInterval(86_400)),
                                   score: 100, bestCombo: 1, drops: 80, outcome: .overflow)
        let loss = phone.begin(installation: "one", mode: .daily)
        phone.finish(loss, mode: .daily, score: 100, combo: 1, seconds: 110, level: 1,
                     personalBest: false, daily: overflow)
        precondition(phone.dailyStreak(at: last.addingTimeInterval(86_400)) == 7)
    }

    private static func checkCatalog() {
        struct Text: Decodable {
            let name: String
            let beforeEarnedDescription: String
            let afterEarnedDescription: String
        }
        struct Record: Decodable {
            let id: String
            let points: Int
            let hidden: Bool
            let repeatable: Bool
            let localizations: [String: Text]
        }
        struct Weekly: Decodable { let id: String, durationSeconds: Int, recurrenceSeconds: Int }
        struct Catalog: Decodable { let weekly: Weekly, achievements: [Record] }
        let raw = try! Data(contentsOf: URL(fileURLWithPath: "docs/gamecenter-1.3.json"))
        let catalog = try! JSONDecoder().decode(Catalog.self, from: raw)
        precondition(catalog.weekly.id == GameMode.weekly.leaderboardID)
        precondition(catalog.weekly.durationSeconds == 604_800 && catalog.weekly.recurrenceSeconds == 604_800)
        precondition(catalog.achievements.count == 31 && catalog.achievements.reduce(0) { $0 + $1.points } <= 1000)
        for (item, badge) in zip(catalog.achievements, CareerBadge.allCases) {
            precondition(item.id == badge.id && !item.repeatable && !item.hidden && (1...100).contains(item.points))
            precondition(item.localizations.count == 7)
            for (locale, copy) in item.localizations {
                let language = GameLanguage.preferred([locale])
                precondition(copy.name == badge.name(language) && copy.beforeEarnedDescription == badge.detail(language))
                precondition(!copy.afterEarnedDescription.isEmpty)
            }
        }
    }
}
