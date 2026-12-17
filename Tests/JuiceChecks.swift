import Foundation

enum JuiceChecks {
    static func run() {
        precondition(abs(JuiceTuning.gravity - (-7.056)) < 0.00001)
        print("PASS preserved 28 percent gravity reduction for thrown and landed blocks")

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

        precondition(JuiceTuning.popLevel(blockCount: 4,multiplier: 1)==1)
        let latestShardDeath = Double(JuiceTuning.particlesPerBlock) / JuiceTuning.shardBirthRate
            + JuiceTuning.shardLifetime + JuiceTuning.shardLifetimeRange
        precondition(latestShardDeath < JuiceTuning.shardCleanupTime)
        precondition((0.3...0.4).contains(JuiceTuning.shardCleanupTime))

        var shake = CameraShake()
        shake.begin(level: 0,reduceMotion: false)
        precondition(shake.advance(by: 0.012) == .zero)
        shake.begin(level: 1,reduceMotion: false)
        let small = shake.advance(by: 0.012)
        precondition(small.length>0)
        shake.begin(level: 2,reduceMotion: false)
        precondition(shake.amplitude <= 4.5 && shake.duration == 0.15)
        precondition(shake.advance(by: 0.149).length > 0)
        precondition(shake.advance(by: 0.001) == .zero)
        shake.begin(level: 2,reduceMotion: false)
        for _ in 0..<40 {
            let offset = shake.advance(by: 1.0/120)
            precondition(abs(offset.x)<=4.5 && abs(offset.y)<=4.5*0.65)
        }
        precondition(shake.advance(by: 1) == .zero)
        shake.begin(level: 2,reduceMotion: true)
        precondition(shake.advance(by: 0.01) == .zero)
        precondition(JuiceTuning.reducedParticlesPerBlock<JuiceTuning.particlesPerBlock)
        print("PASS bounded camera shake, exact recenter and reduced motion")
    }
}
