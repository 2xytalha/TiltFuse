import Foundation

enum FlyByBonus: String, CaseIterable, Hashable, Sendable, Codable {
    case wipeout, freeze, extraTime, frenzy

    static func available(in mode: GameMode, stage: DifficultyProfile.Stage) -> [Self] {
        switch mode {
        case .endless: stage == .opening ? [.freeze] : [.wipeout, .freeze]
        case .blitz: [.extraTime, .frenzy]
        case .daily: []
        }
    }

    var title: GameText {
        switch self {
        case .wipeout: .colorBomb
        case .freeze: .freezePower
        case .extraTime: .extraTimePower
        case .frenzy: .frenzyPower
        }
    }

    var duration: Double {
        switch self {
        case .freeze: 7
        case .frenzy: 10
        case .wipeout, .extraTime: 0
        }
    }

    static let extraSeconds = 5.0
    static let frenzyFactor: Int64 = 3
    static func interval(in mode: GameMode, stage: DifficultyProfile.Stage) -> ClosedRange<Double> {
        guard mode == .endless else { return 25...40 }
        switch stage {
        case .opening: return 45...60
        case .medium: return 25...40
        case .hard: return 20...30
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
    private var lastStage: DifficultyProfile.Stage?

    mutating func update<R: RandomNumberGenerator>(at time: Double, mode: GameMode,
                                                  stage: DifficultyProfile.Stage,
                                                  using random: inout R) {
        let pool = FlyByBonus.available(in: mode, stage: stage)
        guard !pool.isEmpty else { self = Self(); return }
        let interval = FlyByBonus.interval(in: mode, stage: stage)
        if let lastStage, lastStage != stage, let due = nextLaunch {
            nextLaunch = min(due, time + interval.upperBound)
        }
        lastStage = stage
        if time >= activeUntil { active = nil }
        if let flight, time >= flight.launchedAt + FlyByFlight.duration { self.flight = nil }
        if nextLaunch == nil { nextLaunch = time + Double.random(in: interval, using: &random) }
        guard let due = nextLaunch, time >= due, flight == nil, active == nil else { return }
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

    /// Stage transitions already clear the board and provide preparation.
    /// Drop any flight/effect while preserving the next regular opportunity.
    mutating func clearForTransition() {
        flight = nil
        active = nil
        activeUntil = 0
    }
}
