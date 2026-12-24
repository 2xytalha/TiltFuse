import Foundation

enum ReminderChecks {
    static func run() {
        checkDailyLimitAndNoNight()
        checkStreakPriorityAndTimeZones()
        checkPromptPolicy()
        print("PASS reminder cap of 2, streak priority, time zones and two-step permission policy")
    }

    private static func calendar(secondsFromGMT: Int) -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: secondsFromGMT)!
        return cal
    }

    private static func checkDailyLimitAndNoNight() {
        let cal = calendar(secondsFromGMT: 3 * 3_600) // UTC+3 (Istanbul)
        // 2026-12-23 09:00 local (06:00 UTC)
        let now = Date(timeIntervalSince1970: 1_798_005_600)
        let todayUTC = DailyChallenge(date: now).dayUTC
        let planned = ReminderPlanner.plan(.init(
            now: now,
            calendar: cal,
            sent: [:],
            streak: 4,
            lastVisitDayUTC: nil, // hasn't visited today UTC yet
            dailyPlayedDayUTC: nil,
            dailyBestForDay: { _ in 0 },
            collectionDayUTC: todayUTC,
            hasIncompleteMissions: true,
            hasResumableEndless: true
        ))

        // No 00:30 night reminder exists in ReminderKind or scheduled items.
        precondition(planned.allSatisfy { cal.component(.hour, from: $0.date) != 0 })

        // Enforce daily cap of 2 per local calendar day.
        for item in planned {
            let sameDayCount = planned.filter { cal.isDate($0.date, inSameDayAs: item.date) }.count
            precondition(sameDayCount <= 2)
        }

        // Streak reminder takes top priority today even when resume, daily and missions compete.
        let todayItems = planned.filter { cal.isDate($0.date, inSameDayAs: now) }
        precondition(todayItems.count == 2)
        precondition(todayItems.contains { $0.kind == .streak })
        let streakDate = todayItems.first { $0.kind == .streak }!.date
        precondition(cal.component(.hour, from: streakDate) == 20)
    }

    private static func checkStreakPriorityAndTimeZones() {
        // UTC+3: played at 15:00 local (12:00 UTC) -> streak reminder moves to tomorrow 20:00 local.
        let trCal = calendar(secondsFromGMT: 3 * 3_600)
        let trNow = Date(timeIntervalSince1970: 1_798_027_200) // 2026-12-23 12:00 UTC = 15:00 UTC+3
        let trToday = DailyChallenge(date: trNow).dayUTC
        let trStreak = ReminderPlanner.streakReminderDate(now: trNow, calendar: trCal, lastVisitDayUTC: trToday)
        precondition(trStreak != nil)
        precondition(!trCal.isDate(trStreak!, inSameDayAs: trNow))
        precondition(trCal.component(.hour, from: trStreak!) == 20)
        precondition(DailyChallenge(date: trStreak!).dayUTC > trToday)

        // Streak < 3 must not schedule a streak reminder.
        let lowStreak = ReminderPlanner.plan(.init(
            now: trNow, calendar: trCal, sent: [:], streak: 2,
            lastVisitDayUTC: trToday, dailyPlayedDayUTC: trToday,
            dailyBestForDay: { _ in 100 }, collectionDayUTC: trToday,
            hasIncompleteMissions: false, hasResumableEndless: false
        ))
        precondition(!lowStreak.contains { $0.kind == .streak })

        // Negative UTC offset (UTC-8, Los Angeles): played at 15:00 local (23:00 UTC on Dec 23).
        // Next UTC day (Dec 24) ends at Dec 24 16:00 local; reminder must arrive BEFORE UTC deadline.
        let laCal = calendar(secondsFromGMT: -8 * 3_600)
        let laNow = Date(timeIntervalSince1970: 1_798_066_800) // 2026-12-23 23:00 UTC = 15:00 UTC-8
        let laToday = DailyChallenge(date: laNow).dayUTC
        let laStreak = ReminderPlanner.streakReminderDate(now: laNow, calendar: laCal, lastVisitDayUTC: laToday)
        precondition(laStreak != nil)
        let nextUTCEnd = LeaderboardRules.utcStart(of: laNow).addingTimeInterval(2 * 86_400)
        precondition(laStreak! < nextUTCEnd)
        precondition(DailyChallenge(date: laStreak!).dayUTC == DailyChallenge(date: laNow.addingTimeInterval(3_600)).dayUTC)
    }

    private static func checkPromptPolicy() {
        // Never prompt without milestone on first ask.
        precondition(ReminderPromptPolicy.stage(
            explained: false, promptCount: 0, accepted: false,
            canRequestSystemPermission: true, milestone: false, loginStreak: 0, dailyStreak: 0
        ) == .none)

        // First ask appears at milestone when notDetermined.
        precondition(ReminderPromptPolicy.stage(
            explained: false, promptCount: 0, accepted: false,
            canRequestSystemPermission: true, milestone: true, loginStreak: 1, dailyStreak: 0
        ) == .first)

        // After first Skip (promptCount == 1), stay quiet until 7-day streak.
        precondition(ReminderPromptPolicy.stage(
            explained: true, promptCount: 1, accepted: false,
            canRequestSystemPermission: true, milestone: true, loginStreak: 6, dailyStreak: 3
        ) == .none)

        // At 7-day streak after first Skip, show second-and-final ask.
        precondition(ReminderPromptPolicy.stage(
            explained: true, promptCount: 1, accepted: false,
            canRequestSystemPermission: true, milestone: false, loginStreak: 7, dailyStreak: 0
        ) == .secondFinal)

        // After second Skip (promptCount == 2), never ask again.
        precondition(ReminderPromptPolicy.stage(
            explained: true, promptCount: 2, accepted: false,
            canRequestSystemPermission: true, milestone: true, loginStreak: 30, dailyStreak: 30
        ) == .none)

        // Legacy v1.3.0 player who skipped the first prompt has explained=true and
        // promptCount=0; migrate to effective count 1 so notDetermined users get
        // the second-and-final ask at a 7-day login or daily streak.
        precondition(ReminderPromptPolicy.effectivePromptCount(explained: false, storedPromptCount: 0) == 0)
        precondition(ReminderPromptPolicy.effectivePromptCount(explained: true, storedPromptCount: 0) == 1)
        precondition(ReminderPromptPolicy.effectivePromptCount(explained: true, storedPromptCount: 2) == 2)
        precondition(ReminderPromptPolicy.stage(
            explained: true, promptCount: 0, accepted: false,
            canRequestSystemPermission: true, milestone: true, loginStreak: 6, dailyStreak: 6
        ) == .none)
        precondition(ReminderPromptPolicy.stage(
            explained: true, promptCount: 0, accepted: false,
            canRequestSystemPermission: true, milestone: false, loginStreak: 7, dailyStreak: 0
        ) == .secondFinal)
        precondition(ReminderPromptPolicy.stage(
            explained: true, promptCount: 0, accepted: false,
            canRequestSystemPermission: true, milestone: false, loginStreak: 2, dailyStreak: 7
        ) == .secondFinal)
        precondition(ReminderPromptPolicy.stage(
            explained: true, promptCount: 0, accepted: false,
            canRequestSystemPermission: false, milestone: true, loginStreak: 14, dailyStreak: 14
        ) == .none)

        // If user denied system permission (canRequestSystemPermission == false), never ask again.
        precondition(ReminderPromptPolicy.stage(
            explained: false, promptCount: 0, accepted: false,
            canRequestSystemPermission: false, milestone: true, loginStreak: 14, dailyStreak: 14
        ) == .none)
        precondition(ReminderPromptPolicy.stage(
            explained: true, promptCount: 1, accepted: false,
            canRequestSystemPermission: false, milestone: true, loginStreak: 14, dailyStreak: 14
        ) == .none)
    }
}
