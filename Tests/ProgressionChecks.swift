import Foundation

enum ProgressionChecks {
    static func run() {
        let initial = DifficultyProfile.at(score: 0, elapsed: 0)
        precondition(initial == .initial && initial.palette.count == 3)
        precondition(DifficultyProfile.at(score: 2_499, elapsed: 29.999).level == 1)
        precondition(DifficultyProfile.at(score: 2_500, elapsed: 0).level == 2)
        precondition(DifficultyProfile.at(score: 0, elapsed: 30).level == 2)
        precondition(DifficultyProfile.at(score: 2_500, elapsed: 30).level == 2)
        precondition(DifficultyProfile.at(score: 0, elapsed: 90).level == 4)
        precondition(DifficultyProfile.at(score: 7_500, elapsed: 90).level == 4)
        let highest = DifficultyProfile.at(score: Int64.max, elapsed: 10_000)
        precondition(highest.level == DifficultyProfile.maximumLevel)
        precondition(highest.spawnInterval == 1)
        precondition(initial.spawnInterval == 1.65)
        for level in 2...DifficultyProfile.maximumLevel {
            let old = DifficultyProfile.at(score: Int64(level - 2) * 2_500, elapsed: 0)
            let new = DifficultyProfile.at(score: Int64(level - 1) * 2_500, elapsed: 0)
            precondition(new.spawnInterval <= old.spawnInterval)
            precondition(new.startingSpeed > old.startingSpeed)
            precondition(new.acceleration > old.acceleration)
            precondition(new.maximumSpeed > old.maximumSpeed)
            let oldSpeed = SpawnCadence.approachSpeed(distanceFallen: 250, clearance: 290, difficulty: old)
            let newSpeed = SpawnCadence.approachSpeed(distanceFallen: 250, clearance: 290, difficulty: new)
            precondition(newSpeed > oldSpeed)
        }
        print("PASS score and active-time milestones, bounded monotonic difficulty and level-dependent acceleration")

        precondition(DifficultyProfile.at(score: 4_999, elapsed: 999).palette.count == 3)
        precondition(DifficultyProfile.at(score: 5_000, elapsed: 0).palette == [.mint,.coral,.violet,.honey])
        precondition(DifficultyProfile.at(score: 12_499, elapsed: 0).palette.count == 4)
        precondition(DifficultyProfile.at(score: 12_500, elapsed: 0).palette == [.mint,.coral,.violet,.honey,.blue])
        var random = SystemRandomNumberGenerator()
        for _ in 0..<100 {
            let colors = DifficultyProfile.starterColors(using: &random)
            precondition(colors.count == 4 && Set(colors) == Set(initial.palette))
            precondition(initial.palette.allSatisfy { color in colors.filter { $0 == color }.count <= 2 })
        }
        print("PASS starter colors, no starter triple, score-only fourth and fifth color unlocks")

        var cadence = SpawnCadence()
        precondition(!cadence.takeSlot(at: 1.1, difficulty: initial))
        precondition(!cadence.takeSlot(at: 1.1, incoming: true, difficulty: highest))
        precondition(cadence.takeSlot(at: 1.1, difficulty: highest))
        precondition(!cadence.takeSlot(at: 1.1, difficulty: highest))
        precondition(!cadence.takeSlot(at: 2.0, difficulty: highest))
        precondition(cadence.takeSlot(at: 2.11, difficulty: highest))
        var restarted = SpawnCadence()
        precondition(restarted.takeSlot(at: 1.65, difficulty: initial))
        print("PASS next-slot dynamic cadence without catch-up and reset to baseline")

        var clock = PlayClock()
        clock.advance(to: 100)
        clock.advance(to: 129)
        clock.suspend()
        clock.advance(to: 1_000)
        precondition(DifficultyProfile.at(score: 0, elapsed: clock.time).level == 1)
        clock.advance(to: 1_001)
        precondition(DifficultyProfile.at(score: 0, elapsed: clock.time).level == 2)
        print("PASS pause time excluded from difficulty")
    }
}
