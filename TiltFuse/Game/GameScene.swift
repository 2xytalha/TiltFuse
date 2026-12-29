import SpriteKit
import OSLog

@MainActor
final class GameScene: SKScene {
    static let boardSize = RoundLayout.sceneSize

    private enum Input {
        case bonus(Double)
        case begin(CGPoint, CGPoint, Double)
        case move(CGPoint, Double)
        case end(CGPoint, Double)
        case cancel
    }

    private struct Hold {
        let id: BlockID
        let offset: CGPoint
        var target: CGPoint
        var samples: [DragSample]
        let occupiedArea: Double
    }

    private struct MotionSample {
        let position: CGPoint
        let velocity: CGVector
    }

    // Refresh even a paused banner in place without restarting its SKActions.
    private struct SceneText {
        weak var node: SKLabelNode?
        let font: String?
        let size: CGFloat
        let width: CGFloat
        let render: (GameLanguage) -> String

        @MainActor
        func refresh(_ language: GameLanguage) {
            guard let node else { return }
            node.fontName = language == .ja ? "HiraginoSans-W7" : font
            node.fontSize = size
            node.text = render(language)
            let measured = node.frame.width / max(0.01, abs(node.xScale))
            if measured > width { node.fontSize = size * width / measured }
        }
    }

    private var labels: [SceneText] = []
    var language = GameLanguage.en {
        didSet {
            guard oldValue != language else { return }
            for label in labels { label.refresh(language) }
        }
    }

    private func localize(_ node: SKLabelNode, width: CGFloat, text: @escaping (GameLanguage) -> String) {
        labels.removeAll { $0.node == nil }
        let entry = SceneText(node: node, font: node.fontName, size: node.fontSize, width: width, render: text)
        entry.refresh(language)
        labels.append(entry)
    }

    private var manager: GameManager?
    private let recorder = ContactRecorder()
    private let burstRenderer = BurstRenderer()
    private let boardCamera = SKCameraNode()
    private let ceiling = SKShapeNode()
    private var ceilingHazard = CeilingHazard()
    private var overflow = BoardOverflow()
    private var pendingDamage = false
    private var ceilingY: CGFloat { CGFloat(CeilingLayout.ceilingY(height: Double(size.height))) }
    private var cameraShake = CameraShake()
    private var tiltPhysics = TiltPhysics()
    private var lastWakeTilt = 0.0
    private var rescue = EndlessRescue()
    private var nextRescueCheck = 0.0
    private var magneticContacts: [ContactEdge: Double] = [:]
    private var aimPlan: (source: BlockID, target: BlockID, start: Double, end: Double)?
    private var fusingIDs: Set<BlockID> = []
    var elapsed: Double { clock.elapsed }
    private var spawnBlockedUntil = 0.0
    private var bonuses = FlyBySchedule()
    private let powerEffects = PowerEffects()
    private var physicsCues = PhysicsCueGate()
    private var nextWarningSample = 0.0
    private var timing = FrameTiming()
    private static let performance = Logger(subsystem: "com.talhaates.droprush", category: "Frames")
    private var animatePower: Bool { !reduceMotion && renderBudget == .full }

    private func refreshPowerEffects() {
        if let shownPower {
            powerEffects.show(shownPower, camera: boardCamera, size: size, animated: animatePower)
        }
    }
    private var recolorGate = RecolorMatchGate()
    private var modeIntroShown = false
    private var bonusRandom = SystemRandomNumberGenerator()
    private var bonusNode: SKNode?
    private var shownFlight: Double?
    private var powerStatus: SKNode?
    private var shownPower: FlyByBonus?
    private var shownPowerSeconds = 0
    var reduceMotion = false {
        didSet {
            guard reduceMotion != oldValue else { return }
            refreshPowerEffects()
            for id in incoming.keys {
                if let block = blocks[id] {
                    if reduceMotion { stopTrail(block) }
                    else if !incomingContacts.contains(id) { startTrail(block) }
                }
            }
        }
    }

    private var cameraCenter: CGPoint { CGPoint(x: size.width/2, y: size.height/2) }
    private func neutralPoint(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x - boardCamera.position.x + cameraCenter.x,
                y: point.y - boardCamera.position.y + cameraCenter.y)
    }
    private var blocks: [BlockID: BlockNode] = [:]
    private var incoming: [BlockID: DifficultyProfile] = [:]
    private var incomingContacts: Set<BlockID> = []
    private var spawnProtected: Set<BlockID> = []
    private var nextID: UInt64 = 0
    private var activeTouch: ObjectIdentifier?
    private var inputs: [Input] = []
    private var hold: Hold?
    private var preciseID: BlockID?
    private var preciseUntil = 0.0
    private var pendingGroups: [[BlockID]] = []
    private var matchScanner = RestingMatchScanner()
    private var clusterFuse = ClusterFuse()
    private var spawnCadence = SpawnCadence()
    private var spawnIndex = 0
    private var clock = PlayClock()
    private var stageSignals = StageSignals()
    private var previousFrame: TimeInterval?
    private var frameDelta = 0.0
    private var motionSamples: [BlockID: MotionSample] = [:]
    private var unitsPerVelocity: CGFloat = 1
    private var calibrated = false
    private var lastCheckpoint = -Double.infinity
    private var savedWhileSuspended = false
    private var disposed = false

    var renderBudget = RenderBudget.full {
        didSet {
            guard oldValue != renderBudget else { return }
            refreshPowerEffects()
            for id in incoming.keys {
                guard let ribbon = blocks[id]?.childNode(withName: "descent") else { continue }
                for case let stars as SKEmitterNode in ribbon.children {
                    stars.particleBirthRate = CGFloat(renderBudget.trailSparkleRate)
                    if renderBudget == .economical { stars.resetSimulation() }
                }
            }
        }
    }

    private var theme = BlockTheme.classic
    private var symbols = false

    func setSymbols(_ enabled: Bool) {
        guard symbols != enabled else { return }
        symbols = enabled
        for block in blocks.values { block.setSymbols(enabled) }
    }
    private var trailStyle = TrailStyle.classic
    private var trailPool: [SKEmitterNode] = []

    static func makeDemo(manager: GameManager, language: GameLanguage, size: CGSize = boardSize,
                         saved: EndlessSave? = nil, theme: BlockTheme = .classic, symbols: Bool = false) -> GameScene {
        let scene = GameScene(size: size)
        scene.manager = manager
        scene.language = language
        scene.theme = theme
        scene.symbols = symbols
        scene.trailStyle = manager.collection.trail
        scene.burstRenderer.configure(style: manager.collection.burst)
        scene.scaleMode = .aspectFit
        scene.backgroundColor = .clear
        scene.physicsWorld.gravity = CGVector(dx: 0, dy: CGFloat(JuiceTuning.gravity))
        scene.boardCamera.position = scene.cameraCenter
        scene.addChild(scene.boardCamera)
        scene.camera = scene.boardCamera
        // Anchor the background to the camera so shake never exposes empty edges.
        let backdrop = SKSpriteNode(texture: ArcadeTextures.board(size: size, style: manager.collection.field), color: .white, size: size)
        backdrop.zPosition = -10
        scene.boardCamera.addChild(backdrop)
        scene.physicsWorld.contactDelegate = scene.recorder
        // U-shaped side/floor walls plus a separate roof body, so side
        // impacts cannot be confused with a roof impact.
        let roofY = scene.ceilingY
        let wallPath = CGMutablePath()
        wallPath.move(to: CGPoint(x: 0, y: roofY))
        wallPath.addLines(between: [CGPoint(x: 0, y: roofY), .zero,
                                    CGPoint(x: size.width, y: 0), CGPoint(x: size.width, y: roofY)])
        let walls = SKPhysicsBody(edgeChainFrom: wallPath)
        walls.categoryBitMask = PhysicsCategory.wall
        walls.collisionBitMask = PhysicsCategory.block
        walls.contactTestBitMask = 0
        walls.friction = 0.18
        walls.restitution = 0.32
        scene.physicsBody = walls
        let roofPath = CGMutablePath()
        roofPath.move(to: CGPoint(x: 0, y: roofY))
        roofPath.addLine(to: CGPoint(x: size.width, y: roofY))
        scene.ceiling.path = roofPath
        scene.ceiling.strokeColor = .clear
        scene.ceiling.lineWidth = 0
        scene.ceiling.zPosition = 20
        let roof = SKPhysicsBody(edgeFrom: CGPoint(x: 0, y: roofY),
                                 to: CGPoint(x: size.width, y: roofY))
        roof.categoryBitMask = PhysicsCategory.ceiling
        roof.collisionBitMask = PhysicsCategory.block
        roof.contactTestBitMask = PhysicsCategory.block
        roof.restitution = 0.32
        scene.ceiling.physicsBody = roof
        scene.addChild(scene.ceiling)
        let dangerY = CGFloat(CeilingLayout.dangerY(height: Double(size.height)))
        let danger = SKShapeNode(rect: CGRect(x: 0, y: dangerY,
                                               width: size.width, height: size.height-dangerY))
        danger.fillColor = SKColor(red: 1, green: 0.29, blue: 0.43, alpha: 0.09)
        danger.strokeColor = .clear
        danger.zPosition = -1
        scene.addChild(danger)
        let linePath = CGMutablePath()
        linePath.move(to: CGPoint(x: 0, y: dangerY))
        linePath.addLine(to: CGPoint(x: size.width, y: dangerY))
        let dangerLine = SKShapeNode(path: linePath)
        dangerLine.strokeColor = SKColor(red: 0.93, green: 0.22, blue: 0.39, alpha: 0.90)
        dangerLine.lineWidth = 2
        dangerLine.glowWidth = 2
        dangerLine.zPosition = 2
        scene.addChild(dangerLine)
        // A visual-only warning, aligned with the existing danger boundary.
        let warning = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        warning.fontSize = 10
        scene.localize(warning, width: 120) { $0.caps(.danger) }
        warning.fontColor = SKColor(red: 0.76, green: 0.12, blue: 0.29, alpha: 1)
        warning.horizontalAlignmentMode = .left
        warning.verticalAlignmentMode = .bottom
        warning.position = CGPoint(x: 12, y: dangerY + 5)
        warning.zPosition = 0
        scene.addChild(warning)

        if let saved {
            scene.restore(saved)
        } else if let daily = manager.daily {
            for starter in daily.challenge.starters {
                let point = CGPoint(x: CGFloat(starter.position.x), y: CGFloat(starter.position.y))
                scene.addBlock(color: starter.color, at: point)
            }
        } else {
            var random = SystemRandomNumberGenerator()
            let colors = manager.weekly.map { Array($0.event.palette.shuffled(using: &random).prefix(4)) }
                ?? DifficultyProfile.starterColors(using: &random)
            for (position, color) in zip(BlockLayout.starterPositions(using: &random), colors) {
                scene.addBlock(color: color, at: CGPoint(x: CGFloat(position.x), y: CGFloat(position.y)))
            }
        }
        return scene
    }

    @discardableResult
    private func addBlock(color: BlockColor, at position: CGPoint, incoming: Bool = false,
                          restoredID: BlockID? = nil) -> BlockNode {
        let id = restoredID ?? BlockID(rawValue: nextID + 1)
        nextID = max(nextID, id.rawValue)
        let node = BlockNode(id: id, color: color, theme: theme, symbols: symbols)
        node.position = position
        node.zPosition = 1
        if let mode = manager?.mode, let kind = Relay.kind(id, mode: mode) {
            let badge = SKShapeNode(circleOfRadius: 13)
            badge.position = CGPoint(x: 17, y: 17)
            badge.zPosition = 5
            badge.fillColor = .black
            badge.strokeColor = kind == .pulse ? .cyan : .yellow
            badge.lineWidth = 2
            let icon = SKLabelNode(text: kind.glyph)
            icon.fontSize = 19
            icon.verticalAlignmentMode = .center
            badge.addChild(icon)
            node.addChild(badge)
            if restoredID == nil && id.rawValue <= 28 {
                let hint = SKLabelNode(fontNamed: "AvenirNext-Bold")
                hint.fontSize = 24
                localize(hint, width: 288) { $0.relayTip(kind) }
                hint.position.y = -size.height * 0.21
                hint.zPosition = 103
                let plate = SKShapeNode(rectOf: CGSize(width: 310, height: 42), cornerRadius: 18)
                plate.fillColor = .black
                plate.position.y = 9
                plate.zPosition = -1
                hint.addChild(plate)
                boardCamera.addChild(hint)
                hint.run(.sequence([.wait(forDuration: 2), .fadeOut(withDuration: 0.2), .removeFromParent()]))
            }
        }
        blocks[id] = node
        matchScanner.invalidate()
        if incoming, let body = node.physicsBody {
            self.incoming[id] = manager?.difficulty ?? .initial
            if manager?.mode == .endless { spawnProtected.insert(id) }
            incomingContacts.remove(id)
            body.affectedByGravity = false
            body.allowsRotation = false
            body.linearDamping = 0
            body.restitution = 0
            body.usesPreciseCollisionDetection = true
        }
        addChild(node)
        if incoming && !reduceMotion { startTrail(node) }
        return node
    }

    /// Disk checkpoints are bounded and use only game-domain values. A finger
    /// cannot survive a process restart, so a held tile resumes released at rest.
    func saveEndless(force: Bool = true) {
        guard !disposed, force || clock.presentationTime - lastCheckpoint >= 2,
              let progress = manager?.endlessProgress() else { return }
        var savedClock = clock
        savedClock.suspend()
        let tiles = blocks.values.sorted { $0.id < $1.id }.compactMap { block -> SavedBlock? in
            guard let body = block.physicsBody else { return nil }
            let held = hold?.id == block.id
            return SavedBlock(id: block.id, color: block.blockColor,
                              position: .init(x: Double(block.position.x), y: Double(block.position.y)),
                              velocity: held ? .zero : .init(x: Double(body.velocity.dx), y: Double(body.velocity.dy)),
                              rotation: Double(block.zRotation), spin: held ? 0 : Double(body.angularVelocity),
                              resting: !held && body.isResting, incomingLevel: incoming[block.id]?.level,
                              contacted: incomingContacts.contains(block.id),
                              protected: spawnProtected.contains(block.id), precise: !held && body.usesPreciseCollisionDetection)
        }
        let ids = Set(tiles.map(\.id))
        let saved = EndlessSave(progress: progress, clock: savedClock, blocks: tiles, cadence: spawnCadence,
                               stages: stageSignals, bonuses: bonuses, recolorGate: recolorGate,
                               clusterFuse: clusterFuse, rescue: rescue, hazard: ceilingHazard,
                               magneticContacts: magneticContacts.filter { ids.contains($0.key.low) && ids.contains($0.key.high) },
                               pendingGroups: pendingGroups, fusing: fusingIDs.intersection(ids),
                               pendingDamage: pendingDamage, nextID: nextID, spawnIndex: spawnIndex % 4,
                               spawnBlockedUntil: spawnBlockedUntil, nextRescueCheck: nextRescueCheck,
                               unitsPerVelocity: Double(unitsPerVelocity), calibrated: calibrated,
                               preciseID: preciseID, preciseUntil: preciseUntil)
        // Limit failed writes as well, and retry on the next lifecycle event.
        lastCheckpoint = clock.presentationTime
        // Only the value snapshot needs SpriteKit access. Keep JSON encoding
        // and atomic disk I/O off the frame loop. Pause still waits for durability.
        guard force else {
            EndlessSaveStore.device?.enqueue(saved)
            return
        }
        let written = EndlessSaveStore.device?.write(saved) == true
        if clock.isSuspended && written { savedWhileSuspended = true }
    }

    private func restore(_ saved: EndlessSave) {
        clock = saved.clock
        stageSignals = saved.stages
        bonuses = saved.bonuses
        bonuses.reconcileSavedRound(clock: &clock, legacy: saved.progress.legacyTiming)
        recolorGate = saved.recolorGate
        clusterFuse = saved.clusterFuse
        rescue = saved.rescue
        ceilingHazard = saved.hazard
        spawnCadence = saved.cadence
        spawnIndex = saved.spawnIndex
        spawnBlockedUntil = saved.spawnBlockedUntil
        nextRescueCheck = saved.nextRescueCheck
        unitsPerVelocity = CGFloat(saved.unitsPerVelocity)
        calibrated = saved.calibrated
        nextID = saved.nextID
        for tile in saved.blocks {
            let node = addBlock(color: tile.color, at: CGPoint(x: tile.position.x, y: tile.position.y),
                                incoming: tile.incomingLevel != nil, restoredID: tile.id)
            node.zRotation = CGFloat(tile.rotation)
            if let level = tile.incomingLevel {
                incoming[tile.id] = .at(elapsed: Double(level - 1) * 15)
            }
            if tile.contacted { incomingContacts.insert(tile.id); stopTrail(node) }
            if tile.protected { spawnProtected.insert(tile.id) }
            else { spawnProtected.remove(tile.id) }
            if let body = node.physicsBody {
                body.usesPreciseCollisionDetection = tile.precise
                body.velocity = CGVector(dx: tile.velocity.x, dy: tile.velocity.y)
                body.angularVelocity = CGFloat(tile.spin)
                body.isResting = tile.resting
            }
            node.setFusing(saved.fusing.contains(tile.id))
        }
        magneticContacts = saved.magneticContacts
        pendingGroups = saved.pendingGroups
        fusingIDs = saved.fusing
        pendingDamage = saved.pendingDamage
        preciseID = saved.preciseID
        preciseUntil = saved.preciseUntil
        lastCheckpoint = clock.presentationTime
        savedWhileSuspended = true
        if clock.preparing, let profile = manager?.difficulty {
            let hard = profile.stage == .hard
            showAnnouncement(title: hard ? .hard : .medium, subtitle: hard ? .dangerZone : .speedUp,
                             factor: ScoreFactor(level: profile.level, chain: 1),
                             accent: hard ? .systemPink : .systemOrange, centered: true,
                             duration: max(0.5, clock.preparationLeft))
        }
        // Rebuild transient textures from the authoritative bonus schedule.
        if !clock.preparing { updateBonuses() }
        physicsWorld.speed = 0
        isPaused = true
    }

    private func makeTrailEmitter() -> SKEmitterNode {
        let stars = SKEmitterNode()
        stars.particleTexture = ArcadeTextures.sparkle
        stars.particleColorBlendFactor = 1
        stars.particleBlendMode = .alpha
        stars.particleLifetime = 0.67
        stars.position = .zero
        stars.particlePositionRange = .zero
        stars.particleScale = 0.52
        stars.particleScaleRange = 0.24
        stars.particleAlphaSequence = SKKeyframeSequence(keyframeValues: [0, 1, 0], times: [0, 0.35, 1])
        stars.emissionAngle = .pi / 2
        stars.emissionAngleRange = 0.29
        stars.particleSpeed = 350
        stars.particleRotationSpeed = 3
        stars.zPosition = 0.2
        return stars
    }

    private func startTrail(_ block: BlockNode) {
        guard block.childNode(withName: "descent") == nil else { return }
        let tint = BlockNode.tint(block.blockColor)
        let ribbon = SKSpriteNode(texture: ArcadeTextures.ribbon(trailStyle), color: tint,
                                  size: CGSize(width: BlockNode.side * 0.46, height: BlockNode.side * 4.5))
        ribbon.name = "descent"
        ribbon.colorBlendFactor = trailStyle == .classic ? 1 : 0
        // The pivot stays in the center even when the phone tilts. The tile
        // face occludes the first half-block of the stripe. Keep effective z
        // strictly above the danger band (-1) and warning label (0) while
        // remaining behind block faces (1).
        ribbon.anchorPoint = CGPoint(x: 0.5, y: 0)
        ribbon.position = .zero
        ribbon.zPosition = -0.5
        block.addChild(ribbon)

        let stars = trailPool.popLast() ?? makeTrailEmitter()
        if stars.parent != nil { stars.removeFromParent() }
        stars.isHidden = false
        stars.alpha = 1
        stars.particleColor = tint
        stars.particleBirthRate = CGFloat(renderBudget.trailSparkleRate)
        ribbon.addChild(stars)
        stars.resetSimulation()
    }

    private func stopTrail(_ block: BlockNode) {
        guard let ribbon = block.childNode(withName: "descent") else { return }
        ribbon.removeAllActions()
        ribbon.isHidden = true
        for case let stars as SKEmitterNode in ribbon.children {
            stars.removeAllActions()
            stars.particleBirthRate = 0
            stars.resetSimulation()
        }
        if trailPool.count < 3, let stars = ribbon.children.first as? SKEmitterNode {
            trailPool.append(stars)
        }
        ribbon.removeAllChildren()
        ribbon.removeFromParent()
    }

    // A single touch owns the current drag. UIKit touch callbacks only enqueue
    // input. All live body changes take place in the scene's update callback.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !clock.isSuspended, !clock.preparing, manager?.isGameOver != true else { return }
        // A second finger can collect a bonus without stealing the current
        // drag. Record the exact visible flight before the next frame.
        if let flight = bonuses.flight, let node = bonusNode,
           touches.contains(where: {
               let point = $0.location(in: self)
               return hypot(point.x - node.position.x, point.y - node.position.y) <= FlyByVisuals.hitRadius
           }) {
            if !inputs.contains(where: {
                if case .bonus = $0 { return true }
                return false
            }) { inputs.append(.bonus(flight.launchedAt)) }
            return
        }
        guard activeTouch == nil, let touch = touches.first else { return }
        activeTouch = ObjectIdentifier(touch)
        let point = touch.location(in: self)
        inputs.append(.begin(point, neutralPoint(point), touch.timestamp))
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first(where: { ObjectIdentifier($0) == activeTouch }) else { return }
        let input = Input.move(neutralPoint(touch.location(in: self)), touch.timestamp)
        // Keep the latest samples bounded even when a frame stalls.
        if inputs.count >= 32, case .move? = inputs.last { inputs.removeLast() }
        inputs.append(input)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first(where: { ObjectIdentifier($0) == activeTouch }) else { return }
        activeTouch = nil
        inputs.append(.end(neutralPoint(touch.location(in: self)), touch.timestamp))
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard touches.contains(where: { ObjectIdentifier($0) == activeTouch }) else { return }
        activeTouch = nil
        inputs.append(.cancel)
    }

    func viewportChanged() {
        // A drag sampled in the old coordinate space cannot become a fling.
        guard activeTouch != nil || hold != nil || !inputs.isEmpty else { return }
        activeTouch = nil
        inputs = [.cancel]
    }

    func suspend() {
        guard !disposed else { return }
        clock.suspend()
        physicsWorld.speed = 0
        isPaused = true
        view?.isPaused = true
        previousFrame = nil
        activeTouch = nil
        inputs = [.cancel]
        motionSamples.removeAll(keepingCapacity: true)
        // scenePhase and isPlaying can both report the same pause. Keep the
        // first successful checkpoint; a failed save is still retried.
        if !savedWhileSuspended { saveEndless() }
    }

    func resumeRound() {
        guard !disposed, let manager, !manager.isGameOver else { return }
        savedWhileSuspended = false
        clock.resume()
        physicsWorld.speed = clock.preparing || clock.remainingHitstop > 0 ? 0 : 1
        isPaused = false
        view?.isPaused = false
    }

    // GameRoot owns pause/resume and explicit disposal. Do not suspend here
    // on a transient SKView detachment: the same active scene may be rebound
    // without GameRoot's isPlaying value changing.
    private static func stopEffectsRecursively(_ node: SKNode) {
        node.removeAllActions()
        if let emitter = node as? SKEmitterNode {
            emitter.particleBirthRate = 0
            emitter.resetSimulation()
        }
        for child in node.children { stopEffectsRecursively(child) }
    }

    private static func removeEffectNode(_ node: SKNode?) {
        guard let node else { return }
        stopEffectsRecursively(node)
        node.removeAllChildren()
        node.removeFromParent()
    }

    private func removeCameraEffect(named name: String) {
        Self.removeEffectNode(boardCamera.childNode(withName: name))
    }

    /// A real exit/restart, never a pause. Detach the previous scene so no
    /// queued input, particles or contact callbacks can touch a new round.
    func dispose() {
        guard !disposed else { return }
        suspend()
        disposed = true
        physicsWorld.contactDelegate = nil
        _ = recorder.drain()
        manager = nil
        clearBonusVisuals()
        burstRenderer.clear()
        for block in blocks.values {
            stopTrail(block)
            block.physicsBody = nil
        }
        trailPool.removeAll()
        fragments.removeAll()
        labels.removeAll()
        inputs.removeAll()
        hold = nil
        aimPlan = nil
        pendingGroups.removeAll()
        motionSamples.removeAll()
        incoming.removeAll()
        incomingContacts.removeAll()
        spawnProtected.removeAll()
        magneticContacts.removeAll()
        fusingIDs.removeAll()
        blocks.removeAll()
        Self.stopEffectsRecursively(self)
        physicsBody = nil
        ceiling.physicsBody = nil
        boardCamera.removeAllChildren()
        camera = nil
        removeAllChildren()
    }

    override func update(_ currentTime: TimeInterval) {
        guard !disposed, !clock.isSuspended, manager?.isGameOver != true else {
            physicsWorld.speed = 0
            return
        }
        defer { saveEndless(force: false) }
        frameDelta = previousFrame.map { max(0, currentTime - $0) } ?? 0
        previousFrame = currentTime
        if let report = timing.observe(delta: frameDelta) {
            Self.performance.info("10s fps=\(report.fps, privacy: .public) framesOver25ms=\(report.slow, privacy: .public) longestMs=\(report.worstMS, privacy: .public)")
        }
        clock.advance(to: currentTime)
        // Expiry wins over touches and matches queued by the previous frame.
        if manager?.expireTimedRound(at: clock.elapsed) == true {
            freezeFinishedRound()
            return
        }
        burstRenderer.advance(by: frameDelta)
        if reduceMotion { cameraShake.reset() }
        let shake = cameraShake.advance(by: frameDelta)
        let cameraPosition = CGPoint(x: cameraCenter.x+CGFloat(shake.x), y: cameraCenter.y+CGFloat(shake.y))
        if boardCamera.position != cameraPosition { boardCamera.position = cameraPosition }
        physicsWorld.speed = clock.preparing || clock.remainingHitstop > 0 ? 0 : 1

        if !pendingGroups.isEmpty {
            resolvePendingGroups()
        }
        emitFragments()
        if pendingDamage {
            pendingDamage = false
            manager?.damage()
            if manager?.isGameOver == true {
                freezeFinishedRound()
                return
            }
        }
        // Finish the preceding physics frame before advancing the level.
        let previousColors = manager?.difficulty.colorCount ?? 0
        manager?.tick(at: clock.time, elapsed: clock.elapsed)
        if let manager, manager.mode == .endless {
            updateStage()
            if manager.difficulty.colorCount > previousColors, let color = manager.difficulty.palette.last {
                showColorUnlock(color)
            }
        } else if !modeIntroShown, let manager {
            modeIntroShown = true
            showModeIntro(manager.mode)
        }
        guard !clock.preparing else { return }
        // A fuse confirmed by the previous simulation still counts. No new
        // input is processed once the final Daily play window has closed.
        if manager?.daily?.secondsLeft(at: clock.time) != 0 { processInput() }
        // A last-frame grab or completed fusion can still rescue a full board.
        if let manager, manager.mode.usesOverflow {
            manager.updateOverflow(overflowCountdown(), at: clock.time)
            if manager.isGameOver {
                freezeFinishedRound()
                return
            }
        }

        updateBonuses()
        if clock.remainingHitstop > 0 {
            motionSamples.removeAll(keepingCapacity: true)
            return
        }

        updateTilt()
        updateColorMagnet()
        applyAimAssist()
        if let hold, let body = blocks[hold.id]?.physicsBody, let block = blocks[hold.id] {
            let dx = hold.target.x - block.position.x, dy = hold.target.y - block.position.y
            let target = PlayVector(x: Double(dx)*24, y: Double(dy)*24).limited(to: 1050)
            body.isResting = false
            body.velocity = CGVector(dx: CGFloat(target.x)/unitsPerVelocity, dy: CGFloat(target.y)/unitsPerVelocity)
            body.angularVelocity = 0
        }
        if let id = preciseID, let body = blocks[id]?.physicsBody,
           clock.time >= preciseUntil || hypot(body.velocity.dx, body.velocity.dy)*unitsPerVelocity < 160 {
            body.usesPreciseCollisionDetection = false
            preciseID = nil
        }
        spawnIfDue()
        updateIncoming()
        sampleStackWarning()

        if !calibrated {
            motionSamples = blocks.compactMapValues { block in
                guard let body = block.physicsBody, body.allContactedBodies().isEmpty,
                      block.id != hold?.id else { return nil }
                return MotionSample(position: block.position, velocity: body.velocity)
            }
        }
    }

    private func updateBonuses() {
        guard let manager, manager.mode == .endless || manager.mode == .blitz else { return }
        bonuses.update(at: clock.activeTime, mode: manager.mode, profile: manager.difficulty,
                       offerStar: manager.canCollectStar, using: &bonusRandom)
        if shownFlight != bonuses.flight?.launchedAt {
            Self.removeEffectNode(bonusNode)
            bonusNode = nil
            shownFlight = bonuses.flight?.launchedAt
            if let flight = bonuses.flight {
                if !clock.isSuspended { manager.audio.cue(.flyIn) }
                let node = FlyByVisuals.token(for: flight.kind)
                addChild(node)
                bonusNode = node
            }
        }
        if let flight = bonuses.flight {
            let point = flight.position(at: clock.activeTime, width: Double(size.width),
                                        height: Double(size.height), still: reduceMotion)
            bonusNode?.position = CGPoint(x: CGFloat(point.x), y: CGFloat(point.y))
            if let node = bonusNode {
                FlyByVisuals.updateTrail(on: node, flight: flight, time: clock.activeTime,
                                         width: Double(size.width), height: Double(size.height), still: reduceMotion)
            }
        }
        updatePowerStatus()
    }

    private func clearBonusVisuals() {
        powerEffects.clear()
        removeCameraEffect(named: "colorUnlock")
        Self.removeEffectNode(bonusNode)
        bonusNode = nil
        shownFlight = nil
        Self.removeEffectNode(powerStatus)
        powerStatus = nil
        shownPower = nil
        shownPowerSeconds = 0
        removeCameraEffect(named: "bonusBanner")
    }

    private func collectBonus(launchedAt: Double) {
        guard let manager, !manager.isGameOver,
              let kind = bonuses.claim(launchedAt: launchedAt, at: clock.activeTime) else { return }
        let origin = bonusNode?.position ?? cameraCenter
        let local = boardCamera.convert(origin, from: self)
        if let node = bonusNode {
            burstRenderer.burst(in: self, at: node.position, color: FlyByVisuals.color(kind),
                                velocity: .zero, level: 1, reduceMotion: reduceMotion, budget: renderBudget)
            node.removeFromParent()
        }
        bonusNode = nil
        shownFlight = nil
        manager.haptics.pop(level: 1)
        showBonusBanner(kind)
        switch kind {
        case .star:
            manager.collectStar()
        case .freeze:
            manager.audio.cue(.freeze)
            clock.freezeProgress(seconds: kind.duration)
            // Zero the guided velocities immediately, including when a
            // simultaneous hitstop prevents the usual descent update.
            for id in incoming.keys { blocks[id]?.physicsBody?.velocity = .zero }
        case .extraTime:
            if manager.collectTimeBonus(at: clock.elapsed) {
                manager.audio.cue(.timeAdded)
                if !reduceMotion { powerEffects.addTime(from: local, camera: boardCamera, size: size) }
            }
        case .frenzy:
            manager.audio.cue(.frenzyOn)
        case .wipeout:
            manager.audio.cue(.paint)
            let color = manager.nextColor ?? .mint
            convertBoard(to: color, from: origin)
            if !reduceMotion {
                powerEffects.paint(from: local, color: color, camera: boardCamera, size: size)
            }
        }
        updatePowerStatus()
    }

    private func convertBoard(to color: BlockColor, from origin: CGPoint) {
        pendingGroups.removeAll()
        clusterFuse = ClusterFuse()
        fusingIDs.removeAll()
        magneticContacts.removeAll()
        aimPlan = nil
        for block in blocks.values {
            stopTrail(block)
            block.recolor(to: color)
            if animatePower {
                let radius = hypot(size.width, size.height)
                let distance = hypot(block.position.x - origin.x, block.position.y - origin.y)
                let glint = SKSpriteNode(texture: ArcadeTextures.fuseRing)
                glint.size = block.face.size
                glint.alpha = 0
                glint.zPosition = 3
                block.face.addChild(glint)
                glint.run(.sequence([.wait(forDuration: 0.4 * Double(distance / radius)),
                                     .fadeIn(withDuration: 0.06), .fadeOut(withDuration: 0.18),
                                     .removeFromParent()]))
            }
            block.setFusing(false)
            if incoming[block.id] != nil, !incomingContacts.contains(block.id), !reduceMotion {
                startTrail(block)
            }
        }
        // Snapshot the recolored contact graph (including a tile in hand).
        // A pre-existing connected component does not detonate on pickup.
        var snapshotScanner = RestingMatchScanner()
        let snapshot = matchSnapshot(includingHeld: true, events: [])
        let existing = snapshotScanner.scan(poses: snapshot.poses, physicalEdges: snapshot.edges,
                                            at: clock.time) ?? []
        recolorGate.begin(components: existing)
        matchScanner = RestingMatchScanner()

        // A small color pulse is cosmetic: positions, velocities, lives and
        // score remain untouched until the usual physical match resolution.
        showBoardPulse(BlockNode.tint(color))
    }

    private func showColorUnlock(_ color: BlockColor) {
        removeCameraEffect(named: "colorUnlock")
        let card = SKShapeNode(rectOf: CGSize(width: 186, height: 50), cornerRadius: 17)
        card.name = "colorUnlock"
        card.fillColor = .white
        card.strokeColor = BlockNode.tint(color)
        card.lineWidth = 2
        card.zPosition = 110
        let y = size.height / 2 - (shownPower == nil ? 43 : 79)
        card.position.y = reduceMotion ? y : size.height / 2 + 27
        let preview = SKSpriteNode(texture: ArcadeTextures.tile(color, theme: theme, symbols: symbols))
        preview.size = CGSize(width: 42, height: 42)
        preview.position.x = -66
        preview.zPosition = 1
        card.addChild(preview)

        let caption = SKLabelNode(fontNamed: "AvenirNext-Bold")
        caption.fontColor = SKColor(red: 0.30, green: 0.39, blue: 0.54, alpha: 1)
        caption.fontSize = 11
        caption.position = CGPoint(x: -39, y: 10)
        caption.horizontalAlignmentMode = .left
        caption.verticalAlignmentMode = .center
        localize(caption, width: 122) { $0.caps(.colorUnlocked) }
        card.addChild(caption)
        let name = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        name.fontColor = SKColor(red: 0.10, green: 0.16, blue: 0.36, alpha: 1)
        name.fontSize = 18
        name.position = CGPoint(x: -39, y: -8)
        name.horizontalAlignmentMode = .left
        name.verticalAlignmentMode = .center
        localize(name, width: 122) { $0(color.title) }
        card.addChild(name)
        boardCamera.addChild(card)
        if !reduceMotion {
            let drop = SKAction.move(to: CGPoint(x: 0, y: y - 4), duration: 0.22)
            drop.timingMode = .easeOut
            card.run(.sequence([drop, .move(to: CGPoint(x: 0, y: y), duration: 0.1)]), withKey: "drop")
            if renderBudget == .full {
                for i in 0..<6 {
                    let angle = CGFloat(i) * .pi / 3
                    let spark = SKSpriteNode(texture: ArcadeTextures.sparkle)
                    spark.color = BlockNode.tint(color)
                    spark.colorBlendFactor = 1
                    spark.size = CGSize(width: 8, height: 8)
                    spark.alpha = 0
                    preview.addChild(spark)
                    spark.run(.sequence([.wait(forDuration: 0.25), .fadeIn(withDuration: 0.04),
                                         .group([.moveBy(x: 32 * cos(angle), y: 32 * sin(angle), duration: 0.36),
                                                 .fadeOut(withDuration: 0.36)]), .removeFromParent()]))
                }
            }
        }
        card.run(.sequence([.wait(forDuration: 1.95), .fadeOut(withDuration: 0.2), .removeFromParent()]))
    }

    private func showBonusBanner(_ kind: FlyByBonus) {
        removeCameraEffect(named: "bonusBanner")
        let banner = SKShapeNode(rectOf: CGSize(width: 310, height: kind == .wipeout ? 92 : 64), cornerRadius: 24)
        banner.name = "bonusBanner"
        banner.fillColor = .white
        banner.strokeColor = FlyByVisuals.color(kind)
        banner.lineWidth = 3
        banner.position.y = size.height * 0.21
        banner.zPosition = 112
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.fontSize = 31
        label.fontColor = FlyByVisuals.color(kind)
        label.verticalAlignmentMode = .center
        localize(label, width: 286) { $0.caps(kind.title) }
        banner.addChild(label)
        if kind == .wipeout {
            label.position.y = 14
            let hint = SKLabelNode(fontNamed: "AvenirNext-Bold")
            hint.fontSize = 18
            hint.fontColor = FlyByVisuals.color(kind)
            hint.verticalAlignmentMode = .center
            hint.position.y = -20
            localize(hint, width: 286) { $0(.colorBombHint) }
            banner.addChild(hint)
        }
        boardCamera.addChild(banner)
        if !reduceMotion {
            banner.setScale(0.82)
            banner.run(.sequence([.scale(to: 1.05, duration: 0.13), .scale(to: 1, duration: 0.10)]))
        }
        banner.run(.sequence([.wait(forDuration: kind == .wipeout ? 3.1 : 2.1), .fadeOut(withDuration: 0.24), .removeFromParent()]))
    }

    private func updatePowerStatus() {
        let seconds = bonuses.secondsLeft(at: clock.activeTime)
        let power = seconds > 0 ? bonuses.active : nil
        guard power != shownPower || seconds != shownPowerSeconds else { return }
        if power != shownPower {
            if let previous = shownPower {
                powerEffects.end(frozen: previous == .freeze, animated: animatePower)
                manager?.audio.cue(previous == .freeze ? .thaw : .frenzyOff)
            }
            if let power {
                if let card = boardCamera.childNode(withName: "colorUnlock") {
                    card.removeAction(forKey: "drop")
                    card.position.y = size.height / 2 - 79
                }
                powerEffects.show(power, camera: boardCamera, size: size, animated: animatePower)
            }
        }
        if power == .frenzy, seconds == 1, animatePower { powerEffects.lastSecond() }
        Self.removeEffectNode(powerStatus)
        powerStatus = nil
        shownPower = power
        shownPowerSeconds = seconds
        guard let power else { return }
        let plate = SKShapeNode(rectOf: CGSize(width: 230, height: 32), cornerRadius: 14)
        plate.fillColor = FlyByVisuals.color(power)
        plate.strokeColor = .white
        plate.lineWidth = 2
        plate.position.y = size.height / 2 - 30
        plate.zPosition = 106
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.fontColor = .white
        label.fontSize = 14
        label.verticalAlignmentMode = .center
        localize(label, width: 208) { $0.caps(power.title) + "  ·  " + $0(.seconds, String(seconds)) }
        plate.addChild(label)
        boardCamera.addChild(plate)
        powerStatus = plate
    }

    private func freezeFinishedRound() {
        clearBonusVisuals()
        removeCameraEffect(named: "stageBanner")
        removeCameraEffect(named: "fever")
        removeCameraEffect(named: "levelPulse")
        bonuses = FlyBySchedule()
        if let heldID = hold?.id { blocks[heldID]?.highlight(false) }
        for id in fusingIDs { blocks[id]?.setFusing(false) }
        fusingIDs.removeAll()
        for id in incoming.keys {
            if let block = blocks[id] { stopTrail(block) }
        }
        fragments.removeAll()
        burstRenderer.clear()
        cameraShake.reset()
        boardCamera.position = cameraCenter
        physicsWorld.speed = 0
        isPaused = true
        view?.isPaused = true
        activeTouch = nil
        hold = nil
        aimPlan = nil
        inputs.removeAll()
        motionSamples.removeAll(keepingCapacity: true)
        _ = recorder.drain()
        pendingGroups.removeAll()
        clusterFuse = ClusterFuse()
        recolorGate = RecolorMatchGate()
    }

    private func overflowCountdown() -> Int? {
        let line = CeilingLayout.dangerY(height: Double(size.height))
        var samples: [BoardOverflow.Sample] = []
        for (id, block) in blocks {
            let y = Double(block.position.y)
            guard y + BlockLayout.radius >= line, incoming[id] == nil,
                  id != hold?.id, !fusingIDs.contains(id), let body = block.physicsBody else { continue }
            let center = PlayVector(x: Double(block.position.x), y: y)
            let corners = ContactGeometry.corners(center: center, angle: Double(block.zRotation))
            guard corners.contains(where: { $0.y >= line }) else { continue }
            let speed = hypot(body.velocity.dx, body.velocity.dy) * unitsPerVelocity
            samples.append(.init(id: id, resting: body.isResting, speed: Double(speed),
                                 spin: Double(body.angularVelocity)))
        }
        return overflow.inspect(samples, at: clock.time)
    }

    private func prepareNextStage() {
        bonuses.clearForTransition()
        clearBonusVisuals()
        clock.beginPreparation()
        recolorGate = RecolorMatchGate()
        physicsWorld.speed = 0
        inputs.removeAll()
        activeTouch = nil
        hold = nil
        aimPlan = nil
        preciseID = nil
        motionSamples.removeAll()
        pendingGroups.removeAll()
        pendingDamage = false
        _ = recorder.drain()
        ceilingHazard = CeilingHazard()
        overflow = BoardOverflow()
        rescue = EndlessRescue()
        magneticContacts.removeAll()
        fusingIDs.removeAll()
        clusterFuse = ClusterFuse()
        matchScanner = RestingMatchScanner()
        cameraShake.reset()
        boardCamera.position = cameraCenter
        spawnBlockedUntil = 0
        spawnCadence = SpawnCadence()
        // The transition is not a match. Preserve the preview, score and lives.
        fragments.removeAll()
        let origin = cameraCenter
        for block in blocks.values {
            let distance = hypot(block.position.x - origin.x, block.position.y - origin.y)
            let delay = reduceMotion ? 0 : 0.48 * Double(distance / hypot(size.width, size.height))
            retire(block, delay: delay, level: 2)
        }
        blocks.removeAll()
        incoming.removeAll()
        incomingContacts.removeAll()
        spawnProtected.removeAll()
        emitFragments()
        cameraShake.begin(level: 2, reduceMotion: reduceMotion)
        manager?.haptics.pop(level: 2)
        manager?.audio.playStageSweep()
    }

    private func updateStage() {
        guard let profile = manager?.difficulty,
              let event = stageSignals.advance(profile, elapsed: clock.elapsed) else { return }
        if case .transition = event { prepareNextStage() }
        let accent: SKColor
        let title: GameText
        let subtitle: GameText
        switch profile.stage {
        case .opening:
            accent = SKColor(red: 0.05, green: 0.34, blue: 0.77, alpha: 1)
            title = .opening
            subtitle = .firstStage
        case .medium:
            accent = SKColor(red: 0.76, green: 0.30, blue: 0.05, alpha: 1)
            title = .medium
            subtitle = .speedUp
        case .hard:
            accent = SKColor(red: 0.85, green: 0.15, blue: 0.38, alpha: 1)
            title = .hard
            subtitle = .dangerZone
        }

        showBoardPulse(accent)
        if case .transition = event { showShockwave(at: cameraCenter, color: accent) }
        let factor = ScoreFactor(level: profile.level, chain: 1)
        let brief = event == .reminder
        let transition: Bool
        if case .transition = event { transition = true } else { transition = false }
        showAnnouncement(title: title, subtitle: subtitle, factor: brief ? nil : factor,
                         accent: accent, centered: transition,
                         duration: transition ? PlayClock.preparationDuration : (brief ? 3 : 4))
    }

    private func showModeIntro(_ mode: GameMode) {
        switch mode {
        case .blitz:
            showAnnouncement(title: .blitz, subtitle: .blitzInfo, factor: nil,
                             accent: .systemOrange, centered: false, duration: 4)
        case .daily:
            showAnnouncement(title: .daily, subtitle: .dailyInfo, factor: nil,
                             accent: .systemPurple, centered: false, duration: 4)
        case .endless, .weekly: break
        }
    }

    private func showAnnouncement(title: GameText, subtitle: GameText, factor: ScoreFactor?,
                                  accent: SKColor, centered: Bool, duration: Double) {
        removeCameraEffect(named: "stageBanner")
        let height: CGFloat = factor == nil ? 112 : 145
        let banner = SKShapeNode(rectOf: CGSize(width: 324, height: height), cornerRadius: 26)
        banner.name = "stageBanner"
        banner.fillColor = .white
        banner.strokeColor = accent
        banner.lineWidth = 3
        banner.zPosition = 105
        banner.position.y = centered ? 0 : size.height * 0.25
        let titlePlate = SKShapeNode(rectOf: CGSize(width: 310, height: 54), cornerRadius: 19)
        titlePlate.fillColor = accent
        titlePlate.strokeColor = .clear
        titlePlate.position.y = height / 2 - 34
        titlePlate.zPosition = 1
        banner.addChild(titlePlate)

        let heading = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        heading.fontSize = 36
        heading.fontColor = .white
        heading.verticalAlignmentMode = .center
        heading.position.y = titlePlate.position.y
        heading.zPosition = 2
        localize(heading, width: 294) { $0.caps(title) }
        banner.addChild(heading)

        let detail = SKLabelNode(fontNamed: "AvenirNext-Bold")
        detail.fontSize = 26
        detail.fontColor = accent
        detail.verticalAlignmentMode = .center
        detail.position.y = factor == nil ? -27 : -15
        detail.zPosition = 2
        localize(detail, width: 300) { $0.caps(subtitle) }
        banner.addChild(detail)
        if let factor {
            let multiplier = SKLabelNode(fontNamed: "AvenirNext-Bold")
            multiplier.fontSize = 19
            multiplier.fontColor = SKColor(red: 0.10, green: 0.16, blue: 0.36, alpha: 1)
            multiplier.verticalAlignmentMode = .center
            multiplier.position.y = -47
            multiplier.zPosition = 2
            localize(multiplier, width: 298) { $0(.newFactor) + "  " + factor.caption(in: $0) }
            banner.addChild(multiplier)
        }

        banner.alpha = 0
        let scale: CGFloat = centered ? 1 : 0.94
        banner.setScale(reduceMotion ? scale : scale * 0.84)
        boardCamera.addChild(banner)
        if !reduceMotion {
            banner.run(.sequence([.scale(to: scale * 1.05, duration: 0.20),
                                  .scale(to: scale, duration: 0.13)]))
        }
        banner.run(.sequence([.fadeIn(withDuration: 0.18), .wait(forDuration: duration - 0.50),
                              .fadeOut(withDuration: 0.32), .removeFromParent()]))
    }

    private func showBoardPulse(_ accent: SKColor) {
        if !reduceMotion {
            removeCameraEffect(named: "levelPulse")
            let pulse = SKShapeNode(rectOf: CGSize(width: size.width - 6, height: size.height - 6), cornerRadius: 18)
            pulse.name = "levelPulse"
            pulse.fillColor = accent.withAlphaComponent(0.10)
            pulse.strokeColor = accent
            pulse.lineWidth = 6
            pulse.glowWidth = 8
            pulse.alpha = 0
            pulse.zPosition = 12
            boardCamera.addChild(pulse)
            pulse.run(.sequence([.fadeAlpha(to: 0.85, duration: 0.09), .fadeOut(withDuration: 0.34),
                                 .removeFromParent()]))
        }
    }

    private var effectiveGravity: PlayVector {
        manager?.weekly?.gravity(tiltPhysics.gravity, elapsed: clock.elapsed) ?? tiltPhysics.gravity
    }

    private func updateTilt() {
        manager?.tilt.update(in: view?.window)
        tiltPhysics.update(gravityX: manager?.tilt.gravityX, delta: frameDelta)
        let gravity = effectiveGravity
        let next = CGVector(dx: CGFloat(gravity.x), dy: CGFloat(gravity.y))
        let current = physicsWorld.gravity
        if next.dx != current.dx || next.dy != current.dy { physicsWorld.gravity = next }
        // Sleeping bodies must respond even if no collision event wakes them.
        let gravityRestored = current.dx == 0 && current.dy == 0 && next.dy != 0
        if gravityRestored || abs(tiltPhysics.tilt - lastWakeTilt) >= 0.025 {
            lastWakeTilt = tiltPhysics.tilt
            for block in blocks.values where block.id != hold?.id && incoming[block.id] == nil {
                if let body = block.physicsBody, body.isResting { body.isResting = false }
            }
        }
    }

    private func updateColorMagnet() {
        guard frameDelta > 0 else { return }
        // Keep the authoritative expiry check, but don't copy the
        // dictionary on frames where all entries are still valid.
        if magneticContacts.contains(where: { edge, expiry in
            expiry < clock.time || blocks[edge.low] == nil || blocks[edge.high] == nil
        }) {
            magneticContacts = magneticContacts.filter { edge, expiry in
                expiry >= clock.time && blocks[edge.low] != nil && blocks[edge.high] != nil
            }
        }
        var groups: [BlockColor: [BlockNode]] = [:]
        let heldID = hold?.id
        for (id, block) in blocks where id != heldID && incoming[id] == nil {
            groups[block.blockColor, default: []].append(block)
        }
        var impulses: [BlockID: PlayVector] = [:]
        for group in groups.values where group.count >= 2 {
            let ordered = group.sorted { $0.id < $1.id }
            var outlines: [BlockID: [PlayVector]] = [:]
            for (i, first) in ordered.enumerated() {
                guard let a = first.physicsBody else { continue }
                for j in ordered.indices.dropFirst(i + 1) {
                    let second = ordered[j]
                    guard let b = second.physicsBody else { continue }
                    let offset = PlayVector(x: Double(second.position.x - first.position.x),
                                            y: Double(second.position.y - first.position.y))
                    let captured = magneticContacts[ContactEdge(first.id, second.id)] != nil
                    let reach = captured ? ColorMagnet.captureReach : ColorMagnet.reach
                    let limit = 2 * BlockLayout.radius + reach
                    guard abs(offset.x) <= limit, abs(offset.y) <= limit else { continue }
                    let distanceSquared = offset.x * offset.x + offset.y * offset.y
                    guard distanceSquared > 0, distanceSquared <= limit * limit else { continue }
                    let distance = sqrt(distanceSquared)
                    if outlines[first.id] == nil {
                        outlines[first.id] = ContactGeometry.corners(
                            center: .init(x: Double(first.position.x), y: Double(first.position.y)),
                            angle: Double(first.zRotation))
                    }
                    if outlines[second.id] == nil {
                        outlines[second.id] = ContactGeometry.corners(
                            center: .init(x: Double(second.position.x), y: Double(second.position.y)),
                            angle: Double(second.zRotation))
                    }
                    guard let outlineA = outlines[first.id], let outlineB = outlines[second.id] else { continue }
                    let gap = ContactGeometry.distance(outlineA, outlineB)
                    let axis = offset * (1 / distance)
                    let relative = PlayVector(x: Double((a.velocity.dx - b.velocity.dx) * unitsPerVelocity),
                                              y: Double((a.velocity.dy - b.velocity.dy) * unitsPerVelocity))
                    let closing = relative.dot(axis)
                    let change = ColorMagnet.correction(gap: gap, relativeClosingSpeed: closing,
                                                       captured: captured, delta: frameDelta)
                    guard change > 0.01, gap > 2 || closing < -6 else { continue }
                    impulses[first.id, default: .zero] = impulses[first.id, default: .zero] + axis * change
                    impulses[second.id, default: .zero] = impulses[second.id, default: .zero] - axis * change
                }
            }
        }
        for (id, impulse) in impulses {
            guard let body = blocks[id]?.physicsBody else { continue }
            let change = impulse.limited(to: ColorMagnet.maximumCorrection)
            body.isResting = false
            body.applyImpulse(CGVector(dx: CGFloat(change.x) * body.mass / unitsPerVelocity,
                                       dy: CGFloat(change.y) * body.mass / unitsPerVelocity))
        }
    }

    private func occupiedArea(of block: BlockNode) -> Double {
        let center = PlayVector(x: Double(block.position.x), y: Double(block.position.y))
        let outline = ContactGeometry.corners(center: center, angle: Double(block.zRotation))
        return EndlessRescue.areaBelow(outline, line: CeilingLayout.dangerY(height: Double(size.height)))
    }

    private func checkRescue() {
        guard clock.time >= nextRescueCheck else { return }
        nextRescueCheck = clock.time + 0.15
        let area = blocks.values.reduce(0.0) { total, block in
            total + (hold?.id == block.id ? hold?.occupiedArea ?? 0 : occupiedArea(of: block))
        }
        let boardArea = Double(size.width) * CeilingLayout.dangerY(height: Double(size.height))
        let colors = Set(matchScanner.pairs.compactMap { pair in pair.first.flatMap { blocks[$0]?.blockColor } })
        rescue.observe(fill: area / boardArea, pairColors: colors)
    }

    private func aimTargets(color: BlockColor, excluding source: BlockID) -> Set<BlockID> {
        Set(matchScanner.pairs.flatMap { pair -> [BlockID] in
            guard pair.count == 2, let aID = pair.first, let bID = pair.last,
                  !pair.contains(source), pair.allSatisfy({ id in
                id != hold?.id && incoming[id] == nil && !fusingIDs.contains(id)
                    && blocks[id]?.blockColor == color
            }), let first = blocks[aID], let second = blocks[bID] else { return [] }
            let a = ContactGeometry.corners(center: .init(x: Double(first.position.x), y: Double(first.position.y)),
                                            angle: Double(first.zRotation))
            let b = ContactGeometry.corners(center: .init(x: Double(second.position.x), y: Double(second.position.y)),
                                            angle: Double(second.zRotation))
            return ContactGeometry.distance(a, b) <= BlockLayout.matchPadding ? pair : []
        })
    }

    private func planAimAssist(for block: BlockNode, velocity: PlayVector) {
        aimPlan = nil
        guard calibrated, velocity.length >= 160 else { return }
        let targets = aimTargets(color: block.blockColor, excluding: block.id)
        guard !targets.isEmpty else { return }
        let obstacles = blocks.values.filter { $0.id != block.id }.map {
            MatchPose(id: $0.id, color: $0.blockColor,
                      center: .init(x: Double($0.position.x), y: Double($0.position.y)),
                      angle: Double($0.zRotation), resting: false)
        }
        let origin = PlayVector(x: Double(block.position.x), y: Double(block.position.y))
        if let approach = AimAssist.approach(from: origin, velocity: velocity,
            acceleration: effectiveGravity * Double(unitsPerVelocity), width: Double(size.width),
            ceiling: Double(ceilingY), obstacles: obstacles, targets: targets) {
            aimPlan = (block.id, approach.target, clock.time + approach.time * 0.85, clock.time + approach.time)
        }
    }

    private func applyAimAssist() {
        guard let plan = aimPlan, clock.time >= plan.start else { return }
        aimPlan = nil
        guard clock.time < plan.end, let source = blocks[plan.source], let target = blocks[plan.target],
              let body = source.physicsBody, body.allContactedBodies().isEmpty,
              aimTargets(color: source.blockColor, excluding: source.id).contains(target.id) else { return }
        let offset = PlayVector(x: Double(target.position.x - source.position.x),
                                y: Double(target.position.y - source.position.y))
        guard offset.length <= BlockLayout.side * 1.25 else { return }
        let velocity = PlayVector(x: Double(body.velocity.dx * unitsPerVelocity),
                                  y: Double(body.velocity.dy * unitsPerVelocity))
        let corrected = AimAssist.corrected(velocity, toward: offset)
        let delta = corrected - velocity
        body.applyImpulse(CGVector(dx: CGFloat(delta.x) * body.mass / unitsPerVelocity,
                                   dy: CGFloat(delta.y) * body.mass / unitsPerVelocity))
    }

    private func processInput() {
        let queued = inputs
        inputs.removeAll(keepingCapacity: true)
        for input in queued {
            switch input {
            case let .bonus(launchedAt): collectBonus(launchedAt: launchedAt)
            case let .begin(point, neutral, time): beginHold(at: point, neutral: neutral, time: time)
            case let .move(point, time): moveHold(to: point, time: time)
            case let .end(point, time):
                moveHold(to: point, time: time)
                finishHold(throwAt: time)
            case .cancel: finishHold(throwAt: nil)
            }
        }
    }

    private func beginHold(at point: CGPoint, neutral: CGPoint, time: Double) {
        guard hold == nil else { return }
        aimPlan = nil
        let selected = blocks.values.filter { block in
            let local = block.convert(point, from: self)
            return abs(local.x) <= BlockNode.side/2+6 && abs(local.y) <= BlockNode.side/2+6
        }.min { a,b in
            let first = hypot(a.position.x-point.x, a.position.y-point.y)
            let second = hypot(b.position.x-point.x, b.position.y-point.y)
            return first == second ? a.id < b.id : first < second
        }
        guard let block = selected, let body = block.physicsBody else { return }
        magneticContacts = magneticContacts.filter { edge, _ in edge.low != block.id && edge.high != block.id }
        if preciseID == block.id { preciseID = nil }
        overflow.rescue(block.id)
        finishIncoming(block)
        body.usesPreciseCollisionDetection = false
        body.isResting = false
        body.affectedByGravity = false
        body.velocity = .zero
        body.angularVelocity = 0
        block.highlight(true)
        matchScanner.invalidate()
        hold = Hold(id: block.id, offset: CGPoint(x: block.position.x-neutral.x, y: block.position.y-neutral.y),
                    target: block.position, samples: [sample(neutral, time)],
                    occupiedArea: occupiedArea(of: block))
        manager?.haptics.grab()
        manager?.audio.cue(.grab)
    }

    private func sample(_ point: CGPoint, _ time: Double) -> DragSample {
        DragSample(position: PlayVector(x: Double(point.x), y: Double(point.y)), time: time)
    }

    private func moveHold(to point: CGPoint, time: Double) {
        guard var item = hold else { return }
        // Keep the root inside the board. Its physical body remains dynamic.
        let margin = CGFloat(BlockLayout.dragMargin)
        item.target = CGPoint(x: min(size.width-margin, max(margin, point.x+item.offset.x)),
                              y: min(ceilingY-margin, max(margin, point.y+item.offset.y)))
        if item.samples.last?.time == time { item.samples.removeLast() }
        item.samples.append(sample(point, time))
        item.samples = Array(item.samples.filter { $0.time >= time-0.081 }.suffix(8))
        hold = item
    }

    private func finishHold(throwAt time: Double?) {
        guard let item = hold else { return }
        hold = nil
        matchScanner.invalidate()
        guard let block = blocks[item.id], let body = block.physicsBody else { return }
        body.affectedByGravity = true
        body.isResting = false
        block.highlight(false)
        guard let time else { body.velocity = .zero; body.angularVelocity = 0; return }
        recolorGate.release(item.id)
        let target = ThrowModel.velocity(samples: item.samples, at: time)
        if target.y > 100 { spawnProtected.remove(item.id) }
        if let last = preciseID { blocks[last]?.physicsBody?.usesPreciseCollisionDetection = false }
        let desired = CGVector(dx: CGFloat(target.x)/unitsPerVelocity, dy: CGFloat(target.y)/unitsPerVelocity)
        let impulse = CGVector(dx: (desired.dx-body.velocity.dx)*body.mass,
                               dy: (desired.dy-body.velocity.dy)*body.mass)
        let deltaSpeed = hypot(desired.dx-body.velocity.dx, desired.dy-body.velocity.dy)*unitsPerVelocity
        body.applyImpulse(impulse)
        if target.length >= 90 {
            manager?.audio.cue(.toss, strength: Float(0.36 + 0.64 * min(1, target.length / 960)))
        }
        manager?.haptics.release(speed: target.length, deltaSpeed: Double(deltaSpeed))
        preciseID = target.length > 160 ? item.id : nil
        preciseUntil = clock.time+0.6
        body.usesPreciseCollisionDetection = preciseID != nil
        planAimAssist(for: block, velocity: target)
    }

    // Audio-only sampling. Damage, matches and floor contacts remain frame accurate.
    private func sampleStackWarning() {
        guard clock.activeTime >= nextWarningSample else { return }
        nextWarningSample = clock.activeTime + 0.1
        guard let manager, manager.audio.effectsVolume > 0 else { return }
        let line = CeilingLayout.dangerY(height: Double(size.height))
        var clearance = Double.infinity
        for (id, block) in blocks where id != hold?.id {
            let y = Double(block.position.y)
            guard y + BlockLayout.radius > line - 54, incoming[id] == nil,
                  !spawnProtected.contains(id), !fusingIDs.contains(id),
                  let body = block.physicsBody,
                  body.isResting || hypot(body.velocity.dx, body.velocity.dy) * unitsPerVelocity < 45
            else { continue }
            clearance = min(clearance, line - y - ContactGeometry.verticalExtent(angle: Double(block.zRotation)))
        }
        if physicsCues.danger(clearance: clearance, time: clock.activeTime),
           clearance > 0 || manager.mode.usesOverflow {
            manager.audio.cue(.danger)
        }
    }

    private func playLanding(_ speed: Double) {
        if physicsCues.landing(speed: speed, time: clock.activeTime) {
            manager?.audio.cue(.land, strength: Float(min(1, 0.45 + speed / 900)))
        }
    }

    override func didSimulatePhysics() {
        let events = recorder.drain()
        guard !clock.isSuspended, !clock.preparing, manager?.isGameOver != true else { return }
        if let wall = physicsBody {
            let wallID = ObjectIdentifier(wall)
            for event in events where event.floorHit && (event.first == wallID || event.second == wallID) {
                let other = event.first == wallID ? event.second : event.first
                if let hold, let held = blocks[hold.id]?.physicsBody, ObjectIdentifier(held) == other { continue }
                playLanding(Double(event.floorSpeed * unitsPerVelocity))
            }
        }
        // Retire the visuals in this simulation pass, even during hitstop.
        // Changes to the guided body itself remain deferred to update().
        let wall = physicsBody.map { ObjectIdentifier($0) }
        let roof = ceiling.physicsBody.map { ObjectIdentifier($0) }
        for id in incoming.keys where !incomingContacts.contains(id) {
            guard let block = blocks[id], let body = block.physicsBody else { continue }
            let identifier = ObjectIdentifier(body)
            if body.allContactedBodies().contains(where: {
                $0.categoryBitMask & PhysicsCategory.block != 0
            }) || events.contains(where: { event in
                guard event.first == identifier || event.second == identifier else { return false }
                let other = event.first == identifier ? event.second : event.first
                return other == wall ? event.floorHit : other != roof
            }) || descentClearance(block) <= DescentContact.tolerance {
                incomingContacts.insert(id)
                stopTrail(block)
            }
        }
        guard clock.remainingHitstop == 0 else { return }
        calibrateVelocity()
        if let plan = aimPlan, let body = blocks[plan.source]?.physicsBody {
            let id = ObjectIdentifier(body)
            if !body.allContactedBodies().isEmpty || events.contains(where: { $0.first == id || $0.second == id }) {
                aimPlan = nil
            }
        }
        if manager?.mode == .endless { inspectCeiling(events: events) }
        guard pendingGroups.isEmpty else { return }

        let snapshot = matchSnapshot(events: events)
        let poses = snapshot.poses
        let edges = snapshot.edges

        for edge in edges {
            guard let first = blocks[edge.low], let second = blocks[edge.high],
                  first.blockColor == second.blockColor else { continue }
            magneticContacts[edge] = clock.time + ColorMagnet.captureDuration
        }

        // The scanner uses the exact live poses, true contacts, and 60 Hz
        // independent geometry scans. It also scans immediately on a contact
        // change, even if that change arrives between scheduled scans.
        if let groups = matchScanner.scan(poses: poses, physicalEdges: edges, at: clock.time) {
            let eligible = recolorGate.eligible(groups)
            let decision = clusterFuse.inspect(components: eligible, at: clock.time)
            pendingGroups = decision.ready
            fusingIDs = decision.fusing.union(decision.ready.joined())
            if manager?.mode == .endless { checkRescue() }
            for (id, block) in blocks {
                block.setFusing(decision.fusing.contains(id))
            }
        }
    }

    private func matchSnapshot(includingHeld: Bool = false, events: [ContactRecorder.Pair])
        -> (poses: [MatchPose], edges: Set<ContactEdge>) {
        let heldID = includingHeld ? nil : hold?.id
        var bodyIDs: [ObjectIdentifier: BlockID] = [:]
        bodyIDs.reserveCapacity(blocks.count)
        var poses: [MatchPose] = []
        poses.reserveCapacity(blocks.count)
        for (id, block) in blocks where id != heldID {
            guard let body = block.physicsBody else { continue }
            bodyIDs[ObjectIdentifier(body)] = id
            poses.append(MatchPose(id: id, color: block.blockColor,
                                   center: PlayVector(x: Double(block.position.x), y: Double(block.position.y)),
                                   angle: Double(block.zRotation), resting: body.isResting))
        }
        var edges: Set<ContactEdge> = []
        for event in events {
            if let a = bodyIDs[event.first], let b = bodyIDs[event.second] { edges.insert(ContactEdge(a,b)) }
        }
        for (id, block) in blocks where id != heldID {
            guard let body = block.physicsBody else { continue }
            for other in body.allContactedBodies() {
                if let otherID = bodyIDs[ObjectIdentifier(other)] { edges.insert(ContactEdge(id,otherID)) }
            }
        }

        return (poses, edges)
    }

    private func inspectCeiling(events: [ContactRecorder.Pair]) {
        guard let roof = ceiling.physicsBody else { return }
        let roofID = ObjectIdentifier(roof)
        let roofBodies = Set(events.compactMap { event -> ObjectIdentifier? in
            if event.first == roofID { return event.second }
            if event.second == roofID { return event.first }
            return nil
        })
        var touching: Set<BlockID> = []
        var impacts: Set<BlockID> = []
        for (id, block) in blocks {
            guard let body = block.physicsBody else { continue }
            let point = PlayVector(x: Double(block.position.x), y: Double(block.position.y))
            let near = CeilingLayout.touching(center: point, angle: Double(block.zRotation), height: Double(size.height))
            if !near { spawnProtected.remove(id) }
            guard incoming[id] == nil, id != hold?.id else { continue }
            let bodyID = ObjectIdentifier(body)
            let roofImpact = roofBodies.contains(bodyID)
            // A newly born block may begin in the warning band. Arm it only
            // after it exits, is deliberately thrown upward, hits the roof, or
            // actually settles atop the pile while still in the warning band.
            if spawnProtected.contains(id) {
                let slow = body.isResting || hypot(body.velocity.dx, body.velocity.dy)*unitsPerVelocity < 35
                let supportedByBlock = near && slow && body.allContactedBodies().contains {
                    $0.categoryBitMask & PhysicsCategory.block != 0
                }
                guard roofImpact || (near && slow && supportedByBlock) else { continue }
                spawnProtected.remove(id)
            }
            if near { touching.insert(id) }
            if roofImpact { impacts.insert(id) }
        }
        if ceilingHazard.inspect(touching: touching, impacts: impacts, at: clock.time) {
            pendingDamage = true
        }
    }

    private func calibrateVelocity() {
        // SpriteKit's public velocity and scene units may differ. Estimate
        // their relationship from unobstructed movement once per run.
        guard !calibrated, frameDelta >= 0.003, frameDelta <= 0.05 else { return }
        var ratios: [CGFloat] = []
        for (id, old) in motionSamples {
            guard let block = blocks[id], let body = block.physicsBody, body.allContactedBodies().isEmpty else { continue }
            let speed = hypot((old.velocity.dx+body.velocity.dx)/2, (old.velocity.dy+body.velocity.dy)/2)
            let distance = hypot(block.position.x-old.position.x,block.position.y-old.position.y)
            if speed > 0.1, distance > 0.003 {
                let ratio = distance/(speed*CGFloat(frameDelta))
                if ratio.isFinite, ratio >= 0.5, ratio <= 250 { ratios.append(ratio) }
            }
        }
        if !ratios.isEmpty {
            ratios.sort()
            unitsPerVelocity = ratios[ratios.count/2]
            calibrated = true
        }
    }

    private struct FragmentEvent {
        let time: Double
        let position: CGPoint
        let color: SKColor
        let velocity: CGVector
        let level: Int
    }

    private var fragments: [FragmentEvent] = []

    private func emitFragments() {
        for index in fragments.indices.reversed() where fragments[index].time <= clock.presentationTime {
            let event = fragments.remove(at: index)
            burstRenderer.burst(in: self, at: event.position, color: event.color,
                                velocity: event.velocity, level: event.level, reduceMotion: reduceMotion, budget: renderBudget)
        }
    }

    private func resolvePendingGroups() {
        let groups = pendingGroups
        pendingGroups.removeAll(keepingCapacity: true)
        let valid = groups.map { $0.compactMap { blocks[$0] } }.filter { $0.count >= 3 }
        guard let manager, !valid.isEmpty else { return }
        let sizes = valid.map(\.count)
        let centers = valid.map { group in
            CGPoint(x: group.map { $0.position.x }.reduce(0, +) / CGFloat(group.count),
                    y: group.map { $0.position.y }.reduce(0, +) / CGFloat(group.count))
        }
        let festival = manager.weekly?.tripleBlast == true
        func makesCross(_ size: Int) -> Bool { size == 4 || (festival && size == 3) }
        let crosses = valid.indices.filter { makesCross(sizes[$0]) }.map {
            PlayVector(x: Double(centers[$0].x), y: Double(centers[$0].y))
        }
        let reward = MatchReward(sizes: sizes, multiplier: manager.multiplier)
        let matched = Set(valid.flatMap { $0.map(\.id) })
        var extra: Set<BlockID>
        if reward.boardClear {
            extra = Set(blocks.keys).subtracting(matched)
        } else if crosses.isEmpty {
            extra = []
        } else {
            let poses = blocks.mapValues {
                BlastPose(center: PlayVector(x: Double($0.position.x), y: Double($0.position.y)),
                          angle: Double($0.zRotation))
            }
            extra = reward.extraBlocks(poses: poses, matched: matched, crosses: crosses)
        }
        var ripple = Set<BlockID>()
        var triggered = false
        if !reward.boardClear && matched.union(extra).contains(where: { Relay.kind($0, mode: manager.mode) != nil }) {
            let poses = blocks.mapValues { BlastPose(center: PlayVector(x: Double($0.position.x), y: Double($0.position.y)), angle: 0) }
            var sources = matched.union(extra)
            for _ in 0..<2 {
                for id in sources.sorted().filter({ Relay.kind($0, mode: manager.mode) != nil }).prefix(renderBudget == .full ? 2 : 1) {
                    guard let kind = Relay.kind(id, mode: manager.mode), let block = blocks[id] else { continue }
                    triggered = true
                    showShockwave(at: block.position, color: kind == .pulse ? .cyan : .yellow, relay: kind)
                }
                sources = Relay.wave(sources, poses: poses, mode: manager.mode, excluding: matched.union(extra))
                ripple.formUnion(sources)
                extra.formUnion(sources)
                if sources.isEmpty { break }
            }
        }
        let retired = matched.union(extra)
        let previousBonus = manager.blitz.bonusSeconds
        let frenzy = bonuses.isActive(.frenzy, at: clock.activeTime)
        manager.resolve(sizes: sizes, cleared: extra.count, at: clock.time, elapsed: clock.elapsed,
                        frenzy: frenzy, relay: triggered)
        let boostedBonus = reward.bonus(count: extra.count) * manager.lastScoreBoost
        let earnedTime = manager.blitz.bonusSeconds - previousBonus
        if earnedTime > 0, manager.blitz.fever == 0 { showFever(earnedTime: earnedTime) }
        let level = manager.playMatchFeedback(sizes: sizes, relay: triggered)
        cameraShake.begin(level: level, reduceMotion: reduceMotion)
        if let hold, retired.contains(hold.id) {
            self.hold = nil
            activeTouch = nil
            inputs.removeAll()
        }
        if let plan = aimPlan, retired.contains(plan.source) || retired.contains(plan.target) {
            aimPlan = nil
        }
        let largest = sizes.max() ?? 3
        let source = centers[sizes.firstIndex(of: largest) ?? 0]
        if reward.boardClear {
            // Leave the preview and the run intact. Nothing spawns under the banner.
            spawnBlockedUntil = clock.time + 0.95
            rescue = EndlessRescue()
            recolorGate = RecolorMatchGate()
            clusterFuse = ClusterFuse()
            pendingDamage = false
            ceilingHazard = CeilingHazard()
            magneticContacts.removeAll()
            showClear(at: source, bonus: boostedBonus)
        }
        fusingIDs.subtract(retired)
        for id in retired.sorted() {
            guard let block = blocks.removeValue(forKey: id) else { continue }
            let distance = hypot(block.position.x - source.x, block.position.y - source.y)
            let delay = reward.boardClear && !reduceMotion ? 0.32 * Double(distance / hypot(size.width, size.height)) : 0
            retire(block, delay: ripple.contains(id) && !reduceMotion ? 0.09 : delay, level: level)
        }
        matchScanner.invalidate()
        var bonus = reward.boardClear ? 0 : boostedBonus
        for index in valid.indices {
            guard sizes.indices.contains(index), centers.indices.contains(index),
                  let first = valid[index].first else { continue }
            let color = BlockNode.tint(first.blockColor)
            if makesCross(sizes[index]) { showCross(at: centers[index], color: color) }
            let share = sizes[index] == largest ? bonus : 0
            bonus -= share
            let earned = manager.lastMatchPoints(for: sizes[index]) + share
            showPoints(earned, color: color, at: centers[index], combo: manager.multiplier > 1 || makesCross(sizes[index]))
        }
        clock.hitstop()
        physicsWorld.speed = 0
    }

    private func showFever(earnedTime: Double) {
        removeCameraEffect(named: "fever")
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.name = "fever"
        label.fontSize = 31
        localize(label, width: 300) { $0.caps(.fever) + "!  " + $0.bonus(earnedTime) }
        label.fontColor = SKColor(red: 0.78, green: 0.10, blue: 0.36, alpha: 1)
        label.position = CGPoint(x: 0, y: size.height * 0.24)
        label.zPosition = 100
        boardCamera.addChild(label)
        let rise = SKAction.moveBy(x: 0, y: reduceMotion ? 0 : 16, duration: 0.32)
        label.run(.sequence([rise, .wait(forDuration: 1.55), .fadeOut(withDuration: 0.25), .removeFromParent()]))
    }

    private func retire(_ block: BlockNode, delay: Double, level: Int) {
        let velocity = block.physicsBody?.velocity ?? .zero
        fragments.append(FragmentEvent(time: clock.presentationTime + delay, position: block.position,
            color: BlockNode.tint(block.blockColor),
            velocity: CGVector(dx: velocity.dx * unitsPerVelocity, dy: velocity.dy * unitsPerVelocity),
            level: level))
        stopTrail(block)
        recolorGate.remove(block.id)
        incoming.removeValue(forKey: block.id)
        incomingContacts.remove(block.id)
        spawnProtected.remove(block.id)
        if preciseID == block.id { preciseID = nil }
        block.physicsBody = nil
        block.setFusing(false)
        block.zPosition = 19
        block.run(.sequence([.wait(forDuration: delay),
                             .group([.scale(to: 0.12, duration: 0.085), .fadeOut(withDuration: 0.085)]),
                             .removeFromParent()]))
    }

    private func showCross(at center: CGPoint, color: SKColor) {
        let lengths = [size.width - center.x, size.height - center.y, center.x, center.y]
        for (i, length) in lengths.enumerated() {
            let ray = SKSpriteNode(color: color, size: CGSize(width: length, height: 11))
            ray.anchorPoint = CGPoint(x: 0, y: 0.5)
            ray.position = center
            ray.zRotation = CGFloat(i) * .pi / 2
            ray.zPosition = 25
            let core = SKSpriteNode(color: .white, size: CGSize(width: length, height: 4))
            core.anchorPoint = ray.anchorPoint
            core.zPosition = 1
            ray.addChild(core)
            ray.xScale = reduceMotion ? 1 : 0.01
            addChild(ray)
            ray.run(.sequence([.scaleX(to: 1, duration: 0.09),
                               .group([.fadeOut(withDuration: 0.15), .scaleY(to: 0.1, duration: 0.15)]),
                               .removeFromParent()]))
        }
    }

    private func showShockwave(at origin: CGPoint, color: SKColor, relay: Relay? = nil) {
        if !reduceMotion {
            let radius = hypot(max(origin.x, size.width - origin.x), max(origin.y, size.height - origin.y))
            for i in 0..<(renderBudget == .full ? 2 : 1) {
                let ring = relay == .beam ? SKShapeNode(rectOf: CGSize(width: size.width * 2, height: 52), cornerRadius: 22) : SKShapeNode(circleOfRadius: relay == .pulse ? 100 : radius)
                ring.position = origin
                ring.zPosition = 24
                ring.strokeColor = i == 0 ? .white : color
                ring.glowWidth = 10
                ring.lineWidth = 6
                ring.setScale(0.01)
                addChild(ring)
                ring.run(.sequence([.wait(forDuration: Double(i) * 0.06),
                                    .group([.scale(to: 1, duration: 0.56), .fadeOut(withDuration: 0.38)]),
                                    .removeFromParent()]))
            }
        }
    }

    private func showClear(at origin: CGPoint, bonus: Int64) {
        showShockwave(at: origin, color: .systemPink)
        let banner = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        banner.fontSize = 38
        localize(banner, width: 262) { $0.caps(.clear) }
        banner.fontColor = SKColor(red: 0.05, green: 0.34, blue: 0.77, alpha: 1)
        banner.position = cameraCenter
        banner.verticalAlignmentMode = .center
        banner.zPosition = 40
        let scale = min(1, size.width * 0.84 / max(1, banner.frame.width))
        let plate = SKShapeNode(rectOf: CGSize(width: max(286, banner.frame.width + 28), height: 105),
                                cornerRadius: 26)
        plate.fillColor = SKColor(red: 1, green: 0.98, blue: 0.92, alpha: 0.98)
        plate.strokeColor = SKColor(red: 1, green: 0.71, blue: 0.20, alpha: 1)
        plate.lineWidth = 2.5
        plate.position.y = -11
        plate.zPosition = -1
        banner.addChild(plate)
        let points = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        points.text = "+\(bonus)"
        points.fontSize = 26
        points.fontColor = SKColor(red: 0.76, green: 0.30, blue: 0.05, alpha: 1)
        points.position.y = -37
        points.zPosition = 1
        banner.addChild(points)
        decorate(banner, count: 10)
        banner.setScale(reduceMotion ? scale : 0.1)
        banner.alpha = 0
        addChild(banner)
        if !reduceMotion {
            banner.run(.sequence([.wait(forDuration: 0.24), .scale(to: scale * 1.1, duration: 0.13),
                                  .scale(to: scale, duration: 0.09)]))
            banner.run(.sequence([.wait(forDuration: 0.34), .rotate(toAngle: 0.05, duration: 0.07),
                                  .rotate(toAngle: -0.045, duration: 0.10), .rotate(toAngle: 0, duration: 0.09)]))
        }
        banner.run(.sequence([.wait(forDuration: 0.24), .fadeIn(withDuration: 0.09),
                              .wait(forDuration: 0.39), .fadeOut(withDuration: 0.21), .removeFromParent()]))
    }

    private func decorate(_ label: SKLabelNode, count: Int) {
        let width = label.frame.width
        for i in 0..<count {
            let star = SKSpriteNode(texture: ArcadeTextures.sparkle)
            star.position.x = width * (CGFloat(i) / CGFloat(count - 1) - 0.5)
            star.position.y = (i.isMultiple(of: 2) ? -1 : 1) * label.fontSize * 0.51
            star.color = i.isMultiple(of: 2) ? .systemYellow : .white
            star.colorBlendFactor = 1
            star.zPosition = 1
            star.setScale(0.6)
            label.addChild(star)
            if !reduceMotion && renderBudget == .full {
                star.run(.repeatForever(.sequence([.fadeAlpha(to: 0.14, duration: 0.09 + Double(i % 3) * 0.03),
                                                  .fadeIn(withDuration: 0.11)])))
            }
        }
    }

    private func showPoints(_ points: Int64, color: SKColor, at center: CGPoint, combo: Bool) {
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = "+\(points)"
        label.verticalAlignmentMode = .center
        label.fontSize = 19
        label.fontColor = color
        label.zPosition = 30
        if combo {
            let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            title.fontSize = 17
            localize(title, width: 80) { $0(.combo) + "!" }
            title.fontColor = .systemPink
            title.verticalAlignmentMode = .center
            title.position.y = 21
            decorate(title, count: 4)
            label.addChild(title)
        }
        let margin = max(combo ? 46 : 0, label.frame.width * 0.57 + 4)
        label.position = CGPoint(x: min(size.width - margin, max(margin, center.x)),
                                 y: min(size.height - (combo ? 56 : 32), max(16, center.y + 9)))
        addChild(label)
        if !reduceMotion {
            label.setScale(0.78)
            let jump = SKAction.moveBy(x: 0, y: 15, duration: 0.13)
            jump.timingMode = .easeOut
            label.run(.sequence([.group([jump, .scale(to: 1.12, duration: 0.13)]),
                                 .group([.moveBy(x: 0, y: -5, duration: 0.11),
                                         .scale(to: 1, duration: 0.11)])]))
        }
        label.run(.sequence([.wait(forDuration: 0.26), .fadeOut(withDuration: 0.21), .removeFromParent()]))
    }

    private func updateIncoming() {
        // Snapshot the keys because landing retires an incoming entry.
        for id in incoming.keys.sorted() { updateIncoming(id: id) }
    }

    private func descentClearance(_ block: BlockNode) -> Double {
        let center = PlayVector(x: Double(block.position.x), y: Double(block.position.y))
        var clearance = center.y - BlockLayout.side / 2
        let outline = ContactGeometry.corners(center: center, angle: 0)
        for other in blocks.values where other.id != block.id {
            if clearance <= DescentContact.tolerance { break }
            let point = PlayVector(x: Double(other.position.x), y: Double(other.position.y))
            clearance = min(clearance, DescentContact.clearance(from: center, polygon: outline,
                                                               to: point, angle: Double(other.zRotation)))
        }
        return clearance
    }

    private func updateIncoming(id: BlockID) {
        guard let difficulty = incoming[id], let block = blocks[id], let body = block.physicsBody else {
            incoming.removeValue(forKey: id)
            incomingContacts.remove(id)
            return
        }
        let clearance = incomingContacts.contains(id) ? 0 : descentClearance(block)
        if clearance <= DescentContact.tolerance {
            if Double(block.position.y) <= BlockLayout.side / 2 + DescentContact.tolerance {
                playLanding(270)
            }
            finishIncoming(block)
            return
        }
        if clock.progressFrozen {
            body.velocity = .zero
            body.angularVelocity = 0
            return
        }
        // The first unobstructed frame calibrates SpriteKit's physics units
        // using a deliberately small probe. Then accelerate from travel
        // while retaining the gentle landing and normal physics after contact.
        let distanceFallen = CeilingLayout.spawnY(height: Double(size.height)) - Double(block.position.y)
        let speed = calibrated ? CGFloat(SpawnCadence.approachSpeed(
            distanceFallen: distanceFallen, clearance: clearance, difficulty: difficulty))/unitsPerVelocity : 2
        body.isResting = false
        let lateral = calibrated ? tiltPhysics.incomingHorizontalSpeed(
            verticalSpeed: Double(speed * unitsPerVelocity),
            previous: Double(body.velocity.dx * unitsPerVelocity),
            centerX: Double(block.position.x), width: Double(size.width), delta: frameDelta) : 0
        body.velocity = CGVector(dx: CGFloat(lateral)/unitsPerVelocity, dy: -speed)
        if let ribbon = block.childNode(withName: "descent") {
            let target = max(-0.23, min(0.23, atan2(body.velocity.dx, speed)))
            ribbon.zRotation += (target - ribbon.zRotation) * CGFloat(1 - exp(-14 * frameDelta))
        }
        body.angularVelocity = 0
    }

    private func finishIncoming(_ block: BlockNode) {
        guard incoming.removeValue(forKey: block.id) != nil else { return }
        stopTrail(block)
        incomingContacts.remove(block.id)
        guard let body = block.physicsBody else { return }
        body.affectedByGravity = true
        body.allowsRotation = true
        body.linearDamping = 0.35
        body.restitution = 0.32
        body.usesPreciseCollisionDetection = false
        body.velocity = .zero
        body.angularVelocity = 0
        body.isResting = false
    }

    private func spawnIfDue() {
        guard !clock.progressFrozen, !bonuses.blocksSpawning(at: clock.activeTime),
              clock.time >= spawnBlockedUntil, let manager else { return }
        let difficulty = manager.difficulty
        if let daily = manager.daily {
            guard daily.isDue(at: clock.time), incoming.count < difficulty.maximumIncoming else { return }
        } else {
            guard spawnCadence.takeSlot(at: clock.time, incomingCount: incoming.count,
                                       difficulty: difficulty) else { return }
        }
        guard blocks.count < SpawnCadence.safetyCapacity(width: Double(size.width),
                                                        height: Double(size.height)) else { return }
        let positions = BlockLayout.spawnLanes(width: Double(size.width)).map { CGFloat($0) }
        let spawnY = CGFloat(CeilingLayout.spawnY(height: Double(size.height)))
        let candidates = (0..<positions.count).map { offset in
            CGPoint(x: positions[(spawnIndex+offset)%positions.count], y: spawnY)
        }
        guard let position = candidates.first(where: { candidate in
            let center = PlayVector(x: Double(candidate.x), y: Double(candidate.y))
            let polygon = ContactGeometry.corners(center: center, angle: 0)
            return !blocks.values.contains { block in
                let other = PlayVector(x: Double(block.position.x), y: Double(block.position.y))
                guard (other-center).length < BlockLayout.spawnClearance else { return false }
                let occupied = ContactGeometry.corners(center: other, angle: Double(block.zRotation))
                return ContactGeometry.distance(polygon, occupied) < 2
            }
        }) else {
            // A full board must not skip a daily color or run the lane search at 120 Hz.
            if manager.mode == .daily { spawnBlockedUntil = clock.time + 0.1 }
            return
        }
        let color: BlockColor
        switch manager.mode {
        case .daily:
            guard let accepted = manager.acceptDailyDrop(at: clock.time) else { return }
            color = accepted
        case .endless:
            let next = rescue.color(forSuccessfulSpawn: difficulty.palette, roll: Double.random(in: 0..<1))
            color = manager.consumePreview(next: next)
        case .blitz, .weekly:
            color = manager.consumePreview(next: manager.palette.randomElement() ?? .mint)
        }
        addBlock(color: color, at: position, incoming: true)
        spawnIndex += 1
    }
}
