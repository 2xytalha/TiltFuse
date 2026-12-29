import Foundation

/// Capture the occurrence once, before preparing a board. The Foundation
/// reference date is Monday, 1 Jan 2001, 00:00:00 UTC. No local calendar,
/// DST offset, Game Center connection or server seed is required.
struct WeeklyChallenge: Equatable, Sendable {
    static let duration: TimeInterval = 7 * 86_400
    static let roundSeconds = 120
    // 21 December was a local preview. Keep the rotation and its record keys
    // stable for existing installs; the first ranked occurrence is 28 Dec.
    private static let firstRotation = 1_355
    static let firstRankedStart = Date(timeIntervalSinceReferenceDate: 1_356 * duration)
    let start: Date
    let weekUTC: UInt64
    let event: WeeklyEvent

    init(date: Date) {
        let time = date.timeIntervalSinceReferenceDate
        let raw = floor(time / Self.duration)
        // Keep conversions to calendar components in range even with a broken clock.
        let week = raw.isFinite ? Int(min(417_367, max(-20_871, raw))) : 0
        let monday = Date(timeIntervalSinceReferenceDate: TimeInterval(week) * Self.duration)
        start = monday
        weekUTC = DailyChallenge(date: monday).dayUTC
        let events = WeeklyEvent.allCases
        let offset = (week - Self.firstRotation) % events.count
        event = events[offset < 0 ? offset + events.count : offset]
    }

    // Keep base event IDs stable for legacy receipts and cosmetic gates.
    // Only explicit pairs are valid. Each secondary changes one subsystem.
    enum Remix: Int, CaseIterable, Sendable {
        case lunarBlast = 6, lastLink = 9, solarWind = 10
        var pair: (primary: WeeklyEvent, secondary: WeeklyEvent) {
            switch self {
            case .lunarBlast: (.zeroGravity, .bombFestival)
            case .lastLink: (.oneLife, .comboMadness)
            case .solarWind: (.speedStorm, .zeroGravity)
            }
        }
        var gold: Int64 {
            switch self {
            case .lunarBlast: 14_000
            case .lastLink: 11_000
            case .solarWind: 14_000
            }
        }
    }

    var remix: Remix? {
        let n = Int(start.timeIntervalSinceReferenceDate / Self.duration) - Self.firstRotation
        guard n >= 6, let rule = Remix(rawValue: n % 12), rule.pair.primary == event else { return nil }
        return rule
    }

    var ranked: Bool { start >= Self.firstRankedStart && remix == nil }
    var target: Int64 { remix?.gold ?? event.target }
    var tripleBlast: Bool { event.tripleBlast || remix?.pair.secondary == .bombFestival }
    var scoringEvent: WeeklyEvent { remix?.pair.secondary == .comboMadness ? .comboMadness : event }
    func gravity(_ base: PlayVector, elapsed: Double) -> PlayVector {
        let source: WeeklyEvent = remix?.pair.secondary == .zeroGravity ? .zeroGravity : event
        return source.gravity(base, elapsed: elapsed)
    }

    func title(in language: GameLanguage) -> String {
        guard let remix else { return event.title(in: language) }
        return event.compactTitle(in: language) + " + " + remix.pair.secondary.compactTitle(in: language)
    }

    func rules(in language: GameLanguage) -> String {
        let base = event.rules(in: language)
        guard let remix else { return base }
        return base + " " + remix.pair.secondary.rules(in: language)
    }

    // Reconstruct an occurrence from a persisted YYYYMMDD receipt. Reject
    // invalid calendar dates and non-Mondays rather than normalizing them.
    static func from(weekUTC: UInt64) -> Self? {
        guard (19_700_101...99_991_231).contains(weekUTC) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let parts = DateComponents(year: Int(weekUTC / 10_000), month: Int(weekUTC / 100 % 100),
                                   day: Int(weekUTC % 100))
        guard let date = calendar.date(from: parts) else { return nil }
        let challenge = Self(date: date)
        return challenge.weekUTC == weekUTC ? challenge : nil
    }

    var end: Date { start.addingTimeInterval(Self.duration) }
    var recordKey: String { "tiltfuse.weekly.v1.\(weekUTC).highScore" }

    func isCurrent(at date: Date) -> Bool { date >= start && date < end }

    func secondsRemaining(at date: Date) -> Int {
        guard isCurrent(at: date) else { return 0 }
        return Int(ceil(end.timeIntervalSince(date)))
    }

    /// Gold retains the original target. The two lower tiers are accessible
    /// stepping stones; all rewards are keyed by the captured UTC occurrence.
    func tier(score: Int64, at date: Date) -> WeeklyTier? {
        guard isCurrent(at: date) else { return nil }
        return WeeklyTier.allCases.reversed().first { score >= $0.target(for: self) }
    }

    /// Compatibility with the original gold qualification check.
    func qualifies(score: Int64, at date: Date) -> Bool {
        isCurrent(at: date) && score >= target
    }
}

enum WeeklyEvent: Int, CaseIterable, Sendable {
    // Raw values identify permanent cosmetics. Keep this order across releases.
    case zeroGravity = 0, rainbowRush, comboMadness, oneLife, speedStorm, bombFestival

    var target: Int64 {
        switch self {
        case .zeroGravity: 10_000
        case .rainbowRush: 7_500
        case .comboMadness: 22_000
        case .oneLife: 9_000
        case .speedStorm: 16_000
        case .bombFestival: 15_000
        }
    }

    var symbol: String {
        switch self {
        case .zeroGravity: "moon.stars.fill"
        case .rainbowRush: "rainbow"
        case .comboMadness: "link"
        case .oneLife: "heart.fill"
        case .speedStorm: "wind"
        case .bombFestival: "sparkles"
        }
    }

    private static let sixColors: [BlockColor] = [.mint, .coral, .violet, .honey, .blue, .rose]
    var palette: [BlockColor] { self == .rainbowRush ? Self.sixColors : DailySequence.palette }
    var comboWindow: Double { self == .comboMadness ? 4 : 2.5 }
    var immediateOverflow: Bool { self == .oneLife }
    var tripleBlast: Bool { self == .bombFestival }

    /// Keep the multiplier and level fixed. Six colors and no rescue countdown
    /// get more thinking time. Speed Storm reaches full Blitz pace after 60 s.
    func profile(at elapsed: Double) -> DifficultyProfile {
        let t = elapsed.isFinite ? min(Double(WeeklyChallenge.roundSeconds), max(0, elapsed)) : 0
        switch self {
        case .rainbowRush: return .blitz(elapsed: t * 0.45)
        case .oneLife: return .blitz(elapsed: t * 0.65)
        case .speedStorm: return .blitz(elapsed: 48 + t * 1.2)
        default: return .blitz(elapsed: t)
        }
    }

    /// Newly guided drops retain their speed. Only free bodies float, so the
    /// board never stalls and the player can still aim and throw during a pulse.
    func gravity(_ base: PlayVector, elapsed: Double) -> PlayVector {
        guard self == .zeroGravity, elapsed >= 0, elapsed < Double(WeeklyChallenge.roundSeconds),
              elapsed.truncatingRemainder(dividingBy: 12) >= 9 else { return base }
        return .zero
    }
}

enum WeeklyTier: Int, Codable, Equatable, CaseIterable, Sendable {
    case bronze = 1, silver, gold

    func target(for challenge: WeeklyChallenge) -> Int64 {
        challenge.target * Int64(rawValue + 2) / 5
    }

    func target(for event: WeeklyEvent) -> Int64 {
        switch self {
        case .bronze: event.target * 3 / 5
        case .silver: event.target * 4 / 5
        case .gold: event.target
        }
    }

    var baseStars: Int {
        switch self {
        case .bronze: 1
        case .silver, .gold: 3 // Bronze + Silver
        }
    }
}
