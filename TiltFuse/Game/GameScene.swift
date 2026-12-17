import SpriteKit

@MainActor
final class GameScene: SKScene {
    static let boardSize = CGSize(width: 360, height: 600)

    private enum Input {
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

    private var manager: GameManager?
    private let recorder = ContactRecorder()
    private let burstRenderer = BurstRenderer()
    private let boardCamera = SKCameraNode()
    private let ceiling = SKShapeNode()
    private var ceilingHazard = CeilingHazard()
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
    private let spectrum = SKSpriteNode()
    private var lastHueUpdate = -1.0
    var reduceMotion = false {
        didSet {
            guard reduceMotion != oldValue else { return }
            spectrum.colorBlendFactor = reduceMotion ? 0 : 0.35
            for id in incoming.keys {
                if let block = blocks[id] {
                    if reduceMotion { stopTrail(block) } else { startTrail(block) }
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
    private var previousFrame: TimeInterval?
    private var frameDelta = 0.0
    private var motionSamples: [BlockID: MotionSample] = [:]
    private var unitsPerVelocity: CGFloat = 1
    private var calibrated = false

    static func makeDemo(manager: GameManager, size: CGSize = boardSize) -> GameScene {
        let scene = GameScene(size: size)
        scene.manager = manager
        scene.scaleMode = .aspectFit
        scene.backgroundColor = SKColor(red: 0.86, green: 0.97, blue: 1, alpha: 1)
        scene.physicsWorld.gravity = CGVector(dx: 0, dy: CGFloat(JuiceTuning.gravity))
        scene.boardCamera.position = scene.cameraCenter
        scene.addChild(scene.boardCamera)
        scene.camera = scene.boardCamera
        // Anchor the background to the camera so shake never exposes empty edges.
        let backdrop = scene.spectrum
        backdrop.texture = ArcadeTextures.board(size: size)
        backdrop.size = size
        backdrop.color = .white
        backdrop.colorBlendFactor = 0.35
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
        danger.fillColor = SKColor(red: 1, green: 0.16, blue: 0.23, alpha: 0.065)
        danger.strokeColor = .clear
        danger.zPosition = -1
        scene.addChild(danger)
        let linePath = CGMutablePath()
        linePath.move(to: CGPoint(x: 0, y: dangerY))
        linePath.addLine(to: CGPoint(x: size.width, y: dangerY))
        let dangerLine = SKShapeNode(path: linePath)
        dangerLine.strokeColor = SKColor(red: 1, green: 0.27, blue: 0.32, alpha: 0.85)
        dangerLine.lineWidth = 2
        dangerLine.glowWidth = 2
        dangerLine.zPosition = 2
        scene.addChild(dangerLine)

        var random = SystemRandomNumberGenerator()
        let colors = DifficultyProfile.starterColors(using: &random)
        for (position, color) in zip(BlockLayout.starterPositions(using: &random), colors) {
            scene.addBlock(color: color, at: CGPoint(x: CGFloat(position.x), y: CGFloat(position.y)))
        }
        return scene
    }

    private func addBlock(color: BlockColor, at position: CGPoint, incoming: Bool = false) {
        nextID += 1
        let id = BlockID(rawValue: nextID)
        let node = BlockNode(id: id, color: color)
        node.position = position
        node.zPosition = 1
        blocks[id] = node
        matchScanner.invalidate()
        if incoming, let body = node.physicsBody {
            self.incoming[id] = manager?.difficulty ?? .initial
            spawnProtected.insert(id)
            incomingContacts.remove(id)
            body.affectedByGravity = false
            body.allowsRotation = false
            body.linearDamping = 0
            body.restitution = 0
            body.usesPreciseCollisionDetection = true
        }
        addChild(node)
        if incoming && !reduceMotion { startTrail(node) }
    }

    private func startTrail(_ block: BlockNode) {
        let tint = BlockNode.tint(block.blockColor)
        for stars in [false, true] {
            let emitter = SKEmitterNode()
            emitter.name = "descent"
            emitter.targetNode = self
            emitter.zPosition = -1
            emitter.position.y = BlockNode.side * (stars ? 0.28 : 0.43)
            emitter.particleTexture = stars ? ArcadeTextures.sparkle : ArcadeTextures.tile(block.blockColor)
            emitter.particleColor = tint
            emitter.particleColorBlendFactor = 1
            emitter.particleBlendMode = .alpha
            emitter.particleBirthRate = stars ? 17 : 55
            emitter.particleLifetime = stars ? 0.26 : 0.13
            emitter.particlePositionRange = CGVector(dx: BlockNode.side * (stars ? 1.48 : 0.48), dy: 6)
            emitter.particleScale = stars ? 0.74 : 0.41
            emitter.particleScaleSpeed = stars ? -2.4 : -3
            emitter.particleAlpha = stars ? 0.96 : 0.19
            emitter.particleAlphaSpeed = stars ? -3.6 : -1.45
            emitter.emissionAngle = .pi / 2
            emitter.emissionAngleRange = .pi
            emitter.particleSpeed = stars ? 56 : 8
            emitter.particleRotationSpeed = stars ? 3 : 0
            block.addChild(emitter)
        }
    }

    private func stopTrail(_ block: BlockNode) {
        for child in block.children where child.name == "descent" {
            child.removeFromParent()
        }
    }

    // A single touch owns the current drag. UIKit touch callbacks only enqueue
    // input. All live body changes take place in the scene's update callback.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !clock.isSuspended, manager?.isGameOver != true, activeTouch == nil, let touch = touches.first else { return }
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

    func suspend() {
        clock.suspend()
        physicsWorld.speed = 0
        isPaused = true
        view?.isPaused = true
        previousFrame = nil
        activeTouch = nil
        inputs = [.cancel]
        motionSamples.removeAll(keepingCapacity: true)
    }

    func resumeRound() {
        guard manager?.isGameOver != true else { return }
        clock.resume()
        physicsWorld.speed = clock.remainingHitstop > 0 ? 0 : 1
        isPaused = false
        view?.isPaused = false
    }

    override func update(_ currentTime: TimeInterval) {
        guard !clock.isSuspended, manager?.isGameOver != true else {
            physicsWorld.speed = 0
            return
        }
        frameDelta = previousFrame.map { max(0, currentTime - $0) } ?? 0
        previousFrame = currentTime
        clock.advance(to: currentTime)
        manager?.updateElapsed(clock.elapsed)
        if !reduceMotion, clock.elapsed - lastHueUpdate >= 1.0 / 24.0 {
            lastHueUpdate = clock.elapsed
            let hue = (0.52 + clock.elapsed / 96).truncatingRemainder(dividingBy: 1)
            spectrum.color = SKColor(hue: CGFloat(hue), saturation: 0.42, brightness: 1, alpha: 1)
        }
        burstRenderer.advance(by: frameDelta)
        if reduceMotion { cameraShake.reset() }
        let shake = cameraShake.advance(by: frameDelta)
        boardCamera.position = CGPoint(x: cameraCenter.x+CGFloat(shake.x),
                                       y: cameraCenter.y+CGFloat(shake.y))
        physicsWorld.speed = clock.remainingHitstop > 0 ? 0 : 1

        if !pendingGroups.isEmpty {
            resolvePendingGroups()
        }
        if pendingDamage {
            pendingDamage = false
            manager?.damage()
            if manager?.isGameOver == true {
                physicsWorld.speed = 0
                activeTouch = nil
                inputs.removeAll()
                pendingGroups.removeAll()
                clusterFuse = ClusterFuse()
                return
            }
        }
        processInput()
        manager?.tick(at: clock.time)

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
        
        if !calibrated {
            motionSamples = blocks.compactMapValues { block in
                guard let body = block.physicsBody, body.allContactedBodies().isEmpty,
                      block.id != hold?.id else { return nil }
                return MotionSample(position: block.position, velocity: body.velocity)
            }
        }
    }

    private func updateTilt() {
        manager?.tilt.update()
        tiltPhysics.update(gravityX: manager?.tilt.gravityX, delta: frameDelta)
        let gravity = tiltPhysics.gravity
        physicsWorld.gravity = CGVector(dx: CGFloat(gravity.x), dy: CGFloat(gravity.y))
        // Sleeping bodies must respond even if no collision event wakes them.
        if abs(tiltPhysics.tilt - lastWakeTilt) >= 0.025 {
            lastWakeTilt = tiltPhysics.tilt
            for block in blocks.values where block.id != hold?.id && incoming[block.id] == nil {
                if let body = block.physicsBody, body.isResting { body.isResting = false }
            }
        }
    }

    private func updateColorMagnet() {
        guard frameDelta > 0 else { return }
        magneticContacts = magneticContacts.filter { edge, expiry in
            expiry >= clock.time && blocks[edge.low] != nil && blocks[edge.high] != nil
        }
        let candidates = blocks.values.filter { $0.id != hold?.id && incoming[$0.id] == nil }
        let groups = Dictionary(grouping: candidates, by: \.blockColor)
        var impulses: [BlockID: PlayVector] = [:]
        for group in groups.values where group.count >= 2 {
            let ordered = group.sorted { $0.id < $1.id }
            let outlines = ordered.map { block in
                ContactGeometry.corners(center: .init(x: Double(block.position.x), y: Double(block.position.y)),
                                        angle: Double(block.zRotation))
            }
            for (i, first) in ordered.enumerated() {
                guard let a = first.physicsBody else { continue }
                for j in ordered.indices.dropFirst(i + 1) {
                    let second = ordered[j]
                    guard let b = second.physicsBody else { continue }
                    let offset = PlayVector(x: Double(second.position.x - first.position.x),
                                            y: Double(second.position.y - first.position.y))
                    let captured = magneticContacts[ContactEdge(first.id, second.id)] != nil
                    let reach = captured ? ColorMagnet.captureReach : ColorMagnet.reach
                    let distance = offset.length
                    guard distance > 0, distance <= 2 * BlockLayout.radius + reach else { continue }
                    let gap = ContactGeometry.distance(outlines[i], outlines[j])
                    let axis = offset * (1 / distance)
                    let relative = PlayVector(x: Double((a.velocity.dx - b.velocity.dx) * unitsPerVelocity),
                                              y: Double((a.velocity.dy - b.velocity.dy) * unitsPerVelocity))
                    let change = ColorMagnet.correction(gap: gap, relativeClosingSpeed: relative.dot(axis),
                                                       captured: captured, delta: frameDelta)
                    // Leave settled, touching blocks asleep. Only wake a moving
                    // contact or a pair with a visible gap to close.
                    guard change > 0.01, gap > 2 || relative.dot(axis) < -6 else { continue }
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
        let colors = Set(matchScanner.pairs.compactMap { pair in blocks[pair[0]]?.blockColor })
        rescue.observe(fill: area / boardArea, pairColors: colors)
    }

    private func aimTargets(color: BlockColor, excluding source: BlockID) -> Set<BlockID> {
        Set(matchScanner.pairs.flatMap { pair -> [BlockID] in
            guard !pair.contains(source), pair.allSatisfy({ id in
                id != hold?.id && incoming[id] == nil && !fusingIDs.contains(id)
                    && blocks[id]?.blockColor == color
            }), let first = blocks[pair[0]], let second = blocks[pair[1]] else { return [] }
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
            acceleration: tiltPhysics.gravity * Double(unitsPerVelocity), width: Double(size.width),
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
        let target = ThrowModel.velocity(samples: item.samples, at: time)
        if target.y > 100 { spawnProtected.remove(item.id) }
        if let last = preciseID { blocks[last]?.physicsBody?.usesPreciseCollisionDetection = false }
        let desired = CGVector(dx: CGFloat(target.x)/unitsPerVelocity, dy: CGFloat(target.y)/unitsPerVelocity)
        let impulse = CGVector(dx: (desired.dx-body.velocity.dx)*body.mass,
                               dy: (desired.dy-body.velocity.dy)*body.mass)
        let deltaSpeed = hypot(desired.dx-body.velocity.dx, desired.dy-body.velocity.dy)*unitsPerVelocity
        body.applyImpulse(impulse)
        manager?.haptics.release(speed: target.length, deltaSpeed: Double(deltaSpeed))
        preciseID = target.length > 160 ? item.id : nil
        preciseUntil = clock.time+0.6
        body.usesPreciseCollisionDetection = preciseID != nil
        planAimAssist(for: block, velocity: target)
    }

    override func didSimulatePhysics() {
        let events = recorder.drain()
        guard !clock.isSuspended, clock.remainingHitstop == 0, manager?.isGameOver != true else { return }
        calibrateVelocity()
        if let plan = aimPlan, let body = blocks[plan.source]?.physicsBody {
            let id = ObjectIdentifier(body)
            if !body.allContactedBodies().isEmpty || events.contains(where: { $0.first == id || $0.second == id }) {
                aimPlan = nil
            }
        }
        for id in incoming.keys {
            guard let body = blocks[id]?.physicsBody else { continue }
            let identifier = ObjectIdentifier(body)
            let wall = physicsBody.map { ObjectIdentifier($0) }
            let roof = ceiling.physicsBody.map { ObjectIdentifier($0) }
            // Side-wall contact must not cancel guided descent. Floor contact
            // is handled by the clearance check; real block contact ends it.
            if body.allContactedBodies().contains(where: {
                $0.categoryBitMask & PhysicsCategory.block != 0
            }) || events.contains(where: {
                ($0.first == identifier && $0.second != wall && $0.second != roof) ||
                ($0.second == identifier && $0.first != wall && $0.first != roof)
            }) {
                incomingContacts.insert(id)
            }
        }
        inspectCeiling(events: events)
        guard pendingGroups.isEmpty else { return }

        let eligible = blocks.filter { $0.key != hold?.id }
        var bodyIDs: [ObjectIdentifier: BlockID] = [:]
        var poses: [MatchPose] = []
        poses.reserveCapacity(eligible.count)
        for (id, block) in eligible {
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
        for (id, block) in eligible {
            guard let body = block.physicsBody else { continue }
            for other in body.allContactedBodies() {
                if let otherID = bodyIDs[ObjectIdentifier(other)] { edges.insert(ContactEdge(id,otherID)) }
            }
        }

        for edge in edges {
            guard let first = blocks[edge.low], let second = blocks[edge.high],
                  first.blockColor == second.blockColor else { continue }
            magneticContacts[edge] = clock.time + ColorMagnet.captureDuration
        }

        // The scanner uses the exact live poses, true contacts, and 60 Hz
        // independent geometry scans. It also scans immediately on a contact
        // change, even if that change arrives between scheduled scans.
        if let groups = matchScanner.scan(poses: poses, physicalEdges: edges, at: clock.time) {
            let decision = clusterFuse.inspect(components: groups, at: clock.time)
            pendingGroups = decision.ready
            fusingIDs = decision.fusing.union(decision.ready.joined())
            checkRescue()
            for (id, block) in blocks {
                block.setFusing(decision.fusing.contains(id))
            }
        }
    }

    private func inspectCeiling(events: [ContactRecorder.Pair]) {
        guard let roof = ceiling.physicsBody else { return }
        let roofID = ObjectIdentifier(roof)
        var touching: Set<BlockID> = []
        var impacts: Set<BlockID> = []
        for (id, block) in blocks {
            guard let body = block.physicsBody else { continue }
            let point = PlayVector(x: Double(block.position.x), y: Double(block.position.y))
            let near = CeilingLayout.touching(center: point, angle: Double(block.zRotation), height: Double(size.height))
            if !near { spawnProtected.remove(id) }
            guard incoming[id] == nil, id != hold?.id else { continue }
            let bodyID = ObjectIdentifier(body)
            let roofImpact = events.contains(where: {
                ($0.first == roofID && $0.second == bodyID) ||
                ($0.second == roofID && $0.first == bodyID)
            })
            // A newly born block may begin in the warning band. Arm it only
            // after it exits, is deliberately thrown upward, hits the roof, or
            // actually settles atop the pile while still in the warning band.
            if spawnProtected.contains(id) {
                let slow = body.isResting || hypot(body.velocity.dx, body.velocity.dy)*unitsPerVelocity < 35
                let supportedByBlock = body.allContactedBodies().contains {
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

    private func resolvePendingGroups() {
        let groups = pendingGroups
        pendingGroups.removeAll(keepingCapacity: true)
        let valid = groups.map { $0.compactMap { blocks[$0] } }.filter { $0.count >= 3 }
        guard !valid.isEmpty else { return }
        let sizes = valid.map(\.count)
        let largestCluster = sizes.max() ?? 3
        let reward = MatchReward(sizes: sizes, multiplier: manager?.multiplier ?? 1)
        var extra: [BlockNode] = []
        if reward.rows > 0 {
            let matched = Set(groups.joined())
            let heights = blocks.mapValues { Double($0.position.y) }
            let ids = reward.extraBlocks(heights: heights, matched: matched, held: hold?.id)
            extra = ids.sorted().compactMap { blocks[$0] }
        }
        let points = manager?.resolve(sizes: sizes, cleared: extra.count, at: clock.time) ?? 0
        let level = manager?.playMatchFeedback(sizes: sizes)
            ?? JuiceTuning.popLevel(blockCount: largestCluster, multiplier: 1)
        cameraShake.begin(level: level, reduceMotion: reduceMotion)
        // Retire matched and bonus blocks in one pass before applying any impulses.
        for block in valid.flatMap({ $0 }) + extra {
            let velocity = block.physicsBody?.velocity ?? .zero
            burstRenderer.burst(in: self, at: block.position,
                color: BlockNode.tint(block.blockColor),
                velocity: CGVector(dx: velocity.dx*unitsPerVelocity,dy: velocity.dy*unitsPerVelocity),
                level: level, reduceMotion: reduceMotion)
            blocks.removeValue(forKey: block.id)
            stopTrail(block)
            incoming.removeValue(forKey: block.id)
            incomingContacts.remove(block.id)
            spawnProtected.remove(block.id)
            block.physicsBody = nil
            block.setFusing(false)
            // The retired block is no longer part of collision or match
            // state. Its remaining face collapses into the fragments.
            block.zPosition = 19
            block.face.run(.group([.scale(to: 0.15,duration: 0.075),.fadeOut(withDuration: 0.075)]))
            block.run(.sequence([.wait(forDuration: 0.085),.removeFromParent()]))
            if preciseID == block.id { preciseID = nil }
        }
        matchScanner.invalidate()
        var bonus = MatchReward.bonus(count: extra.count)
        let chain = Int64(manager?.multiplier ?? 1)
        for group in valid {
            let center = CGPoint(x: group.map { $0.position.x }.reduce(0,+) / CGFloat(group.count),
                                 y: group.map { $0.position.y }.reduce(0,+) / CGFloat(group.count))
            if group.count == 4 {
                for block in blocks.values where block.id != hold?.id {
                    let dx = block.position.x - center.x, dy = block.position.y - center.y
                    let d = hypot(dx, dy)
                    guard d > 0.01, d < 120 else { continue }
                    let strength = 240 * pow(1 - d / 120, 2)
                    push(block, dx: dx / d * strength, dy: dy / d * strength)
                }
            }
            let share = group.count == largestCluster ? bonus : 0
            if share > 0 { bonus = 0 }
            if group.count >= 5, let color = group.first?.blockColor {
                let nearest = blocks.values.filter { $0.blockColor == color && $0.id != hold?.id }.sorted {
                    hypot($0.position.x - center.x, $0.position.y - center.y)
                        < hypot($1.position.x - center.x, $1.position.y - center.y)
                }.prefix(2)
                for block in nearest {
                    let dx = center.x - block.position.x, dy = center.y - block.position.y
                    let distance = hypot(dx, dy)
                    if distance > 0.01 {
                        push(block, dx: dx / distance * 200, dy: dy / distance * 200)
                    }
                }
            }
            if points > 0 {
                let earned = RoundScoring.basePoints(for: group.count) * chain + share
                showPoints(earned, color: BlockNode.tint(group[0].blockColor), at: center)
            }
        }
        clock.hitstop()
        physicsWorld.speed = 0
    }

    private func push(_ block: BlockNode, dx: CGFloat, dy: CGFloat) {
        guard let body = block.physicsBody else { return }
        finishIncoming(block)
        body.isResting = false
        body.applyImpulse(CGVector(dx: dx*body.mass/unitsPerVelocity, dy: dy*body.mass/unitsPerVelocity))
    }

    private func showPoints(_ points: Int64, color: SKColor, at center: CGPoint) {
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = "+\(points)"
        label.verticalAlignmentMode = .center
        label.fontSize = 19
        label.fontColor = color
        label.zPosition = 30
        let margin = label.frame.width * 0.57 + 4
        label.position = CGPoint(x: min(size.width - margin, max(margin, center.x)),
                                 y: min(size.height - 32, max(16, center.y + 9)))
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

    private func updateIncoming(id: BlockID) {
        guard let difficulty = incoming[id], let block = blocks[id], let body = block.physicsBody else {
            incoming.removeValue(forKey: id)
            incomingContacts.remove(id)
            return
        }
        var clearance = Double(block.position.y) - BlockLayout.side/2
        let center = PlayVector(x: Double(block.position.x), y: Double(block.position.y))
        let polygon = ContactGeometry.corners(center: center, angle: 0)
        for other in blocks.values where other.id != id {
            let delta = center - PlayVector(x: Double(other.position.x), y: Double(other.position.y))
            guard delta.y >= 0, abs(delta.x) < BlockLayout.radius + BlockLayout.side/2,
                  delta.length < 2*BlockLayout.radius+18 else { continue }
            let otherPolygon = ContactGeometry.corners(center: center-delta, angle: Double(other.zRotation))
            clearance = min(clearance, ContactGeometry.distance(polygon, otherPolygon))
        }
        if incomingContacts.contains(id) || clearance <= 2 {
            finishIncoming(block)
            return
        }
        // The first unobstructed frame calibrates SpriteKit's physics units
        // using a deliberately small probe. Then accelerate from travel
        // while retaining the gentle landing and normal physics after contact.
        let distanceFallen = CeilingLayout.spawnY(height: Double(size.height)) - center.y
        let speed = calibrated ? CGFloat(SpawnCadence.approachSpeed(
            distanceFallen: distanceFallen, clearance: clearance, difficulty: difficulty))/unitsPerVelocity : 2
        body.isResting = false
        let lateral = calibrated ? tiltPhysics.incomingHorizontalSpeed(
            verticalSpeed: Double(speed * unitsPerVelocity),
            previous: Double(body.velocity.dx * unitsPerVelocity),
            centerX: center.x, width: Double(size.width), delta: frameDelta) : 0
        body.velocity = CGVector(dx: CGFloat(lateral)/unitsPerVelocity, dy: -speed)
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
        // Higher levels allow independent overlapping descents, not batches.
        // Busy lanes consume their slot; missed slots never accumulate.
        let difficulty = manager?.difficulty ?? .initial
        guard spawnCadence.takeSlot(at: clock.time, incomingCount: incoming.count, difficulty: difficulty),
              blocks.count < SpawnCadence.safetyCapacity(width: Double(size.width), height: Double(size.height)) else { return }
        let palette = difficulty.palette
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
        }) else { return }
        let color = rescue.color(forSuccessfulSpawn: palette, roll: Double.random(in: 0..<1))
        addBlock(color: color, at: position, incoming: true)
        spawnIndex += 1
    }
}
