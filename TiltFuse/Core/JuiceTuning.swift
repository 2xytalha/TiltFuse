import Foundation

enum JuiceTuning {
    // Preserve launch impulses and the existing physics-world clock.
    static let descentScale = 0.72
    static let gravity = -9.8 * descentScale

    static let audioVoiceCapacity = 24
    static let particlePoolCapacity = 48
    static let particlesPerBlock = 14
    static let reducedParticlesPerBlock = 5
    static let shardBirthRate = 1_200.0
    static let shardLifetime = 0.31
    static let shardLifetimeRange = 0.04
    static let shardCleanupTime = 0.38
    static let shakeDuration = 0.15

    // Strength follows the actual release speed and velocity change.
    // A resting release is silent, even if the follower was still moving.
    static func throwLevel(speed: Double, deltaSpeed: Double) -> Int? {
        guard speed.isFinite, deltaSpeed.isFinite, speed >= 65 else { return nil }
        let strength = min(1, max(0, (0.75*speed + 0.25*max(0,deltaSpeed))/960))
        return min(5, max(0, Int(strength*6)))
    }

    static func throwIntensity(level: Int) -> Float {
        0.22 + Float(min(5,max(0,level))) * 0.12
    }

    static func popLevel(blockCount: Int, multiplier: Int) -> Int {
        if multiplier >= 3 || blockCount >= 5 { return 2 }
        if multiplier == 2 || blockCount == 4 { return 1 }
        return 0
    }
}

struct CameraShake: Sendable {
    private(set) var duration = 0.0
    private(set) var elapsed = 0.0
    private(set) var amplitude = 0.0

    mutating func begin(level: Int, reduceMotion: Bool) {
        guard !reduceMotion else { reset(); return }
        guard level > 0 else { return }
        let nextAmplitude = level == 1 ? 3.4 : 4.5
        // An overlapping burst can refresh the shake but never add amplitudes.
        amplitude = max(nextAmplitude, amplitude * max(0, 1-elapsed/max(0.001,duration)))
        duration = JuiceTuning.shakeDuration
        elapsed = 0
    }

    mutating func advance(by delta: Double) -> PlayVector {
        guard duration > 0 else { return .zero }
        elapsed += max(0,delta)
        guard elapsed < duration else { reset(); return .zero }
        let remaining = 1-elapsed/duration
        let envelope = remaining*remaining
        return PlayVector(x: sin(elapsed*2*Double.pi*22)*amplitude*envelope,
                          y: sin(elapsed*2*Double.pi*29)*amplitude*envelope*0.65)
    }

    mutating func reset() {
        duration = 0
        elapsed = 0
        amplitude = 0
    }
}
