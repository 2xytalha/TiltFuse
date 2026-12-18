import Foundation

enum ProgressionChecks {
    private static func checkStages() {
        var cues = StageSignals()
        func event(_ t: Double) -> StageSignals.Event? {
            cues.advance(.at(elapsed: t), elapsed: t)
        }
        precondition(event(0) == .intro)
        precondition(event(19.999) == nil)
        precondition(event(20) == nil)
        precondition(event(199.99) == nil)
        precondition(event(200) == .transition(.medium))
        precondition(event(201) == nil)
        precondition(event(799.99) == nil)
        precondition(event(800) == .transition(.hard))
        precondition(event(820) == nil)
        precondition(event(824.99) == nil)
        precondition(event(825) == .reminder)
        precondition(event(825) == nil)
        precondition(event(840) == nil)
        precondition(event(850) == .reminder)
        precondition(event(860) == nil)
        precondition(event(875) == .reminder)
        precondition(event(880) == nil)
        precondition(event(900) == nil)
        precondition(event(900.01) == nil)
        precondition(event(920) == nil)
        precondition(event(925) == .reminder)

        // Exercise all 81 levels twice on each boundary, including the
        // repeated timestamp while survival time is frozen in preparation.
        var run = StageSignals()
        var transitions: [Int] = []
        for second in 0...1_620 {
            let time = Double(second)
            let level = DifficultyProfile.at(elapsed: time)
            let signal = run.advance(level, elapsed: time)
            if case .some(.transition(_)) = signal { transitions.append(second) }
            if second > 0 && second <= 1_600 && second.isMultiple(of: 20)
                && second != 200 && second != 800 {
                precondition(signal == nil)
            }
            precondition(run.advance(level, elapsed: time) == nil)
        }
        precondition(transitions == [200, 800])
        print("PASS exactly two preparations per round and silent ordinary levels")
    }

    private static func checkPreparation() {
        var clock = PlayClock()
        clock.advance(to: 0)
        clock.advance(to: 20)
        clock.beginPreparation()
        clock.advance(to: 21)
        precondition(clock.preparing && clock.preparationLeft == 3.5 && clock.elapsed == 20)
        clock.suspend()
        clock.advance(to: 100)
        clock.resume()
        clock.advance(to: 200)
        precondition(clock.preparationLeft == 3.5)
        clock.advance(to: 203.75)
        precondition(!clock.preparing && clock.elapsed == 20.25 && clock.time == 20.25 && clock.presentationTime == 24.75)
        print("PASS survival and physics clocks exclude breaks and manual pauses")
    }

    static func run() {
        checkStages()
        checkPreparation()
        let initial = DifficultyProfile.initial
        precondition(DifficultyProfile.at(elapsed: 0) == initial && initial.palette.count == 3)
        precondition(DifficultyProfile.at(elapsed: 19.999).level == 1)
        precondition(initial.spawnInterval == 1.28)
        var profile = initial
        for level in 2...DifficultyProfile.maximumLevel {
            guard let goal = profile.nextGoal else { preconditionFailure("Missing goal") }
            let time = Double(goal.seconds)
            precondition(goal.level == level && goal.seconds == (level - 1) * 20)
            precondition(goal.remaining(at: goal.seconds - 1) == 1 && goal.remaining(at: goal.seconds) == 0)
            precondition(DifficultyProfile.at(elapsed: time - 0.001) == profile)
            let next = DifficultyProfile.at(elapsed: time)
            precondition(next.level == level && goal.factor == ScoreFactor(level: level, chain: 1))
            precondition(goal.factor.tenths == level + 9)
            precondition(next.spawnInterval < profile.spawnInterval)
            precondition(next.startingSpeed > profile.startingSpeed)
            precondition(next.acceleration > profile.acceleration)
            precondition(next.maximumSpeed > profile.maximumSpeed)
            let oldSpeed = SpawnCadence.approachSpeed(distanceFallen: 250, clearance: 290, difficulty: profile)
            let newSpeed = SpawnCadence.approachSpeed(distanceFallen: 250, clearance: 290, difficulty: next)
            precondition(newSpeed >= oldSpeed)
            profile = next
        }
        let highest = DifficultyProfile.at(elapsed: 10_000)
        precondition(highest == profile && highest.nextGoal == nil)
        precondition(abs(highest.spawnInterval - 0.36) < 0.000001)
        precondition(highest.maximumSpeed == 1285 && highest.startingSpeed == 610)
        let late = DifficultyProfile.at(elapsed: 1200)
        precondition(late.level == 61 && late.maximumIncoming == 3)
        precondition(DifficultyProfile.at(elapsed: 799).maximumIncoming == 2)
        precondition(DifficultyProfile.at(elapsed: 1080).spawnInterval < 0.70)

        var scoring = RoundScoring()
        let second = DifficultyProfile.at(elapsed: 20)
        precondition(scoring.resolve(sizes: [3], at: 20, difficulty: second) == 330)
        let batch = scoring.resolve(sizes: [3, 4], cleared: 2, at: 21, difficulty: second)
        precondition(batch == 2510 && scoring.lastFactor.tenths == 21)
        precondition(batch == scoring.lastFactor.points(for: 3) + scoring.lastFactor.points(for: 4) + 200)
        scoring.resetChain()
        precondition(scoring.multiplier == 1 && scoring.bestCombo == 2 && scoring.score == 2840)
        precondition(scoring.resolve(sizes: [5], at: 21.5, difficulty: second) == 6650)
        precondition(scoring.score == 9490 && DifficultyProfile.at(elapsed: 21.5) == second)
        print("PASS time-only level targets, score preservation, level factors and speed cap")

        precondition(highest.palette == [.mint, .coral, .violet, .honey, .blue, .rose, .green, .orange, .lime, .indigo, .ice])
        precondition(Set(highest.palette) == Set(BlockColor.allCases))
        for (index, step) in [2, 5, 10, 20, 32, 42, 56, 70].enumerated() {
            let seconds = Double(step * 20)
            let unlocked = DifficultyProfile.at(elapsed: seconds).palette
            precondition(unlocked.count == index + 4)
            precondition(DifficultyProfile.at(elapsed: seconds - 1).palette == Array(unlocked.dropLast()))
        }
        var random = SystemRandomNumberGenerator()
        for _ in 0..<100 {
            let colors = DifficultyProfile.starterColors(using: &random)
            precondition(colors.count == 4 && Set(colors) == Set(initial.palette))
            precondition(initial.palette.allSatisfy { color in colors.filter { $0 == color }.count <= 2 })
        }
        print("PASS starter colors, no starter triple, timed fourth through eleventh color unlocks")

        var cadence = SpawnCadence()
        precondition(!cadence.takeSlot(at: 1.1, difficulty: initial))
        precondition(!cadence.takeSlot(at: 1.1, incomingCount: 3, difficulty: late))
        precondition(cadence.takeSlot(at: 1.1, incomingCount: 1, difficulty: late))
        precondition(!cadence.takeSlot(at: 1.1, incomingCount: 1, difficulty: late))
        precondition(!cadence.takeSlot(at: 1.5, incomingCount: 1, difficulty: late))
        precondition(cadence.takeSlot(at: 2.0, incomingCount: 1, difficulty: late))
        precondition(!cadence.takeSlot(at: 3.0, incomingCount: 3, difficulty: late))
        precondition(cadence.takeSlot(at: 3.0, incomingCount: 1, difficulty: late))
        precondition(!cadence.takeSlot(at: 3.0, incomingCount: 1, difficulty: late))
        var restarted = SpawnCadence()
        precondition(restarted.takeSlot(at: 1.28, difficulty: initial))
        print("PASS paced single spawn slots with at most three overlapping descents")

        var clock = PlayClock()
        clock.advance(to: 100)
        clock.advance(to: 119)
        clock.suspend()
        clock.resume()
        clock.advance(to: 1_000)
        precondition(DifficultyProfile.at(elapsed: clock.elapsed).level == 1)
        clock.advance(to: 1_001)
        precondition(DifficultyProfile.at(elapsed: clock.elapsed).level == 2)
        print("PASS pause time excluded from difficulty")
    }
}
