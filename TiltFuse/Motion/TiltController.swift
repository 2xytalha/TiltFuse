import CoreMotion
import Foundation

@MainActor
final class TiltController {
    struct Sample {
        let acceleration: Double
        let timestamp: Double
    }

    private let motion = CMMotionManager()
    private var active = false
    private var baseline = TiltBaseline()
    private var lastTimestamp: Double?
    private(set) var sample: Sample?
    private(set) var gravityX: Double?
    var sensitivity = 1.0

    func resume() {
        guard !active, motion.isDeviceMotionAvailable else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 60.0
        motion.startDeviceMotionUpdates()
        active = true
    }

    func suspend() {
        active = false
        sample = nil
        gravityX = nil
        lastTimestamp = nil
        if motion.isDeviceMotionActive { motion.stopDeviceMotionUpdates() }
    }

    func recenter() {
        baseline = TiltBaseline()
        gravityX = nil
    }

    func update() {
        guard active, let motionSample = motion.deviceMotion,
              ProcessInfo.processInfo.systemUptime - motionSample.timestamp < 0.25 else {
            sample = nil
            gravityX = nil
            return
        }
        guard motionSample.timestamp != lastTimestamp else { return }
        lastTimestamp = motionSample.timestamp
        let a = motionSample.userAcceleration
        let magnitude = sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
        let x = motionSample.gravity.x
        guard magnitude.isFinite, x.isFinite else {
            sample = nil
            gravityX = nil
            return
        }
        baseline.observe(gravityX: x, acceleration: magnitude)
        sample = Sample(acceleration: magnitude, timestamp: motionSample.timestamp)
        gravityX = baseline.offset(gravityX: x, sensitivity: sensitivity)
    }
}
