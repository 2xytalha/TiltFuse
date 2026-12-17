import SpriteKit

/// Reuses a bounded set of render-only emitters. No fragment has a physics body.
@MainActor
final class BurstRenderer {
    private struct Active {
        let emitter: SKEmitterNode
        let end: Double
    }
    private var available: [SKEmitterNode] = []
    private var active: [Active] = []
    private var time = 0.0

    init() {
        // White square with clipped corners. Color is supplied by the emitter.
        // SKTexture takes RGBA bytes, premultiplied for transparent corners.
        let side = 8
        var bytes = [UInt8](repeating: 255, count: side*side*4)
        for (x,y) in [(0,0),(0,7),(7,0),(7,7)] {
            let offset = (y*side+x)*4
            bytes.replaceSubrange(offset..<(offset+4), with: [0,0,0,0])
        }
        let texture = SKTexture(data: Data(bytes), size: CGSize(width: side, height: side))
        texture.filteringMode = .nearest
        for _ in 0..<JuiceTuning.particlePoolCapacity {
            let emitter = SKEmitterNode()
            emitter.particleTexture = texture
            emitter.particleColorBlendFactor = 1
            emitter.particleBlendMode = .alpha
            emitter.particleBirthRate = 0
            emitter.particleLifetime = 0.32
            emitter.particleLifetimeRange = 0.20
            emitter.particleAlpha = 1
            emitter.particleAlphaSpeed = -2.6
            emitter.particleScale = 0.72
            emitter.particleScaleRange = 0.6
            emitter.particleScaleSpeed = -1.15
            emitter.particleRotationRange = .pi*2
            emitter.particleRotationSpeed = 4.5
            emitter.particlePositionRange = CGVector(dx: CGFloat(BlockLayout.side*0.75), dy: CGFloat(BlockLayout.side*0.75))
            emitter.particleSpeed = 155
            emitter.particleSpeedRange = 95
            emitter.yAcceleration = -300
            emitter.zPosition = 22
            available.append(emitter)
        }
    }

    func burst(in parent: SKNode, at position: CGPoint, color: SKColor,
               velocity: CGVector, level: Int, reduceMotion: Bool) {
        guard let emitter = available.popLast() else { return }
        emitter.position = position
        emitter.particleColor = color
        emitter.particleBirthRate = 900
        emitter.numParticlesToEmit = reduceMotion ? JuiceTuning.reducedParticlesPerBlock : JuiceTuning.particlesPerBlock
        let speed = hypot(velocity.dx,velocity.dy)
        emitter.emissionAngle = speed > 45 ? atan2(velocity.dy,velocity.dx) : 0
        emitter.emissionAngleRange = speed > 45 ? .pi*1.65 : .pi*2
        emitter.particleSpeed = reduceMotion ? 80 : 155+CGFloat(level)*22+min(65,speed*0.10)
        emitter.particleSpeedRange = reduceMotion ? 40 : 95
        emitter.resetSimulation()
        parent.addChild(emitter)
        active.append(Active(emitter: emitter, end: time+0.65))
    }

    func advance(by delta: Double) {
        time += max(0,delta)
        guard !active.isEmpty else { return }
        // Remove only expired emitters; reclaim the same objects.
        for index in active.indices.reversed() where time >= active[index].end {
            let emitter = active.remove(at: index).emitter
            emitter.particleBirthRate = 0
            emitter.resetSimulation()
            emitter.removeFromParent()
            available.append(emitter)
        }
    }
}
