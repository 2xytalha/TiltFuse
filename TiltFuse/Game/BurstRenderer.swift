import SpriteKit

/// Reuses a bounded set of render-only emitters and brief burst flash sprites.
@MainActor
final class BurstRenderer {
    private struct Active {
        let emitter: SKEmitterNode
        let flash: SKSpriteNode?
        let end: Double
    }

    private var available: [SKEmitterNode] = []
    private var availableFlashes: [SKSpriteNode] = []
    private var active: [Active] = []
    private var time = 0.0
    var style: BurstStyle {
        didSet {
            guard style != oldValue else { return }
            // Style is captured at scene creation. Update any pooled nodes
            // without allocating extra nodes or changing cleanup timing.
            for emitter in available { applyStyle(to: emitter) }
            for flash in availableFlashes { applyStyle(to: flash) }
        }
    }

    init(style: BurstStyle = .classic) {
        self.style = style
        available.reserveCapacity(JuiceTuning.particlePoolCapacity)
        availableFlashes.reserveCapacity(JuiceTuning.particlePoolCapacity)
    }

    func configure(style: BurstStyle) {
        self.style = style
        // Warm the existing bounded pools outside play. Allocating emitters
        // mid-combo would reintroduce a hitch on large simultaneous clears.
        while available.count + active.count < JuiceTuning.particlePoolCapacity {
            available.append(makeEmitter())
        }
        let activeFlashes = active.reduce(0) { $0 + ($1.flash == nil ? 0 : 1) }
        while availableFlashes.count + activeFlashes < JuiceTuning.particlePoolCapacity {
            availableFlashes.append(makeFlash())
        }
    }

    private func makeEmitter() -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleBlendMode = .alpha
        emitter.particleLifetime = CGFloat(JuiceTuning.shardLifetime)
        emitter.particleLifetimeRange = CGFloat(JuiceTuning.shardLifetimeRange)
        emitter.particleAlphaSequence = SKKeyframeSequence(
            keyframeValues: [1.0, 0.82, 0.0], times: [0, 0.35, 1])
        emitter.particleSize = CGSize(width: 24, height: 24)
        emitter.particleScaleRange = 0.42
        emitter.particleScaleSpeed = -0.82
        emitter.particleRotationRange = .pi * 2
        emitter.particlePositionRange = CGVector(dx: BlockNode.side * 0.64, dy: BlockNode.side * 0.64)
        emitter.zPosition = 22
        applyStyle(to: emitter)
        return emitter
    }

    private func makeFlash() -> SKSpriteNode {
        let flash = SKSpriteNode(texture: CosmeticArt.particle(style).texture)
        flash.size = CGSize(width: BlockNode.side * 1.18, height: BlockNode.side * 1.18)
        flash.zPosition = 21.5
        applyStyle(to: flash)
        return flash
    }

    private func applyStyle(to emitter: SKEmitterNode) {
        emitter.particleTexture = CosmeticArt.particle(style).texture
        emitter.particleSize = CGSize(width: 24, height: 24)
        emitter.particleColorBlendFactor = style == .classic ? 0.35 : 0
        emitter.particleRotationSpeed = style == .confetti ? 13 : (style == .lotus ? 3 : 7)
        emitter.yAcceleration = style == .confetti ? -410 : (style == .supernova ? -55 : -280)
        emitter.particleScale = style == .corona ? 1.12 : 0.92
    }

    private func applyStyle(to flash: SKSpriteNode) {
        flash.texture = CosmeticArt.particle(style).texture
        flash.size = CGSize(width: BlockNode.side * 1.18, height: BlockNode.side * 1.18)
        flash.colorBlendFactor = style == .classic ? 0.25 : 0
    }

    func burst(in parent: SKNode, at position: CGPoint, color: SKColor,
               velocity: CGVector, level: Int, reduceMotion: Bool, budget: RenderBudget) {
        guard let emitter = available.popLast() else { return }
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

        var flashNode: SKSpriteNode?
        if !reduceMotion, budget != .economical, let flash = availableFlashes.popLast() {
            if flash.parent != nil { flash.removeFromParent() }
            flash.removeAllActions()
            flash.position = position
            flash.color = color
            flash.alpha = 0.88
            flash.setScale(0.42)
            flash.zRotation = CGFloat(level % 4) * (.pi / 8)
            parent.addChild(flash)
            flash.run(.group([
                .scale(to: 1.08, duration: 0.22),
                .fadeOut(withDuration: 0.22)
            ]))
            flashNode = flash
        }

        active.append(Active(emitter: emitter, flash: flashNode, end: time + JuiceTuning.shardCleanupTime))
    }

    func advance(by delta: Double) {
        time += max(0, delta)
        for index in active.indices.reversed() where time >= active[index].end {
            let entry = active.remove(at: index)
            recycle(entry.emitter, flash: entry.flash)
        }
    }

    func clear() {
        for entry in active { recycle(entry.emitter, flash: entry.flash) }
        active.removeAll(keepingCapacity: true)
        time = 0
    }

    private func recycle(_ emitter: SKEmitterNode, flash: SKSpriteNode?) {
        emitter.removeAllActions()
        emitter.particleBirthRate = 0
        emitter.resetSimulation()
        emitter.removeFromParent()
        applyStyle(to: emitter)
        available.append(emitter)
        if let flash {
            flash.removeAllActions()
            flash.alpha = 0
            flash.removeFromParent()
            applyStyle(to: flash)
            availableFlashes.append(flash)
        }
    }
}
