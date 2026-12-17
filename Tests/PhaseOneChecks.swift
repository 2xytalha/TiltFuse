import Foundation

enum PhaseOneChecks {
    static func run() {
        var rescue = EndlessRescue()
        let palette: [BlockColor] = [.mint, .coral, .violet, .honey]
        rescue.observe(fill: 0.69, pairColors: [.mint])
        precondition(rescue.remainingSpawns == 0)
        rescue.observe(fill: 0.70, pairColors: [.mint])
        precondition(rescue.remainingSpawns == 2)
        rescue.observe(fill: 0.75, pairColors: [.coral])
        precondition(rescue.color(forSuccessfulSpawn: palette, roll: 0.28) == .mint)
        precondition(rescue.color(forSuccessfulSpawn: palette, roll: 0.28) == .mint)
        rescue.observe(fill: 0.91, pairColors: [.mint])
        precondition(rescue.color(forSuccessfulSpawn: palette, roll: 0.28) == .coral)
        rescue.observe(fill: 0.65, pairColors: [])
        rescue.observe(fill: 0.71, pairColors: [.mint])
        precondition(rescue.remainingSpawns == 2)
        let outline = ContactGeometry.corners(center: .zero, angle: .pi / 4)
        precondition(abs(EndlessRescue.areaBelow(outline, line: 0) * 2
                         - EndlessRescue.areaBelow(outline, line: 60)) < 0.0001)
        print("PASS rescue threshold, two weighted spawns, 65 percent reset and rotated area")

        let delta = 1.0 / 60
        precondition(ColorMagnet.correction(gap: 7, relativeClosingSpeed: 0, captured: false, delta: delta) > 0)
        precondition(ColorMagnet.correction(gap: 22, relativeClosingSpeed: 0, captured: false, delta: delta) == 0)
        precondition(ColorMagnet.correction(gap: 38, relativeClosingSpeed: -200, captured: true, delta: delta) == 0)
        let correction = ColorMagnet.correction(gap: 9, relativeClosingSpeed: -200, captured: true, delta: delta)
        precondition(correction > 96 && correction <= ColorMagnet.maximumCorrection)
        precondition(ColorMagnet.correction(gap: 9, relativeClosingSpeed: 500, captured: true, delta: delta) == 0)
        print("PASS short-range magnet, fast throw preservation, and rebound braking")

        var shake = ShakeCooldown()
        precondition(!shake.observe(acceleration: 1.5, at: 0))
        precondition(!shake.observe(acceleration: 1.8, at: 0.05))
        precondition(!shake.observe(acceleration: 0.2, at: 0.15))
        precondition(shake.observe(acceleration: 1.6, at: 0.25))
        precondition(shake.remaining(at: 0.25) == 8)
        shake.clearGesture()
        precondition(!shake.trigger(at: 8.24))
        precondition(shake.trigger(at: 8.25))
        var baseline = TiltBaseline()
        for _ in 0..<20 { baseline.observe(gravityX: 0.3, acceleration: 0.2) }
        precondition(baseline.offset(gravityX: 0.3, sensitivity: 1) == nil)
        for _ in 0..<12 { baseline.observe(gravityX: 0.3, acceleration: 0.02) }
        precondition(abs(baseline.offset(gravityX: 0.3, sensitivity: 1) ?? 1) < 0.0001)
        let gentle = baseline.offset(gravityX: 0.5, sensitivity: 0.7) ?? 0
        let strong = baseline.offset(gravityX: 0.5, sensitivity: 1.35) ?? 0
        precondition(gentle > 0 && strong > gentle)
        print("PASS two-peak shake, shared cooldown and stable tilt calibration")

        let velocity = PlayVector(x: 350, y: 0)
        let corrected = AimAssist.corrected(velocity, toward: .init(x: 70, y: 40))
        precondition(abs(corrected.length - velocity.length) < 0.0001)
        precondition(abs(atan2(corrected.y, corrected.x) - 4 * .pi / 180) < 0.0001)
        let target = MatchPose(id: BlockID(rawValue: 2), color: .mint,
                               center: .init(x: 240, y: 100), angle: 0, resting: true)
        let blocker = MatchPose(id: BlockID(rawValue: 3), color: .coral,
                                center: .init(x: 150, y: 100), angle: 0, resting: true)
        let origin = PlayVector(x: 55, y: 100)
        precondition(AimAssist.approach(from: origin, velocity: velocity, acceleration: .zero,
            width: 360, ceiling: 590, obstacles: [target], targets: [target.id])?.target == target.id)
        precondition(AimAssist.approach(from: origin, velocity: velocity, acceleration: .zero,
            width: 360, ceiling: 590, obstacles: [target, blocker], targets: [target.id]) == nil)
        print("PASS late aim target, obstacle rejection, 4-degree cap, and preserved speed")
    }
}
