import Foundation

/// A device summary, not a stream of sessions. Store no account ID, game ID,
/// per-run scores, visit log or precise wall-clock times. The only dates are
/// UTC day numbers used to distinguish a missed return from one still to come.
struct LocalStats: Codable, Equatable, Sendable {
    enum Return: Equatable { case pending, missed, visited }

    static let checkpoints = [1, 7, 30]
    private var firstDay: Int?
    private var latestDay: Int?
    private var returns: Set<Int> = []
    private(set) var completedTutorial = false
    private(set) var totalSeconds = 0
    private(set) var roundsByMode: [GameMode: Int] = [:]
    private(set) var lossesByLevel: [Int: Int] = [:]
    private(set) var replays = 0

    var rounds: Int { roundsByMode.values.reduce(0, +) }
    var averageSeconds: Int {
        let count = rounds
        return count > 0 ? Int((Double(totalSeconds) / Double(count)).rounded()) : 0
    }

    mutating func visit(at date: Date) {
        let number = floor(date.timeIntervalSinceReferenceDate / 86_400)
        guard number.isFinite, abs(number) < 3_000_000 else { return }
        let current = Int(number)
        if let latestDay, current <= latestDay { return }
        if firstDay == nil { firstDay = current }
        guard let firstDay else { return }
        // Once day 30 has passed there is nothing more to record about visits.
        guard (latestDay ?? firstDay) - firstDay <= 30 else { return }
        latestDay = min(current, firstDay + 31)
        let delta = current - firstDay
        if Self.checkpoints.contains(delta) { returns.insert(delta) }
    }

    func status(day: Int) -> Return {
        guard Self.checkpoints.contains(day) else { return .pending }
        if returns.contains(day) { return .visited }
        guard let firstDay, let latestDay, latestDay >= firstDay + day else { return .pending }
        return .missed
    }

    mutating func tutorialCompleted() { completedTutorial = true }
    mutating func replay() { replays = min(1_000_000_000, replays + 1) }

    mutating func finish(mode: GameMode, seconds: Int, level: Int, lost: Bool) {
        guard seconds >= 0, seconds < 1_000_000_000, rounds < 1_000_000_000 else { return }
        roundsByMode[mode, default: 0] += 1
        totalSeconds += seconds
        // Timed and seed-based modes have no advancing player level.
        if lost, mode == .endless, (1...DifficultyProfile.maximumLevel).contains(level) {
            lossesByLevel[level, default: 0] += 1
        }
    }

    static func decode(_ data: Data) -> Self? {
        guard data.count < 16_384,
              let saved = try? JSONDecoder().decode(Self.self, from: data),
              saved.roundsByMode.values.allSatisfy({ (0...1_000_000_000).contains($0) }),
              saved.rounds <= 1_000_000_000,
              (0...1_000_000_000).contains(saved.replays),
              (0...saved.rounds * 1_000_000_000).contains(saved.totalSeconds),
              saved.lossesByLevel.allSatisfy({ level, count in
                  (1...DifficultyProfile.maximumLevel).contains(level) && count > 0 && count <= saved.rounds
              }),
              saved.lossesByLevel.values.reduce(0, +) <= saved.roundsByMode[.endless, default: 0],
              saved.returns.isSubset(of: Self.checkpoints) else { return nil }
        switch (saved.firstDay, saved.latestDay) {
        case (nil, nil): return saved.returns.isEmpty ? saved : nil
        case let (first?, last?):
            guard (-3_000_000...3_000_000).contains(first), (first...first + 31).contains(last),
                  saved.returns.allSatisfy({ $0 <= last - first }) else { return nil }
            return saved
        default: return nil
        }
    }
}

/// Only the dedicated summary directory is excluded from device backups.
/// Never change backup policy on the parent containing Endless checkpoints.
struct LocalStatsFile: Sendable {
    let directory: URL
    private var file: URL { directory.appendingPathComponent("stats-v1.json") }

    func read() -> LocalStats? {
        guard let input = try? FileHandle(forReadingFrom: file) else { return nil }
        defer { try? input.close() }
        guard let data = try? input.read(upToCount: 16_384) else { return nil }
        return LocalStats.decode(data)
    }

    func write(_ snapshot: LocalStats) throws {
        var folder = directory
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try folder.setResourceValues(flags)
        let data = try JSONEncoder().encode(snapshot)
        try data.write(to: file, options: .atomic)
    }
}
