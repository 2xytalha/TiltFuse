import Foundation

enum CollectionChecks {
    static func run() {
        let date = LeaderboardRules.utcStart(of: Date(timeIntervalSince1970: 1_800_057_599))
        let next = date.addingTimeInterval(86_400)
        let previous = date.addingTimeInterval(-86_400)
        var progress = CollectionProgress(date: date)
        precondition(progress.theme == .classic && progress.stars == 0)
        precondition(!progress.select(.neon) && !progress.select(.satin))
        precondition(BlockTheme.allCases.compactMap(\.starsRequired) == [0, 2, 5, 9, 15])
        precondition(progress.missions.count == 3)
        precondition(Set(progress.missions.map(\.metric)).count == 3)
        precondition(DailyMission.list(day: progress.day) == progress.missions)

        let match = MissionEvent.resolution(sizes: [3, 4, 5], extra: 7, chain: 2)
        precondition(match.matches == 3 && match.blocks == 19 && match.specials == 1 && match.combos == 1)
        let invalid = MissionEvent.resolution(sizes: [0, 2], extra: 1_000, chain: 9)
        precondition(invalid.matches == 0 && invalid.blocks == 0 && invalid.specials == 0 && invalid.combos == 0)
        precondition(progress.record(invalid, date: date) == 0)
        precondition(progress.counters.isEmpty)

        for _ in 0..<50 {
            progress.record(match, date: date)
            progress.record(.finished, date: date)
        }
        precondition(progress.stars == 3)
        precondition(progress.missions.allSatisfy { progress.progress(for: $0) == $0.target })
        precondition(progress.select(.satin) && progress.theme == .satin)
        precondition(!progress.select(.crystal))
        precondition(progress.record(match, date: date) == 0 && progress.stars == 3)

        let data = try! JSONEncoder().encode(progress)
        precondition(CollectionProgress.decode(data, date: date) == progress)
        var restored = CollectionProgress.decode(data, date: next)
        precondition(restored.stars == 3 && restored.theme == .satin && restored.counters.isEmpty)
        precondition(restored.day == DailyChallenge(date: next).dayUTC)
        precondition(restored.record(match, date: previous) == 0 && restored.counters.isEmpty)
        precondition(restored.record(match, date: date) == 0 && restored.counters.isEmpty)
        for _ in 0..<50 {
            restored.record(match, date: next)
            restored.record(.finished, date: next)
        }
        precondition(restored.stars == 6 && restored.select(.crystal))
        precondition(!restored.isUnlocked(.neon))
        precondition(CollectionProgress.decode(Data("bad".utf8), date: date).theme == .classic)
        // Rotate enough days to unlock every regular theme; each grants exactly 3 stars.
        for offset in 2...4 {
            let day = date.addingTimeInterval(Double(offset) * 86_400)
            for _ in 0..<50 {
                restored.record(match, date: day)
                restored.record(.finished, date: day)
            }
        }
        precondition(restored.stars == 15 && restored.select(.jelly))
        precondition(restored.theme == .jelly)
        precondition(!restored.isUnlocked(.aurora) && !restored.select(.aurora))
        // A record with no attendance key has the pre-upgrade layout.
        var legacy = CollectionProgress.decode(data, date: date)
        precondition(legacy.theme == .satin && legacy.checkIn(date: date))
        precondition(legacy.streak == 1 && legacy.stars == 4 && legacy.counters == progress.counters)
        precondition(!legacy.checkIn(date: date) && !legacy.checkIn(date: previous))
        for index in 1...7 {
            let now = date.addingTimeInterval(Double(index) * 86_400)
            legacy.refresh(date: now)
            precondition(legacy.checkIn(date: now))
            precondition(legacy.streak == index + 1 && legacy.stars == 4 + index)
            precondition(legacy.isUnlocked(.aurora) == (index >= 6))
            legacy = CollectionProgress.decode(try! JSONEncoder().encode(legacy), date: now)
            precondition(!legacy.checkIn(date: now.addingTimeInterval(86_399)))
        }
        precondition(legacy.select(.aurora))
        precondition(legacy.checkIn(date: date.addingTimeInterval(9 * 86_400)))
        precondition(legacy.streak == 1 && legacy.stars == 12 && legacy.theme == .aurora)
        let saved = try! JSONEncoder().encode(legacy)
        precondition(CollectionProgress.decode(saved, date: previous) == legacy)
        let newYear = Date(timeIntervalSince1970: 1_798_761_600)
        var rollover = CollectionProgress(date: newYear.addingTimeInterval(-1))
        precondition(rollover.checkIn(date: newYear.addingTimeInterval(-1)))
        precondition(rollover.checkIn(date: newYear) && rollover.streak == 2)
        print("PASS daily visits, date boundaries, old saves, permanent seven-day theme")
        print("PASS theme gates, resolution-only mission counts, automatic rewards, UTC rollover, persistence, clock rewind and all unlocks")
    }
}
