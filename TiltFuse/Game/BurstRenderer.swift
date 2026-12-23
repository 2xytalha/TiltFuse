import SpriteKit

/// Reuses a bounded set of render-only emitters.
@MainActor
final class BurstRenderer {
    private struct Active {
        let emitter: SKEmitterNode
        let end: Double
    }

    private var available: [SKEmitterNode] = []
    private var active: [Active] = []
    private var time = 0.0
    private let classic = BurstRenderer.makeShardTexture()
    var style = BurstStyle.classic {
        didSet {
            guard style != oldValue else { return }
            let texture = style == .classic ? classic : CosmeticArt.particle(style).texture
            // Style is captured at scene creation. A burst never allocates
            // an extra emitter or changes the particle count or cleanup time.
            for emitter in available {
                emitter.particleTexture = texture
                emitter.particleColorBlendFactor = style == .classic ? 1 : 0
                emitter.particleRotationSpeed = style == .confetti ? 13 : (style == .lotus ? 3 : 7)
                emitter.yAcceleration = style == .confetti ? -410 : (style == .supernova ? -55 : -280)
                emitter.particleScale = style == .corona ? 0.67 : 0.52
            }
        }
    }

    init() {
        let texture = classic
        for _ in 0..<JuiceTuning.particlePoolCapacity {
            let emitter = SKEmitterNode()
            emitter.particleTexture = texture
            emitter.particleColorBlendFactor = 1
            emitter.particleBlendMode = .alpha
            emitter.particleLifetime = CGFloat(JuiceTuning.shardLifetime)
            emitter.particleLifetimeRange = CGFloat(JuiceTuning.shardLifetimeRange)
            emitter.particleAlphaSequence = SKKeyframeSequence(
                keyframeValues: [1.0, 0.82, 0.0], times: [0, 0.35, 1])
            emitter.particleScale = 0.52
            emitter.particleScaleRange = 0.52
            emitter.particleScaleSpeed = -0.6
            emitter.particleRotationRange = .pi * 2
            emitter.particleRotationSpeed = 7
            emitter.particlePositionRange = CGVector(dx: BlockNode.side * 0.64, dy: BlockNode.side * 0.64)
            emitter.yAcceleration = -280
            emitter.zPosition = 22
            available.append(emitter)
        }
    }

    func burst(in parent: SKNode, at position: CGPoint, color: SKColor,
               velocity: CGVector, level: Int, reduceMotion: Bool, budget: RenderBudget) {
        guard let emitter = available.popLast() else { return }
        emitter.position = position
        emitter.particleColor = color
        emitter.particleBirthRate = CGFloat(JuiceTuning.shardBirthRate)
        emitter.numParticlesToEmit = budget.shardCount(reduceMotion: reduceMotion)
        let speed = hypot(velocity.dx, velocity.dy)
        emitter.emissionAngle = speed > 45 ? atan2(velocity.dy, velocity.dx) : 0
        emitter.emissionAngleRange = speed > 45 ? .pi * 1.65 : .pi * 2
        emitter.particleSpeed = reduceMotion ? 38 : 86 + CGFloat(level) * 9 + min(24, speed * 0.05)
        if !reduceMotion {
            switch style {
            case .supernova, .fireworks: emitter.particleSpeed *= 1.45
            case .lotus, .confetti: emitter.particleSpeed *= 0.82
            default: break
            }
        }
        emitter.particleSpeedRange = reduceMotion ? 20 : 52
        emitter.resetSimulation()
        parent.addChild(emitter)
        active.append(Active(emitter: emitter, end: time + JuiceTuning.shardCleanupTime))
    }

    func advance(by delta: Double) {
        time += max(0, delta)
        for index in active.indices.reversed() where time >= active[index].end {
            recycle(active.remove(at: index).emitter)
        }
    }

    func clear() {
        for burst in active { recycle(burst.emitter) }
        active.removeAll(keepingCapacity: true)
        time = 0
    }

    private func recycle(_ emitter: SKEmitterNode) {
        emitter.particleBirthRate = 0
        emitter.resetSimulation()
        emitter.removeFromParent()
        available.append(emitter)
    }

    private static func makeShardTexture() -> SKTexture {
        // An angular shard with a brighter edge. Premultiplied white pixels
        // let the emitter tint the entire shard with its source block color.
        let rows = [
            "............", ".........#..", ".......###..", ".....####+..",
            "...#####++..", ".######++...", "..####+++...", "...##+++....",
            "....+++.....", ".....+......", "............", "............"
        ]
        var bytes: [UInt8] = []
        for row in rows {
            for pixel in row {
                let alpha: UInt8 = pixel == "#" ? 255 : pixel == "+" ? 150 : 0
                bytes.append(contentsOf: [alpha, alpha, alpha, alpha])
            }
        }
        let texture = SKTexture(data: Data(bytes), size: CGSize(width: 12, height: 12))
        texture.filteringMode = .linear
        return texture
    }
}
