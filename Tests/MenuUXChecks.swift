import Foundation

enum MenuUXChecks {
    static func run() {
        checkBadges()
        checkProgressiveUnlocks()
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

    private static func checkProgressiveUnlocks() {
        let day = Date(timeIntervalSince1970: 1_797_897_600)
        var fresh = CollectionProgress(date: day)

        // Brand-new player starts with Collection, Career and Weekly locked.
        var record = MenuUnlockRecord()
        record.bootstrapIfNeeded(existingPlayer: false, completedRounds: 0, collection: fresh)
        precondition(!record.isUnlocked(.collection) && !record.isUnlocked(.career) && !record.isUnlocked(.weekly))
        precondition(record.pendingAnnouncements.isEmpty)

        // Completing 1 or 2 rounds must not unlock Career or Weekly yet.
        record.evaluate(completedRounds: 2, collection: fresh)
        precondition(!record.isUnlocked(.career) && !record.isUnlocked(.weekly))

        // Earning the first star unlocks Collection with a one-time New! announcement.
        _ = fresh.collectStar(date: day)
        record.evaluate(completedRounds: 2, collection: fresh)
        precondition(record.isUnlocked(.collection) && record.hasNewPill(.collection))
        precondition(record.pendingAnnouncements == [.collection])
        record.markAnnounced([.collection])
        precondition(!record.hasNewPill(.collection) && record.pendingAnnouncements.isEmpty)

        // Completing the 3rd round unlocks Career and Weekly with one-time New! announcements.
        record.evaluate(completedRounds: 3, collection: fresh)
        precondition(record.isUnlocked(.career) && record.isUnlocked(.weekly))
        precondition(record.hasNewPill(.career) && record.hasNewPill(.weekly))
        record.markAnnounced([.career, .weekly])
        precondition(record.pendingAnnouncements.isEmpty)

        // Spent balance of zero still unlocks Collection via lifetime stars and owned items.
        let legacy20 = Data(#"{"day":20261221,"stars":20,"selected":"classic","counters":[]}"#.utf8)
        var spent = CollectionProgress.decode(legacy20, date: day)
        precondition(spent.purchase(.trail(.rainbow)))
        precondition(spent.balance == 0 && spent.stars == 20)
        var spentRecord = MenuUnlockRecord()
        spentRecord.bootstrapIfNeeded(existingPlayer: false, completedRounds: 0, collection: spent)
        precondition(spentRecord.isUnlocked(.collection))

        // Existing pre-1.4.0 players never have previously open systems locked or re-announced.
        var existing = MenuUnlockRecord()
        existing.bootstrapIfNeeded(existingPlayer: true, completedRounds: 0, collection: CollectionProgress(date: day))
        precondition(existing.isUnlocked(.collection) && existing.isUnlocked(.career) && existing.isUnlocked(.weekly))
        precondition(existing.pendingAnnouncements.isEmpty)

        print("PASS progressive menu unlock thresholds, spent-star lifetime check and upgrade preservation")
    }
}
