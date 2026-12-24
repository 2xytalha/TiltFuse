import SpriteKit

/// Reuses a bounded set of render-only emitters.
@MainActor
final class BurstRenderer {
    private struct Active {
        let emitter: SKEmitterNode
        let end: Double
    }

    private static let prewarmCapacity = 12
    private static let classicTexture = BurstRenderer.makeShardTexture()

    private var available: [SKEmitterNode] = []
    private var active: [Active] = []
    private var time = 0.0
    var style: BurstStyle {
        didSet {
            guard style != oldValue else { return }
            // Style is captured at scene creation. Update any pooled emitters
            // without allocating extra emitters or changing cleanup timing.
            for emitter in available { applyStyle(to: emitter) }
        }
    }

    init(style: BurstStyle = .classic) {
        self.style = style
        available.reserveCapacity(JuiceTuning.particlePoolCapacity)
    }

    func configure(style: BurstStyle) {
        self.style = style
        let target = min(Self.prewarmCapacity, JuiceTuning.particlePoolCapacity)
        while available.count + active.count < target {
            available.append(makeEmitter())
        }
    }

    private func makeEmitter() -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleBlendMode = .alpha
        emitter.particleLifetime = CGFloat(JuiceTuning.shardLifetime)
        emitter.particleLifetimeRange = CGFloat(JuiceTuning.shardLifetimeRange)
        emitter.particleAlphaSequence = SKKeyframeSequence(
            keyframeValues: [1.0, 0.82, 0.0], times: [0, 0.35, 1])
        emitter.particleScaleRange = 0.52
        emitter.particleScaleSpeed = -0.6
        emitter.particleRotationRange = .pi * 2
        emitter.particlePositionRange = CGVector(dx: BlockNode.side * 0.64, dy: BlockNode.side * 0.64)
        emitter.zPosition = 22
        applyStyle(to: emitter)
        return emitter
    }

    private func applyStyle(to emitter: SKEmitterNode) {
        let texture = style == .classic ? Self.classicTexture : CosmeticArt.particle(style).texture
        emitter.particleTexture = texture
        emitter.particleColorBlendFactor = style == .classic ? 1 : 0
        emitter.particleRotationSpeed = style == .confetti ? 13 : (style == .lotus ? 3 : 7)
        emitter.yAcceleration = style == .confetti ? -410 : (style == .supernova ? -55 : -280)
        emitter.particleScale = style == .corona ? 0.67 : 0.52
    }

    private func acquireEmitter() -> SKEmitterNode? {
        if let emitter = available.popLast() { return emitter }
        guard active.count < JuiceTuning.particlePoolCapacity else { return nil }
        return makeEmitter()
    }

    func burst(in parent: SKNode, at position: CGPoint, color: SKColor,
               velocity: CGVector, level: Int, reduceMotion: Bool, budget: RenderBudget) {
        guard let emitter = acquireEmitter() else { return }
        if emitter.parent != nil { emitter.removeFromParent() }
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
        parent.addChild(emitter)
        emitter.resetSimulation()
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
        emitter.removeAllActions()
        emitter.particleBirthRate = 0
        emitter.resetSimulation()
        emitter.removeFromParent()
        applyStyle(to: emitter)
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
