import Foundation

enum TiltChecks {
    static func run() {
        var tilt = TiltPhysics()
        precondition(tilt.gravity == .init(x: 0, y: JuiceTuning.gravity))
        tilt.update(gravityX: 0.025, delta: 1.0/60)
        precondition(tilt.tilt == 0)
        tilt.update(gravityX: 0.6, delta: 1.0/60)
        precondition(tilt.gravity.x > 0 && tilt.tilt < 0.3)
        for _ in 0..<120 { tilt.update(gravityX: 0.8, delta: 1.0/60) }
        let right = tilt.gravity
        precondition(right.x > 6 && right.y < -3)
        precondition(abs(right.length + JuiceTuning.gravity) < 0.0001)
        let mid = tilt.incomingHorizontalSpeed(verticalSpeed: 400, previous: 0,
            centerX: 180, width: 360, delta: 1.0/60)
        precondition(mid > 0 && mid < 265)
        precondition(tilt.incomingHorizontalSpeed(verticalSpeed: 400, previous: 200,
            centerX: 360-BlockLayout.side/2, width: 360, delta: 1.0/60) == 0)
        for _ in 0..<120 { tilt.update(gravityX: -0.8, delta: 1.0/60) }
        precondition(abs(tilt.gravity.x + right.x) < 0.0001)
        precondition(abs(tilt.gravity.y - right.y) < 0.0001)
        precondition(tilt.incomingHorizontalSpeed(verticalSpeed: 400, previous: 0,
            centerX: 180, width: 360, delta: 1.0/60) < 0)
        precondition(tilt.incomingHorizontalSpeed(verticalSpeed: 400, previous: -200,
            centerX: BlockLayout.side/2, width: 360, delta: 1.0/60) == 0)
        for _ in 0..<120 { tilt.update(gravityX: nil, delta: 1.0/60) }
        precondition(abs(tilt.gravity.x) < 0.0001 && abs(tilt.gravity.y-JuiceTuning.gravity)<0.0001)
        tilt.update(gravityX: .nan, delta: 1.0/60)
        precondition(tilt.gravity.x.isFinite && tilt.gravity.y.isFinite)
        print("PASS portrait tilt sign, smoothing, dead zone, stable gravity magnitude, incoming wall steering and no-sensor fallback")
    }
}
