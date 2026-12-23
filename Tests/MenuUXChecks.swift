import Foundation

enum MenuUXChecks {
    static func run() {
        checkBadges()
    }

    private static func checkBadges() {
        let day = Date(timeIntervalSince1970: 1_797_897_600) // Monday 2026-12-21 00:00 UTC
        let nextWeek = day.addingTimeInterval(WeeklyChallenge.duration)
        var progress = CollectionProgress(date: day)
        var career = CareerProgress()
        var record = MenuBadgeRecord()

        record.bootstrapIfNeeded(collection: progress, career: career.summary)
        let initial = record.badges(collection: progress, career: career.summary, now: day)
        precondition(!initial.missions && !initial.collection && !initial.career && initial.weekly)

        // Visiting weekly clears the dot for the rest of the week and re-arms next Monday.
        record.markWeeklySeen(now: day)
        precondition(!record.badges(collection: progress, career: career.summary, now: day).weekly)
        precondition(record.badges(collection: progress, career: career.summary, now: nextWeek).weekly)

        // Completing a daily mission shows the missions badge until Missions is opened.
        let event = MissionEvent(matches: 100, blocks: 500, specials: 50, combos: 50, rounds: 5,
                                 crosses: 50, clears: 10, peak: 10, mode: .endless)
        let earned = progress.record(event, date: day)
        precondition(earned > 0 && progress.completedMissions > 0)
        precondition(record.badges(collection: progress, career: career.summary, now: day).missions)
        record.markMissionsSeen(collection: progress)
        precondition(!record.badges(collection: progress, career: career.summary, now: day).missions)

        // Reaching 20 spendable stars makes a 20-star cosmetic affordable -> collection badge.
        let legacy20 = Data(#"{"day":20261221,"stars":20,"selected":"classic","counters":[]}"#.utf8)
        let wallet20 = CollectionProgress.decode(legacy20, date: day)
        precondition(record.badges(collection: wallet20, career: career.summary, now: day).collection)
        record.markCollectionSeen(collection: wallet20)
        // Must not nag again for the same already-seen 20-star cosmetics.
        precondition(!record.badges(collection: wallet20, career: career.summary, now: day).collection)

        // Reaching 35 spendable stars makes a new tier affordable -> collection badge returns once.
        let legacy35 = Data(#"{"day":20261221,"stars":35,"selected":"classic","counters":[]}"#.utf8)
        let wallet35 = CollectionProgress.decode(legacy35, date: day)
        precondition(record.badges(collection: wallet35, career: career.summary, now: day).collection)
        record.markCollectionSeen(collection: wallet35)
        precondition(!record.badges(collection: wallet35, career: career.summary, now: day).collection)

        // Earning a new achievement triggers the career dot until Career is opened.
        let run = career.begin(installation: "badge-test", mode: .endless)
        _ = career.finish(run, mode: .endless, score: 1_000, combo: 1, seconds: 30, level: 1,
                          personalBest: true, daily: nil)
        precondition(!career.summary.earned.isEmpty)
        precondition(record.badges(collection: wallet35, career: career.summary, now: day).career)
        record.markCareerSeen(career: career.summary)
        precondition(!record.badges(collection: wallet35, career: career.summary, now: day).career)

        // Upgrading an existing player seeds prior achievements so stale badges do not flash.
        var upgraded = MenuBadgeRecord()
        upgraded.bootstrapIfNeeded(collection: wallet35, career: career.summary)
        precondition(!upgraded.badges(collection: wallet35, career: career.summary, now: day).career)

        print("PASS menu notification badges, clearing, non-nagging and upgrade seeding")
    }
}
