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
        checkRecolor()
        print("PASS Fly-by eligibility, paths, single claims, timed powers, pause, scoring and Daily isolation")
    }

    private static func checkSchedule() {
        precondition(FlyByBonus.freeze.duration == 5)
        precondition(FlyByBonus.frenzy.duration == 7 && FlyByBonus.extraSeconds == 5)
        precondition(FlyByFlight.duration == 3.4)
        var random = Seeded()
        var schedule = FlyBySchedule()
        for time in [0.0, 40, 200, 900] {
            schedule.update(at: time, mode: .daily, profile: .at(elapsed: 800), using: &random)
            precondition(schedule.nextLaunch == nil && schedule.flight == nil && schedule.active == nil)
        }
        precondition(random.value == 42)
        var opening = FlyBySchedule()
        opening.update(at: 0, mode: .endless, profile: .initial, using: &random)
        precondition(opening.nextLaunch == nil && random.value == 42)
        for _ in 0..<64 {
            var replay = FlyBySchedule()
            for t in 0...80 {
                let seconds = Double(t)
                replay.update(at: seconds, mode: .endless, profile: .at(elapsed: seconds), using: &random)
                if let drop = replay.flight {
                    precondition(drop.kind == .wipeout && (60...80).contains(t))
                    break
                }
                precondition(t < 80)
            }
        }
        var early = FlyBySchedule()
        for t in 0...80 {
            early.update(at: Double(t), mode: .endless, profile: .at(elapsed: Double(t)), offerStar: true, using: &random)
            if let drop = early.flight {
                precondition(drop.kind == .star && (60...76).contains(t))
                precondition(early.claim(launchedAt: drop.launchedAt, at: Double(t)) == .star)
                break
            }
            precondition(t < 80)
        }
        precondition(FlyByBonus.available(in: .endless, profile: .at(elapsed: 60)) == [.wipeout])
        precondition(FlyByBonus.interval(in: .endless, profile: .at(elapsed: 59.99)) == nil)
        precondition(FlyByBonus.interval(in: .endless, profile: .at(elapsed: 200)) == (40.0...55.0))
        precondition(FlyByBonus.available(in: .endless, profile: .at(elapsed: 374.99)) == [.wipeout])
        precondition(FlyByBonus.interval(in: .endless, profile: .at(elapsed: 375)) == (35.0...48.0))
        precondition(FlyByBonus.available(in: .endless, profile: .at(elapsed: 375)) == [.wipeout, .freeze])
        precondition(FlyByBonus.interval(in: .endless, profile: .at(elapsed: 800)) == (26.0...36.0))
        precondition(FlyByBonus.interval(in: .blitz, profile: .initial) == (30.0...45.0))
        schedule.update(at: 200, mode: .endless, profile: .at(elapsed: 200), using: &random)
        let first = schedule.nextLaunch!
        precondition((40...55).contains(first - 200))
        schedule.update(at: first - 0.01, mode: .endless, profile: .at(elapsed: 200), using: &random)
        precondition(schedule.flight == nil)
        schedule.update(at: first, mode: .endless, profile: .at(elapsed: first), using: &random)
        let flight = schedule.flight!
        precondition(flight.kind == .wipeout)
        let start = flight.position(at: first, width: 360, height: 640, still: false)
        let middle = flight.position(at: first + FlyByFlight.duration / 2, width: 360, height: 640, still: false)
        let end = flight.position(at: first + FlyByFlight.duration, width: 360, height: 640, still: false)
        precondition(abs(middle.x - 180) < 0.001 && middle.y > start.y)
        precondition((start.x < 0 && end.x > 360) || (end.x < 0 && start.x > 360))
        let tangent = flight.tangent(at: first + FlyByFlight.duration / 2, width: 360, height: 640)
        precondition(abs(tangent.y) < 0.001 && tangent.x == (flight.leftToRight ? 436 : -436))
        precondition(schedule.claim(launchedAt: first - 1, at: first + 1) == nil)
        precondition(schedule.claim(launchedAt: first, at: first + FlyByFlight.duration) == nil)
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
        schedule.update(at: next, mode: .endless, profile: .at(elapsed: 800), using: &random)
        precondition(schedule.flight?.kind != flight.kind)
        schedule.update(at: next + FlyByFlight.duration + 0.01, mode: .endless, profile: .at(elapsed: 800), using: &random)
        precondition(schedule.flight == nil && schedule.active == nil)

        var allEndless = FlyBySchedule()
        allEndless.update(at: 0, mode: .endless, profile: .at(elapsed: 375), using: &random)
        var powers = Set<FlyByBonus>()
        for _ in 0..<30 {
            let due = allEndless.nextLaunch!
            allEndless.update(at: due, mode: .endless, profile: .at(elapsed: 375), using: &random)
            let power = allEndless.claim(launchedAt: due, at: due + 1)!
            powers.insert(power)
            let stop = power == .freeze
            precondition(allEndless.blocksSpawning(at: due + 1) == stop)
            precondition(!allEndless.blocksSpawning(at: due + 1 + power.duration))
        }
        precondition(powers == [.wipeout, .freeze])

        var blitz = FlyBySchedule()
        blitz.update(at: 0, mode: .blitz, profile: .initial, using: &random)
        var collected = Set<FlyByBonus>()
        for _ in 0..<2 {
            let due = blitz.nextLaunch!
            blitz.update(at: due, mode: .blitz, profile: .initial, using: &random)
            let offered = blitz.flight!
            let power = blitz.claim(launchedAt: offered.launchedAt, at: due + 2)!
            collected.insert(power)
            precondition(!blitz.blocksSpawning(at: due + 2))
        }
        precondition(collected == [.extraTime, .frenzy])
        precondition(FlyByBonus.available(in: .daily, profile: .initial).isEmpty)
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
        precondition(clock.freezeLeft == 4 && clock.activeTime == 11)
        clock.resume()
        clock.advance(to: 100)
        clock.advance(to: 104)
        precondition(!clock.progressFrozen && clock.elapsed == 10 && clock.time == 15)
        clock.advance(to: 104.5)
        precondition(clock.elapsed == 10.5 && clock.activeTime == 15.5)
        clock.beginPreparation()
        clock.advance(to: 105.5)
        precondition(clock.preparing && clock.activeTime == 15.5 && clock.presentationTime == 16.5)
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
        precondition(daily.resolve(sizes: [1], at: 1) == 0)
        var endless = RoundScoring()
        precondition(endless.resolve(sizes: [], at: 0) == 0)
        precondition(endless.resolve(sizes: [1], at: 0) == 0)
        precondition(!MatchReward(sizes: [1], multiplier: 1).boardClear)
        precondition(MatchReward(sizes: [5], multiplier: 1).boardClear)
    }

    private static func checkRecolor() {
        let ids = (1...6).map { BlockID(rawValue: UInt64($0)) }
        func pose(_ index: Int, _ x: Double, _ y: Double) -> MatchPose {
            MatchPose(id: ids[index], color: .coral, center: PlayVector(x: x, y: y),
                      angle: 0, resting: true)
        }
        let bottom = [pose(0, 36, 35), pose(1, 100, 35), pose(2, 164, 35)]
        let separated = [pose(3, 36, 300), pose(4, 100, 300), pose(5, 164, 300)]
        var scanner = RestingMatchScanner()
        let baseline = scanner.scan(poses: bottom + separated, physicalEdges: [], at: 0)!
        precondition(baseline.count == 2 && baseline.allSatisfy { $0.count == 3 })
        var gate = RecolorMatchGate()
        var fuse = ClusterFuse()
        gate.begin(components: baseline)
        let waiting = gate.eligible(baseline)
        precondition(waiting.isEmpty)
        precondition(fuse.inspect(components: waiting, at: 1).ready.isEmpty)

        // The same resting cluster stays intact even after its normal fuse time.
        precondition(gate.eligible(baseline).isEmpty)
        gate.release(ids[0])
        let released = gate.eligible(baseline)
        precondition(released == [Array(ids.prefix(3))])
        precondition(fuse.inspect(components: released, at: 2).ready.isEmpty)
        precondition(fuse.inspect(components: released, at: 2.31).ready == released)
        precondition(!MatchReward(sizes: released.map(\.count), multiplier: 1).boardClear)

        // A previously disconnected block can join a waiting cluster naturally.
        gate.begin(components: baseline)
        let moved = bottom + [pose(3, 36, 99), pose(4, 100, 300), pose(5, 164, 300)]
        let connected = scanner.scan(poses: moved, physicalEdges: [], at: 3)!
        precondition(gate.eligible(connected) == [Array(ids.prefix(4))])
        // Retirement and a fresh board cannot retain a stale conversion gate.
        for id in ids { gate.remove(id) }
        precondition(gate.eligible(baseline) == baseline)
    }
}
