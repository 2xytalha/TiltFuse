import Foundation

enum BonusChecks {
    private struct Seeded: RandomNumberGenerator {
        var value: UInt64 = 42
        mutating func next() -> UInt64 {
            value = value &* 6_364_136_223_846_793_005 &+ 1
            return value
        }
    }

    static func run() {
        checkSchedule()
        checkClock()
        checkRewards()
        print("PASS Fly-by eligibility, paths, single claims, timed powers, pause, scoring and Daily isolation")
    }

    private static func checkSchedule() {
        var random = Seeded()
        var schedule = FlyBySchedule()
        for time in [0.0, 40, 200, 900] {
            schedule.update(at: time, mode: .daily, stage: .hard, using: &random)
            precondition(schedule.nextLaunch == nil && schedule.flight == nil && schedule.active == nil)
        }
        precondition(random.value == 42)
        schedule.update(at: 199, mode: .endless, stage: .opening, using: &random)
        precondition(schedule.nextLaunch == nil)
        schedule.update(at: 200, mode: .endless, stage: .medium, using: &random)
        let first = schedule.nextLaunch!
        precondition((25...40).contains(first - 200))
        schedule.update(at: first - 0.01, mode: .endless, stage: .medium, using: &random)
        precondition(schedule.flight == nil)
        schedule.update(at: first, mode: .endless, stage: .medium, using: &random)
        let flight = schedule.flight!
        precondition(FlyByBonus.available(in: .endless, stage: .medium).contains(flight.kind))
        let start = flight.position(at: first, width: 360, height: 640, still: false)
        let middle = flight.position(at: first + FlyByFlight.duration / 2, width: 360, height: 640, still: false)
        let end = flight.position(at: first + FlyByFlight.duration, width: 360, height: 640, still: false)
        precondition(abs(middle.x - 180) < 0.001 && middle.y > start.y)
        precondition((start.x < 0 && end.x > 360) || (end.x < 0 && start.x > 360))
        precondition(schedule.claim(launchedAt: first - 1, at: first + 1) == nil)
        precondition(schedule.claim(launchedAt: first, at: first + 1) == flight.kind)
        precondition(schedule.claim(launchedAt: first, at: first + 1) == nil)
        if flight.kind.duration > 0 {
            let deadline = first + 1 + flight.kind.duration
            precondition(schedule.isActive(flight.kind, at: deadline - 0.001))
            precondition(!schedule.isActive(flight.kind, at: deadline))
        }
        let next = schedule.nextLaunch!
        schedule.clearForTransition()
        precondition(schedule.active == nil && schedule.flight == nil && schedule.nextLaunch == next)
        schedule.update(at: next, mode: .endless, stage: .hard, using: &random)
        precondition(schedule.flight?.kind != flight.kind)
        schedule.update(at: next + FlyByFlight.duration + 0.01, mode: .endless, stage: .hard, using: &random)
        precondition(schedule.flight == nil && schedule.active == nil)

        var blitz = FlyBySchedule()
        blitz.update(at: 0, mode: .blitz, stage: .opening, using: &random)
        var collected = Set<FlyByBonus>()
        for _ in 0..<2 {
            let due = blitz.nextLaunch!
            blitz.update(at: due, mode: .blitz, stage: .opening, using: &random)
            let offered = blitz.flight!
            let power = blitz.claim(launchedAt: offered.launchedAt, at: due + 2)!
            collected.insert(power)
        }
        precondition(collected == [.extraTime, .frenzy])
        precondition(FlyByBonus.available(in: .daily, stage: .opening).isEmpty)
    }

    private static func checkClock() {
        var clock = PlayClock()
        clock.advance(to: 0)
        clock.advance(to: 10)
        clock.freezeProgress(seconds: FlyByBonus.freeze.duration)
        clock.advance(to: 11)
        precondition(clock.progressFrozen && clock.elapsed == 10 && clock.activeTime == 11 && clock.time == 11)
        clock.suspend()
        clock.advance(to: 90)
        precondition(clock.freezeLeft == 2.5 && clock.activeTime == 11)
        clock.resume()
        clock.advance(to: 100)
        clock.advance(to: 102.5)
        precondition(!clock.progressFrozen && clock.elapsed == 10 && clock.time == 13.5)
        clock.advance(to: 103)
        precondition(clock.elapsed == 10.5 && clock.activeTime == 14)
        clock.beginPreparation()
        clock.advance(to: 104)
        precondition(clock.preparing && clock.activeTime == 14)
    }

    private static func checkRewards() {
        var blitz = BlitzRound()
        precondition(blitz.collectTimeBonus(at: 119))
        precondition(blitz.remaining(at: 119) == 6 && blitz.fever == 0 && blitz.bonusSeconds == 5)
        precondition(!blitz.collectTimeBonus(at: 125))
        blitz.recordResolution(multiplier: 2, elapsed: 124)
        precondition(blitz.bonusSeconds == 5.5 && blitz.fever == 1)

        var scoring = RoundScoring(mode: .blitz)
        precondition(scoring.resolve(sizes: [3], at: 0, frenzy: true) == 900)
        precondition(scoring.lastMatchPoints(for: 3) == 900 && scoring.multiplier == 1)
        precondition(scoring.resolve(sizes: [4], cleared: 2, at: 1, frenzy: true) == 5400)
        precondition(scoring.multiplier == 2 && scoring.lastScoreBoost == 3)
        precondition(scoring.resolve(sizes: [5], cleared: 1, at: 2, frenzy: true) == 28_800)
        precondition(scoring.resolve(sizes: [3], at: 6) == 300 && scoring.lastScoreBoost == 1)

        var daily = RoundScoring(mode: .daily)
        precondition(daily.resolve(sizes: [3], at: 0, frenzy: true) == 300)
        precondition(daily.resolve(sizes: [1], at: 1, megaWipeout: true) == 0)
        let ids = (1...15).map { BlockID(rawValue: UInt64($0)) }
        let groups = FlyByBonus.wipeoutGroups(ids: Array(ids.reversed()), color: .coral)
        precondition(groups == [ids])
        precondition(FlyByBonus.wipeoutGroups(ids: [], color: .mint).isEmpty)
        var endless = RoundScoring()
        precondition(endless.resolve(sizes: [], at: 0, megaWipeout: true) == 0)
        precondition(endless.resolve(sizes: [1], at: 0, megaWipeout: true) == 5300)
        precondition(endless.resolve(sizes: [15], at: 10, megaWipeout: true) == 9500)
        precondition(MatchReward(sizes: [1], multiplier: 1, megaWipeout: true).boardClear)
        precondition(FlyByBonus.liftSpeed(top: 500, dangerLine: 500) == 0)
        precondition(FlyByBonus.liftSpeed(top: 0, dangerLine: 500) == 135)
    }
}
