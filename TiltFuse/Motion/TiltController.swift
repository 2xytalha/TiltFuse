import CoreMotion
import UIKit

@MainActor
final class TiltController {
    private let motion = CMMotionManager()
    private var active = false
    private var baseline = TiltBaseline()
    private var lastTimestamp: Double?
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
        gravityX = nil
        lastTimestamp = nil
        if motion.isDeviceMotionActive { motion.stopDeviceMotionUpdates() }
    }

    func recenter() {
        baseline = TiltBaseline()
        gravityX = nil
    }

    private var axis = TiltAxis.upright

    func update(in window: UIWindow?) {
        guard active, let motionSample = motion.deviceMotion,
              ProcessInfo.processInfo.systemUptime - motionSample.timestamp < 0.25 else {
            gravityX = nil
            return
        }
        guard motionSample.timestamp != lastTimestamp else { return }
        lastTimestamp = motionSample.timestamp
        if let scene = window?.windowScene {
            let orientation: UIInterfaceOrientation
            if #available(iOS 26.0, *) {
                orientation = scene.effectiveGeometry.interfaceOrientation
            } else {
                orientation = scene.interfaceOrientation
            }
            let next: TiltAxis
            switch orientation {
            case .portrait: next = .upright
            case .portraitUpsideDown: next = .inverted
            case .landscapeLeft: next = .homeLeft
            case .landscapeRight: next = .homeRight
            default: next = axis
            }
            if next != axis {
                axis = next
                recenter()
            }
        }
        let a = motionSample.userAcceleration
        let magnitude = sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
        let x = axis.horizontal(x: motionSample.gravity.x, y: motionSample.gravity.y)
        guard magnitude.isFinite, x.isFinite else {
            gravityX = nil
            return
        }
        baseline.observe(gravityX: x, acceleration: magnitude)
        gravityX = baseline.offset(gravityX: x, sensitivity: sensitivity)
    }
}
