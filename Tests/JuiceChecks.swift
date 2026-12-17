import Foundation

enum JuiceChecks {
    static func run() {
        precondition(abs(JuiceTuning.gravity - (-7.056)) < 0.00001)
        let oldCap = sqrt(2.0 * 9.8 * 560 / 50)
        precondition(abs(JuiceTuning.fallSpeedLimit(unitsPerVelocity: 50)/oldCap-0.72)<0.00001)
        precondition(JuiceTuning.fallSpeedLimit(unitsPerVelocity: 0).isInfinite)
        print("PASS 28 percent gravity scale and calibrated natural-drop cap")

        precondition(JuiceTuning.throwLevel(speed: 0, deltaSpeed: 960) == nil)
        precondition(JuiceTuning.throwLevel(speed: 65, deltaSpeed: 65) == 0)
        precondition(JuiceTuning.throwLevel(speed: 960, deltaSpeed: 960) == 5)
        precondition(JuiceTuning.throwLevel(speed: .infinity, deltaSpeed: 0) == nil)
        for level in 1...5 {
            precondition(JuiceTuning.throwIntensity(level: level) > JuiceTuning.throwIntensity(level: level-1))
        }
        precondition(JuiceTuning.popLevel(blockCount: 3,multiplier: 1)==0)
        precondition(JuiceTuning.popLevel(blockCount: 3,multiplier: 2)==1)
        precondition(JuiceTuning.popLevel(blockCount: 5,multiplier: 1)==2)
        precondition(JuiceTuning.popLevel(blockCount: 3,multiplier: 3)==2)
        print("PASS release haptic levels and combo impact strength")

        var shake = CameraShake()
        shake.begin(level: 1,reduceMotion: false)
        let small = shake.advance(by: 0.012)
        precondition(small.length>0)
        shake.begin(level: 2,reduceMotion: false)
        precondition(shake.amplitude <= 5.6)
        for _ in 0..<40 {
            let offset = shake.advance(by: 1.0/120)
            precondition(abs(offset.x)<=5.6 && abs(offset.y)<=5.6*0.65)
        }
        precondition(shake.advance(by: 1) == .zero)
        shake.begin(level: 2,reduceMotion: true)
        precondition(shake.advance(by: 0.01) == .zero)
        precondition(JuiceTuning.particlePoolCapacity==12 && JuiceTuning.reducedParticlesPerBlock<JuiceTuning.particlesPerBlock)
        print("PASS bounded camera shake, exact recenter and reduced motion")
    }
}
