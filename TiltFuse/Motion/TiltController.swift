import CoreMotion
import Foundation

/// Poll fused device gravity from the scene's main-thread update; no
/// callback modifies SpriteKit nodes or crosses actor boundaries.
@MainActor
final class TiltController {
    private let motion = CMMotionManager()
    private var active = false

    func resume() {
        guard !active, motion.isDeviceMotionAvailable else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 60.0
        motion.startDeviceMotionUpdates()
        active = true
    }

    func suspend() {
        active = false
        if motion.isDeviceMotionActive { motion.stopDeviceMotionUpdates() }
    }

    func gravityX() -> Double? {
        guard active, let sample = motion.deviceMotion,
              ProcessInfo.processInfo.systemUptime - sample.timestamp < 0.5 else { return nil }
        return sample.gravity.x
    }
}
