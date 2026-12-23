import Foundation

/// Capture the occurrence once, before preparing a board. The Foundation
/// reference date is Monday, 1 Jan 2001, 00:00:00 UTC. No local calendar,
/// DST offset, Game Center connection or server seed is required.
struct WeeklyChallenge: Equatable, Sendable {
    static let duration: TimeInterval = 7 * 86_400
    static let roundSeconds = 120
    private static let firstRotation = 1_355 // Monday, 21 Dec 2026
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

    var end: Date { start.addingTimeInterval(Self.duration) }
    var recordKey: String { "tiltfuse.weekly.v1.\(weekUTC).highScore" }

    func isCurrent(at date: Date) -> Bool { date >= start && date < end }

    func secondsRemaining(at date: Date) -> Int {
        guard isCurrent(at: date) else { return 0 }
        return Int(ceil(end.timeIntervalSince(date)))
    }

    /// The collection owns the permanent entitlement keyed by the event's
    /// stable index. A repeated win never awards currency or a second item.
    func qualifies(score: Int64, at date: Date) -> Bool {
        isCurrent(at: date) && score >= event.target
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
