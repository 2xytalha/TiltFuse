enum ModeChecks {
    static func run() {
        precondition(GameMode.endless.recordKey() == "tiltfuse.highScore")
        precondition(GameMode.blitz.recordKey() != GameMode.endless.recordKey())
        let opening = GameMode.blitz.profile(at: 0)
        let finish = GameMode.blitz.profile(at: 120)
        precondition(opening.spawnInterval < DifficultyProfile.initial.spawnInterval)
        precondition(finish.spawnInterval < opening.spawnInterval)
        precondition(finish.maximumSpeed > opening.maximumSpeed)
        precondition(finish == GameMode.blitz.profile(at: 900))
        precondition(finish.level == 1 && finish.colorCount == 4 && finish.stage == .opening)
        precondition(GameMode.endless.profile(at: 900).stage == .hard)
        checkComboWindows()
        checkClockAndFever()
        checkOverflow()
        DailyChecks.run()
        print("PASS Blitz active time, Fever, overflow saves and mode isolation")
    }

    private static func checkComboWindows() {
        for (mode, window) in [(GameMode.endless, 3.0), (.blitz, 2.5), (.daily, 3.0)] {
            var scoring = RoundScoring(mode: mode)
            scoring.resolve(sizes: [3], at: 0)
            scoring.expire(at: window - 0.01)
            precondition(scoring.resolve(sizes: [3], at: window - 0.01) == 600)
            scoring.expire(at: 2 * window)
            precondition(scoring.multiplier == 1)
            var boundary = RoundScoring(mode: mode)
            boundary.resolve(sizes: [3], at: 0)
            precondition(boundary.resolve(sizes: [3], at: window) == 300)
        }
    }

    private static func checkClockAndFever() {
        var round = BlitzRound()
        var clock = PlayClock()
        clock.advance(to: 0)
        precondition(round.remaining(at: clock.elapsed) == 120)
        clock.advance(to: 118)
        clock.suspend()
        clock.advance(to: 140)
        clock.resume()
        clock.advance(to: 148)
        precondition(round.remaining(at: clock.elapsed) == 2)
        clock.hitstop(seconds: 0.25)
        clock.advance(to: 149)
        precondition(clock.time == 118.75 && round.remaining(at: clock.elapsed) == 1)

        var scoring = RoundScoring(mode: .blitz)
        for index in 0...4 {
            let time = Double(114 + index)
            scoring.resolve(sizes: [3, 4], at: time)
            round.recordResolution(multiplier: scoring.multiplier, elapsed: time)
            precondition(round.fever == index && round.bonusSeconds == Double(index) * 0.5)
        }
        var expired = round
        clock.advance(to: 150)
        expired.recordResolution(multiplier: 6, elapsed: expired.deadline)
        precondition(expired.remaining(at: expired.deadline) == 0 && expired.bonusSeconds == 2)
        precondition(expired.fever == 4)
        var partial = BlitzRound()
        partial.recordResolution(multiplier: 2, elapsed: 119.75)
        precondition(partial.deadline == 120.5 && partial.remaining(at: 120.25) == 1)
        partial.recordResolution(multiplier: 2, elapsed: 120.5)
        precondition(partial.bonusSeconds == 0.5 && partial.remaining(at: 120.5) == 0)
        round.recordResolution(multiplier: 6, elapsed: 119.99)
        precondition(round.fever == 0 && round.bonusSeconds == 7.5 && round.deadline == 127.5)
        precondition(round.remaining(at: 120.5) == 7)
        for _ in 0..<5 { round.recordResolution(multiplier: 2, elapsed: 121) }
        precondition(round.deadline == 135 && round.remaining(at: 135) == 0)
        precondition(BlitzRound().deadline == 120)
    }

    private static func checkOverflow() {
        let a = BoardOverflow.Sample(id: BlockID(rawValue: 1), resting: true, speed: 0, spin: 0)
        let b = BoardOverflow.Sample(id: BlockID(rawValue: 2), resting: true, speed: 0, spin: 0)
        let slow = BoardOverflow.Sample(id: a.id, resting: false, speed: 1, spin: -0.1)
        let moving = BoardOverflow.Sample(id: a.id, resting: false, speed: 40, spin: 0)
        let rotating = BoardOverflow.Sample(id: a.id, resting: false, speed: 0, spin: -0.5)
        var risk = BoardOverflow()
        precondition(risk.inspect([a], at: 0) == 3)
        precondition(risk.inspect([a, b], at: 1) == 2)
        risk.rescue(a.id)
        precondition(risk.inspect([moving, b], at: 3) == 1)
        precondition(risk.inspect([], at: 4) == nil)
        precondition(risk.inspect([slow], at: 5) == nil)
        precondition(risk.inspect([rotating], at: 5.1) == nil)
        precondition(risk.inspect([slow], at: 5.2) == nil)
        precondition(risk.inspect([slow], at: 5.34) == nil)
        precondition(risk.inspect([slow], at: 5.36) == 3)
        precondition(risk.inspect([slow], at: 8.36) == 0)
    }
}
