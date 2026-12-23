import Foundation

enum FlyByBonus: String, CaseIterable, Hashable, Sendable, Codable {
    case wipeout, freeze, extraTime, frenzy, star

    static func available(in mode: GameMode, profile: DifficultyProfile) -> [Self] {
        switch mode {
        case .endless:
            switch profile.level {
            case ..<5: []
            case 5..<26: [.wipeout]
            default: [.wipeout, .freeze]
            }
        case .blitz: [.extraTime, .frenzy]
        case .daily, .weekly: []
        }
    }

    var title: GameText {
        switch self {
        case .star: .starPickup
        case .wipeout: .colorBomb
        case .freeze: .freezePower
        case .extraTime: .extraTimePower
        case .frenzy: .frenzyPower
        }
    }

    var duration: Double {
        switch self {
        case .freeze: 5
        case .frenzy: 7
        case .wipeout, .extraTime, .star: 0
        }
    }

    static let extraSeconds = 5.0
    static let frenzyFactor: Int64 = 3
    static func interval(in mode: GameMode, profile: DifficultyProfile) -> ClosedRange<Double>? {
        switch mode {
        case .daily, .weekly: nil
        case .blitz: 30...45
        case .endless:
            switch profile.level {
            case ..<5: nil
            case 5..<26: 40...55
            case 26..<41: 35...48
            default: 26...36
            }
        }
    }
}

struct FlyByFlight: Equatable, Sendable, Codable {
    static let duration = 3.4
    let kind: FlyByBonus
    let launchedAt: Double
    let leftToRight: Bool

    func progress(at time: Double) -> Double {
        min(1, max(0, (time - launchedAt) / Self.duration))
    }

    func tangent(at time: Double, width: Double, height: Double) -> PlayVector {
        let t = progress(at: time)
        return PlayVector(x: (leftToRight ? 1 : -1) * (width + 76),
                          y: height * 0.12 * .pi * cos(.pi * t))
    }

    func position(at time: Double, width: Double, height: Double, still: Bool) -> PlayVector {
        if still { return PlayVector(x: width * (leftToRight ? 0.18 : 0.82), y: height * 0.66) }
        let t = progress(at: time)
        let x = -38 + (width + 76) * t
        let y = height * (0.59 + 0.12 * sin(.pi * t))
        return PlayVector(x: leftToRight ? x : width - x, y: y)
    }
}

/// Uses unpaused round time. No timers, delayed closures, wall clock or RNG
/// calls in Daily Seed. A flight can be collected at most once.
struct FlyBySchedule: Sendable, Codable {
    private(set) var flight: FlyByFlight?
    private(set) var active: FlyByBonus?
    private(set) var activeUntil = 0.0
    private(set) var nextLaunch: Double?
    private var lastKind: FlyByBonus?
    private var starTime: Double?
    private var starOffered: Bool?

    mutating func update<R: RandomNumberGenerator>(at time: Double, mode: GameMode,
                                                  profile: DifficultyProfile,
                                                  offerStar: Bool = false, using random: inout R) {
        if mode == .endless, offerStar, starOffered != true, time <= 80 {
            if starTime == nil { starTime = Double.random(in: 60...76, using: &random) }
            if let starTime, time >= starTime, flight == nil {
                starOffered = true
                flight = FlyByFlight(kind: .star, launchedAt: time, leftToRight: Bool.random(using: &random))
            }
        }
        guard let interval = FlyByBonus.interval(in: mode, profile: profile) else {
            if nextLaunch != nil || flight != nil || active != nil { self = Self() }
            return
        }
        // Tighten a pending wait when the cadence changes, including level 26.
        if let due = nextLaunch, due > time + interval.upperBound {
            nextLaunch = time + interval.upperBound
        }
        if time >= activeUntil { active = nil }
        if let flight, time >= flight.launchedAt + FlyByFlight.duration { self.flight = nil }
        if nextLaunch == nil {
            // After today's star is claimed, replays still get an opening power.
            let early = mode == .endless && !offerStar && profile.secondsPerLevel == 15 &&
                profile.level == 5 && time <= 75 && starOffered != true
            nextLaunch = early ? Double.random(in: time...79, using: &random)
                : time + Double.random(in: interval, using: &random)
        }
        guard let due = nextLaunch, time >= due, flight == nil, active == nil else { return }
        let pool = FlyByBonus.available(in: mode, profile: profile)
        let choices = pool.filter { $0 != lastKind }
        guard let kind = (choices.isEmpty ? pool : choices).randomElement(using: &random) else { return }
        lastKind = kind
        flight = FlyByFlight(kind: kind, launchedAt: time, leftToRight: Bool.random(using: &random))
        nextLaunch = time + Double.random(in: interval, using: &random)
    }

    /// Input is captured only while the displayed flight is hittable. A
    /// stale touch from any earlier flight cannot activate a later one.
    mutating func claim(launchedAt: Double, at time: Double) -> FlyByBonus? {
        guard let flight, flight.launchedAt == launchedAt,
              time >= launchedAt, time < launchedAt + FlyByFlight.duration else { return nil }
        self.flight = nil
        if flight.kind.duration > 0 {
            active = flight.kind
            activeUntil = time + flight.kind.duration
        }
        return flight.kind
    }

    func isActive(_ bonus: FlyByBonus, at time: Double) -> Bool {
        active == bonus && time < activeUntil
    }

    func blocksSpawning(at time: Double) -> Bool {
        isActive(.freeze, at: time)
    }

    func secondsLeft(at time: Double) -> Int {
        active == nil ? 0 : Int(max(0, activeUntil - time).rounded(.up))
    }

    /// Build 43 allowed early Freeze and up to seven seconds of frozen time.
    /// Keep the board and the round's active clock when applying the new rules.
    mutating func reconcileSavedRound(clock: inout PlayClock, legacy: Bool = false) {
        let profile = DifficultyProfile.at(elapsed: clock.elapsed, legacy: legacy)
        let eligible = FlyByBonus.available(in: .endless, profile: profile)
        if eligible.isEmpty { self = Self() }
        if let kind = flight?.kind, kind != .star, !eligible.contains(kind) { flight = nil }
        let allowed = eligible.contains(.freeze) && active == .freeze
        clock.limitSavedFreeze(to: allowed ? FlyByBonus.freeze.duration : 0)
        active = clock.progressFrozen ? .freeze : nil
        activeUntil = clock.progressFrozen ? clock.activeTime + clock.freezeLeft : 0
    }

    /// Stage transitions already clear the board and provide preparation.
    /// Drop any flight/effect while preserving the next regular opportunity.
    mutating func clearForTransition() {
        flight = nil
        active = nil
        activeUntil = 0
    }
}
