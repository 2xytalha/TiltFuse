import Foundation

enum LocalStatsChecks {
    static func run() {
        // First use just before midnight. Retention uses exact UTC days,
        // not elapsed 24-hour intervals or a streak threshold.
        let first = Date(timeIntervalSince1970: 1_797_811_199)
        var stats = LocalStats()
        precondition(stats.rounds == 0 && stats.averageSeconds == 0 && !stats.completedTutorial)
        stats.visit(at: first)
        let initial = stats
        stats.visit(at: first)
        stats.visit(at: first.addingTimeInterval(-86_400))
        precondition(stats == initial)
        precondition(stats.status(day: 1) == .pending)
        stats.visit(at: first.addingTimeInterval(1))
        precondition(stats.status(day: 1) == .visited)
        stats.visit(at: first.addingTimeInterval(8 * 86_400))
        stats.visit(at: first.addingTimeInterval(7 * 86_400))
        precondition(stats.status(day: 7) == .missed)
        precondition(stats.status(day: 30) == .pending)
        stats.visit(at: first.addingTimeInterval(30 * 86_400))
        precondition(stats.status(day: 30) == .visited)
        stats.visit(at: first.addingTimeInterval(31 * 86_400))
        let done = stats
        stats.visit(at: first.addingTimeInterval(200 * 86_400))
        precondition(stats == done)
        stats.tutorialCompleted()
        stats.tutorialCompleted()
        stats.finish(mode: .endless, seconds: 180, level: 13, lost: true)
        stats.finish(mode: .endless, seconds: 240, level: 13, lost: true)
        stats.finish(mode: .weekly, seconds: 120, level: 1, lost: false)
        stats.finish(mode: .blitz, seconds: 30, level: 1, lost: true)
        stats.finish(mode: .daily, seconds: 60, level: 1, lost: true)
        stats.finish(mode: .daily, seconds: -1, level: 1, lost: false)
        stats.replay()
        precondition(stats.completedTutorial && stats.rounds == 5 && stats.replays == 1)
        precondition(stats.totalSeconds == 630 && stats.averageSeconds == 126)
        precondition(stats.roundsByMode[.endless] == 2 && stats.lossesByLevel == [13: 2])
        precondition(stats.roundsByMode[.weekly] == 1 && stats.roundsByMode[.daily] == 1)
        precondition(LocalStats.decode(Data("{}".utf8)) == nil)
        precondition(LocalStats.decode(Data(repeating: 0, count: 16_384)) == nil)
        verifyFile(stats)
        for language in GameLanguage.allCases {
            for key in LocalStatsCopy.allCases { precondition(!key.text(language).isEmpty) }
            precondition(LocalStatsCopy.day.text(language).components(separatedBy: "%d").count == 2)
        }
        print("PASS device-only summaries, UTC return days, loss levels, replay, tutorial and file round-trip")
    }

    private static func verifyFile(_ snapshot: LocalStats) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: url) }
        let file = LocalStatsFile(directory: url)
        precondition(file.read() == nil)
        do {
            try file.write(snapshot)
            precondition(file.read() == snapshot)
            let flags = try url.resourceValues(forKeys: [.isExcludedFromBackupKey])
            precondition(flags.isExcludedFromBackup == true)
        } catch {
            preconditionFailure("Device summary persistence failed: \(error)")
        }
    }
}
