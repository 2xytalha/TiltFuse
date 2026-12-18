import Foundation

/// Capture once per run. Calendar settings, local midnight and a change of
/// time zone must never select a different stream or score key mid-game.
struct DailyChallenge: Equatable, Sendable {
    static let rulesVersion = 1
    let dayUTC: UInt64

    init(date: Date) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        let day = calendar.component(.day, from: date)
        dayUTC = UInt64(year * 10_000 + month * 100 + day)
    }

    func dateLabel(in language: GameLanguage) -> String {
        let year = dayUTC / 10_000
        let month = String(format: "%02d", Int(dayUTC / 100 % 100))
        let day = String(format: "%02d", Int(dayUTC % 100))
        switch language {
        case .en: return "\(month)/\(day)/\(year)"
        case .ja: return "\(year)/\(month)/\(day)"
        case .tr, .de: return "\(day).\(month).\(year)"
        case .es, .fr, .pt: return "\(day)/\(month)/\(year)"
        }
    }

    var recordKey: String {
        "tiltfuse.daily.v\(Self.rulesVersion).\(dayUTC).highScore"
    }

    struct Starter: Equatable, Sendable {
        let position: PlayVector
        let color: BlockColor
    }

    /// Independently shuffle the five floor positions and the four colors.
    /// No standard-library shuffle or particle RNG can change the v1 opening.
    var starters: [Starter] {
        var layout = DailySequence(dayUTC: dayUTC ^ 0xE7C4_021D_5629_5AE3)
        var lanes = [36.0, 108, 180, 252, 324]
        var colors = DailySequence.palette
        return (0..<4).map { _ in
            let x = Int(layout.next() % UInt64(lanes.count))
            let index = Int(layout.next() % UInt64(colors.count))
            return Starter(position: PlayVector(x: lanes.remove(at: x), y: BlockLayout.side / 2 + 1),
                           color: colors.remove(at: index))
        }
    }
}

/// The exact SplitMix64 stream in the v1 brief. Never use the drop stream
/// for starter positions, particle effects or occupancy-based color weights.
struct DailySequence: Sendable {
    static let palette: [BlockColor] = [.mint, .coral, .violet, .honey]
    private var state: UInt64

    init(dayUTC: UInt64) { state = dayUTC }

    fileprivate mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextColorIndex() -> Int { Int(next() & 3) }
}

/// All times below use PlayClock.time, excluding pauses and hitstop.
/// A blocked lane consumes neither a color nor a slot. No catch-up bursts.
struct DailyRound: Sendable {
    static let limit = 100
    static let interval = 1.25
    static let grace = 3.0

    enum Outcome: Equatable, Sendable { case complete, overflow }

    let challenge: DailyChallenge
    private var stream: DailySequence
    private var lastDrop = 0.0
    private(set) var drops = 0
    private(set) var preview: BlockColor?

    init(challenge: DailyChallenge) {
        self.challenge = challenge
        var stream = DailySequence(dayUTC: challenge.dayUTC)
        preview = DailySequence.palette[stream.nextColorIndex()]
        self.stream = stream
    }

    func isDue(at time: Double) -> Bool {
        time.isFinite && drops < Self.limit && time >= lastDrop + Self.interval
    }

    /// Called only after a free lane has been located in the live scene.
    mutating func acceptDrop(at time: Double) -> BlockColor? {
        guard isDue(at: time), let color = preview else { return nil }
        lastDrop = time
        drops += 1
        preview = drops == Self.limit ? nil : DailySequence.palette[stream.nextColorIndex()]
        return color
    }

    func secondsLeft(at time: Double) -> Int? {
        guard drops == Self.limit else { return nil }
        return Int(ceil(min(Self.grace, max(0, lastDrop + Self.grace - time))))
    }

    func outcome(at time: Double, overflow: Bool) -> Outcome? {
        if overflow { return .overflow }
        return secondsLeft(at: time) == 0 ? .complete : nil
    }
}

/// The renderer receives only these fields, never the board or future colors.
struct DailyResult: Equatable, Sendable {
    let challenge: DailyChallenge
    let score: Int64
    let bestCombo: Int
    let drops: Int
    let outcome: DailyRound.Outcome

    func summary(in language: GameLanguage) -> String {
        let status = language(outcome == .complete ? .complete : .boardFull)
        return """
        Drop Rush · \(language(.daily)) · \(challenge.dateLabel(in: language)) UTC
        \(language(.score)) \(language.number(score)) · \(language(.bestCombo)) ×\(bestCombo)
        \(language(.drops, String(drops), String(DailyRound.limit))) · \(status) · \(language(.rules, String(DailyChallenge.rulesVersion)))
        """
    }
}
