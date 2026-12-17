import Foundation

enum CeilingChecks {
    static func run() {
        var health = RoundLives()
        precondition(health.remaining == 5 && !health.isGameOver)
        for remaining in stride(from: 4, through: 0, by: -1) {
            precondition(health.lose() && health.remaining == remaining)
        }
        precondition(health.isGameOver && !health.lose())
        health = RoundLives()
        precondition(health.remaining == 5)
        print("PASS five lives, game over at zero, reset restores lives")

        let a = BlockID(rawValue: 1), b = BlockID(rawValue: 2)
        var hazard = CeilingHazard()
        precondition(!hazard.inspect(touching: [], impacts: [], at: 0))
        precondition(hazard.inspect(touching: [a,b], impacts: [a,b], at: 1))
        precondition(!hazard.inspect(touching: [a,b], impacts: [a], at: 1.01))
        precondition(!hazard.inspect(touching: [a,b], impacts: [], at: 3.99))
        precondition(hazard.inspect(touching: [a,b], impacts: [], at: 4.01))
        precondition(!hazard.inspect(touching: [], impacts: [], at: 4.10))
        precondition(!hazard.inspect(touching: [], impacts: [a], at: 4.2))
        precondition(hazard.inspect(touching: [], impacts: [a], at: 5.1))
        precondition(!hazard.inspect(touching: [], impacts: [], at: 5.2))
        precondition(hazard.inspect(touching: [b], impacts: [], at: 6.2))
        print("PASS simultaneous roof contact, cooldown, transient impact and sustained pile penalty")

        for height in [600.0, 740.0] {
            let boundary = CeilingLayout.dangerY(height: height)
            let spawn = CeilingLayout.spawnY(height: height)
            precondition(spawn + BlockLayout.side/2 < CeilingLayout.ceilingY(height: height))
            precondition(CeilingLayout.touching(center: .init(x: 180, y: boundary-BlockLayout.side/2), angle: 0, height: height))
            precondition(!CeilingLayout.touching(center: .init(x: 180, y: boundary-BlockLayout.side/2-5), angle: 0, height: height))
            precondition(CeilingLayout.touching(center: .init(x: 180, y: boundary-BlockLayout.side/2-4), angle: .pi/4, height: height))
        }
        precondition(SpawnCadence.safetyCapacity(width: 360, height: 740)>36)
        print("PASS rotated danger line geometry, safe spawn below physical ceiling and tall-board capacity")
    }
}
