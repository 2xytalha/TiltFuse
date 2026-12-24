import Foundation

enum ReminderKind: String, CaseIterable, Hashable, Sendable {
    case streak, resume, daily, missions, away
}

struct PlannedReminder: Equatable, Sendable {
    let kind: ReminderKind
    let date: Date
}

/// Pure, time-zone-aware local reminder scheduler.
/// Respects the UTC streak boundary used by CollectionProgress, enforces a max
/// of 2 notifications per local calendar day, removes late-night reminders and
/// always prioritizes streak protection.
enum ReminderPlanner {
    static let dailyLimit = 2
    static let minimumSpacing: TimeInterval = 3_600
    static let minimumLead: TimeInterval = 60
    static let streakThreshold = 3

    struct Input: Sendable {
        let now: Date
        let calendar: Calendar
        let sent: [String: Date]
        let streak: Int
        let lastVisitDayUTC: UInt64?
        let dailyPlayedDayUTC: UInt64?
        let dailyBestForDay: @Sendable (DailyChallenge) -> Int64
        let collectionDayUTC: UInt64
        let hasIncompleteMissions: Bool
        let hasResumableEndless: Bool
    }

    static func plan(_ input: Input) -> [PlannedReminder] {
        let now = input.now
        let calendar = input.calendar
        var occupied = Array(input.sent.values)
        var results: [PlannedReminder] = []

        func slot(_ hour: Int, _ minute: Int = 0, after reference: Date = now) -> Date? {
            calendar.nextDate(after: reference, matching: DateComponents(hour: hour, minute: minute),
                              matchingPolicy: .nextTime)
        }

        @discardableResult
        func accept(_ kind: ReminderKind, at date: Date) -> Bool {
            guard date.timeIntervalSince(now) >= minimumLead,
                  occupied.filter({ calendar.isDate($0, inSameDayAs: date) }).count < dailyLimit,
                  occupied.allSatisfy({ abs($0.timeIntervalSince(date)) >= minimumSpacing }) else { return false }
            if let prior = input.sent[kind.rawValue], calendar.isDate(prior, inSameDayAs: date) { return false }
            occupied.append(date)
            results.append(PlannedReminder(kind: kind, date: date))
            return true
        }

        // 1. Highest priority: single evening streak reminder when streak >= 3
        //    and the player has not yet checked in on the target UTC day.
        if input.streak >= streakThreshold,
           let streakDate = streakReminderDate(now: now, calendar: calendar,
                                               lastVisitDayUTC: input.lastVisitDayUTC) {
            accept(.streak, at: streakDate)
        }

        // 2. Saved Endless Flow reminder (+3h, daytime 10:00-21:59 local).
        if input.hasResumableEndless {
            let resumeDate = now.addingTimeInterval(10_800)
            if (10..<22).contains(calendar.component(.hour, from: resumeDate)) {
                accept(.resume, at: resumeDate)
            }
        }

        // 3. Daily Seed reminder (12:00 local) if not yet played for that UTC day.
        if let dailyDate = slot(12) {
            let challenge = DailyChallenge(date: dailyDate)
            if input.dailyPlayedDayUTC != challenge.dayUTC,
               input.dailyBestForDay(challenge) == 0 {
                accept(.daily, at: dailyDate)
            }
        }

        // 4. Daily Missions reminder (19:00 local) if incomplete missions remain.
        if let missionDate = slot(19),
           input.collectionDayUTC != DailyChallenge(date: missionDate).dayUTC || input.hasIncompleteMissions {
            accept(.missions, at: missionDate)
        }

        // 5. Comeback reminder after 3 days (18:00 local).
        if let threeDays = calendar.date(byAdding: .day, value: 3, to: now),
           let evening = slot(18, after: threeDays) {
            accept(.away, at: evening)
        }

        return results
    }

    /// Computes a single evening reminder timestamp for the next UTC day on
    /// which the player has not logged in yet. Handles positive and negative
    /// time-zone offsets and DST transitions so the reminder arrives before
    /// the UTC streak day closes.
    static func streakReminderDate(now: Date, calendar: Calendar, lastVisitDayUTC: UInt64?) -> Date? {
        let nowUTCStart = LeaderboardRules.utcStart(of: now)
        let todayUTC = DailyChallenge(date: now).dayUTC
        let visitedTodayUTC = lastVisitDayUTC == todayUTC
        let targetUTCStart = visitedTodayUTC ? nowUTCStart.addingTimeInterval(86_400) : nowUTCStart
        let targetUTCEnd = targetUTCStart.addingTimeInterval(86_400)

        let windowStart = max(now.addingTimeInterval(minimumLead), targetUTCStart)
        let latestSafe = targetUTCEnd.addingTimeInterval(-1_800)
        guard windowStart < latestSafe else { return nil }

        // Prefer 20:00 local inside the target UTC day (and on a different local
        // day than `now` if the player already visited today).
        for preferredHour in [20, 19, 18] {
            if let candidate = calendar.nextDate(after: windowStart.addingTimeInterval(-1),
                                                 matching: DateComponents(hour: preferredHour, minute: 0),
                                                 matchingPolicy: .nextTime),
               candidate <= latestSafe,
               (!visitedTodayUTC || !calendar.isDate(candidate, inSameDayAs: now) ||
                candidate.timeIntervalSince(now) >= 6 * 3_600) {
                return candidate
            }
        }

        // For negative-UTC zones (e.g. Americas) where UTC midnight falls in the
        // local afternoon/early evening, fire 2 hours before the UTC deadline
        // if that lands during reasonable waking hours (10:00-21:59 local).
        let beforeDeadline = targetUTCEnd.addingTimeInterval(-7_200)
        if beforeDeadline >= windowStart,
           (10..<22).contains(calendar.component(.hour, from: beforeDeadline)) {
            return beforeDeadline
        }

        // Final fallback: 20:00 local inside the remaining UTC window if >= 1h away.
        if let candidate = calendar.nextDate(after: windowStart.addingTimeInterval(-1),
                                             matching: DateComponents(hour: 20, minute: 0),
                                             matchingPolicy: .nextTime),
           candidate <= latestSafe {
            return candidate
        }
        return nil
    }
}

/// Pre-permission prompt eligibility rules:
/// - Never opens the Apple system prompt without explicit opt-in.
/// - Never re-prompts once denied or accepted.
/// - Offers at most ONE second-and-final ask after an initial Skip when the
///   player reaches a 7-day streak milestone.
enum ReminderPromptPolicy {
    static let secondPromptStreak = 7

    enum Stage: Equatable, Sendable {
        case none, first, secondFinal
    }

    static func effectivePromptCount(explained: Bool, storedPromptCount: Int) -> Int {
        if explained && storedPromptCount == 0 { return 1 }
        return max(0, storedPromptCount)
    }

    static func stage(explained: Bool, promptCount: Int, accepted: Bool,
                      canRequestSystemPermission: Bool,
                      milestone: Bool, loginStreak: Int, dailyStreak: Int) -> Stage {
        let effectiveCount = effectivePromptCount(explained: explained, storedPromptCount: promptCount)
        guard canRequestSystemPermission, !accepted, effectiveCount < 2 else { return .none }
        if effectiveCount == 0 {
            return milestone ? .first : .none
        }
        if effectiveCount == 1 {
            return (loginStreak >= secondPromptStreak || dailyStreak >= secondPromptStreak) ? .secondFinal : .none
        }
        return .none
    }
}
