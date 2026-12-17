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
    }

    private struct MotionSample {
        let position: CGPoint
        let velocity: CGVector
    }

    private var manager: GameManager?
    private let recorder = ContactRecorder()
    private let burstRenderer = BurstRenderer()
    private let boardCamera = SKCameraNode()
    private var cameraShake = CameraShake()
    var reduceMotion = false

    private var cameraCenter: CGPoint { CGPoint(x: size.width/2, y: size.height/2) }
    private func neutralPoint(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x - boardCamera.position.x + cameraCenter.x,
                y: point.y - boardCamera.position.y + cameraCenter.y)
    }
    private var blocks: [BlockID: BlockNode] = [:]
    private var unassistedDrops: Set<BlockID> = []
    private var nextID: UInt64 = 0
    private var activeTouch: ObjectIdentifier?
    private var inputs: [Input] = []
    private var hold: Hold?
    private var preciseID: BlockID?
    private var preciseUntil = 0.0
    private var pendingGroups: [[BlockID]] = []
    private var nearPairs: Set<ContactEdge> = []
    private var nextScan = 0.0
    private var nextSpawn = 0.0
    private var spawnIndex = 0
    private var clock = PlayClock()
    private var previousFrame: TimeInterval?
    private var frameDelta = 0.0
    private var motionSamples: [BlockID: MotionSample] = [:]
    private var unitsPerVelocity: CGFloat = 1
    private var calibrated = false

    static func makeDemo(manager: GameManager) -> GameScene {
        let scene = GameScene(size: boardSize)
        scene.manager = manager
        scene.scaleMode = .aspectFit
        scene.backgroundColor = SKColor(red: 0.065, green: 0.085, blue: 0.16, alpha: 1)
        scene.physicsWorld.gravity = CGVector(dx: 0, dy: CGFloat(JuiceTuning.gravity))
        scene.boardCamera.position = scene.cameraCenter
        scene.addChild(scene.boardCamera)
        scene.camera = scene.boardCamera
        scene.physicsWorld.contactDelegate = scene.recorder
        let walls = SKPhysicsBody(edgeLoopFrom: CGRect(origin: .zero, size: boardSize))
        walls.categoryBitMask = PhysicsCategory.wall
        walls.collisionBitMask = PhysicsCategory.block
        walls.contactTestBitMask = 0
        walls.friction = 0.18
        walls.restitution = 0.32
        scene.physicsBody = walls

        // Four visible pairs with a differently colored block above each pair.
        // They fall into play naturally; the player can move each one freely.
        let palette: [BlockColor] = [.mint, .coral, .violet, .honey]
        let singles: [BlockColor] = [.violet, .honey, .mint, .coral]
        for column in 0..<4 {
            let x = 60 + CGFloat(column) * 80
            for offset in [-20.0, 20.0] {
                scene.addBlock(color: palette[column], at: CGPoint(x: x+CGFloat(offset), y: 100+CGFloat(column%2)*18))
            }
            scene.addBlock(color: singles[column], at: CGPoint(x: x, y: 310+CGFloat(column%2)*36))
        }
        return scene
    }

    private func addBlock(color: BlockColor, at position: CGPoint) {
        nextID += 1
        let id = BlockID(rawValue: nextID)
        let node = BlockNode(id: id, color: color)
        node.position = position
        node.zPosition = 1
        blocks[id] = node
        unassistedDrops.insert(id)
        addChild(node)
    }

    // A single touch owns the current drag. UIKit touch callbacks only enqueue
    // input. All live body changes take place in the scene's update callback.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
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

    func suspend() {
        activeTouch = nil
        inputs = [.cancel]
        clock.suspend()
        cameraShake.reset()
        previousFrame = nil
        motionSamples.removeAll(keepingCapacity: true)
    }

    override func update(_ currentTime: TimeInterval) {
        frameDelta = previousFrame.map { max(0, currentTime - $0) } ?? 0
        previousFrame = currentTime
        clock.advance(to: currentTime)
        burstRenderer.advance(by: frameDelta)
        if reduceMotion { cameraShake.reset() }
        let shake = cameraShake.advance(by: frameDelta)
        boardCamera.position = CGPoint(x: cameraCenter.x+CGFloat(shake.x),
                                       y: cameraCenter.y+CGFloat(shake.y))
        physicsWorld.speed = clock.remainingHitstop > 0 ? 0 : 1

        if !pendingGroups.isEmpty {
            resolvePendingGroups()
        }
        processInput()
        manager?.tick(at: clock.time)

        if clock.remainingHitstop > 0 {
            motionSamples.removeAll(keepingCapacity: true)
            return
        }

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
        replenishIfNeeded()
        if calibrated {
            let fallLimit = CGFloat(JuiceTuning.fallSpeedLimit(unitsPerVelocity: Double(unitsPerVelocity)))
            for id in unassistedDrops {
                guard let body = blocks[id]?.physicsBody else { continue }
                if body.velocity.dy < -fallLimit {
                    body.velocity = CGVector(dx: body.velocity.dx, dy: -fallLimit)
                }
            }
        }

        if !calibrated {
            motionSamples = blocks.compactMapValues { block in
                guard let body = block.physicsBody, body.allContactedBodies().isEmpty,
                      block.id != hold?.id else { return nil }
                return MotionSample(position: block.position, velocity: body.velocity)
            }
        }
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
        let selected = blocks.values.filter { block in
            let local = block.convert(point, from: self)
            return abs(local.x) <= BlockNode.side/2+6 && abs(local.y) <= BlockNode.side/2+6
        }.min { a,b in
            let first = hypot(a.position.x-point.x, a.position.y-point.y)
            let second = hypot(b.position.x-point.x, b.position.y-point.y)
            return first == second ? a.id < b.id : first < second
        }
        guard let block = selected, let body = block.physicsBody else { return }
        if preciseID == block.id { preciseID = nil }
        unassistedDrops.remove(block.id)
        body.usesPreciseCollisionDetection = false
        body.isResting = false
        body.affectedByGravity = false
        body.velocity = .zero
        body.angularVelocity = 0
        block.highlight(true)
        hold = Hold(id: block.id, offset: CGPoint(x: block.position.x-neutral.x, y: block.position.y-neutral.y),
                    target: block.position, samples: [sample(neutral, time)])
        manager?.haptics.grab()
    }

    private func sample(_ point: CGPoint, _ time: Double) -> DragSample {
        DragSample(position: PlayVector(x: Double(point.x), y: Double(point.y)), time: time)
    }

    private func moveHold(to point: CGPoint, time: Double) {
        guard var item = hold else { return }
        // Keep the root inside the board. Its physical body remains dynamic.
        let margin: CGFloat = 30
        item.target = CGPoint(x: min(size.width-margin, max(margin, point.x+item.offset.x)),
                              y: min(size.height-margin, max(margin, point.y+item.offset.y)))
        if item.samples.last?.time == time { item.samples.removeLast() }
        item.samples.append(sample(point, time))
        item.samples = Array(item.samples.filter { $0.time >= time-0.081 }.suffix(8))
        hold = item
    }

    private func finishHold(throwAt time: Double?) {
        guard let item = hold else { return }
        hold = nil
        guard let block = blocks[item.id], let body = block.physicsBody else { return }
        body.affectedByGravity = true
        body.isResting = false
        block.highlight(false)
        guard let time else { body.velocity = .zero; body.angularVelocity = 0; return }
        let target = ThrowModel.velocity(samples: item.samples, at: time)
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
    }

    override func didSimulatePhysics() {
        let events = recorder.drain()
        guard clock.remainingHitstop == 0 else { return }
        calibrateVelocity()
        unassistedDrops = unassistedDrops.filter { id in
            guard let body = blocks[id]?.physicsBody else { return false }
            return body.allContactedBodies().isEmpty
        }
        guard pendingGroups.isEmpty else { return }

        let eligible = blocks.filter { $0.key != hold?.id }
        var colors: [BlockID: BlockColor] = [:]
        var bodyIDs: [ObjectIdentifier: BlockID] = [:]
        for (id, block) in eligible {
            colors[id] = block.blockColor
            if let body = block.physicsBody { bodyIDs[ObjectIdentifier(body)] = id }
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

        // Both real contacts and a 20 Hz geometry fallback for settled bodies.
        if clock.time >= nextScan {
            nextScan = clock.time + 0.05
            var candidates: Set<ContactEdge> = []
            let ordered = eligible.values.sorted { $0.id < $1.id }
            for i in ordered.indices {
                let a = ordered[i]
                for b in ordered.dropFirst(i+1) where a.blockColor == b.blockColor {
                    guard isSlow(a), isSlow(b),
                          hypot(a.position.x-b.position.x,a.position.y-b.position.y) <= 59 else { continue }
                    let polygonA = ContactGeometry.corners(center: PlayVector(x: Double(a.position.x), y: Double(a.position.y)), angle: Double(a.zRotation))
                    let polygonB = ContactGeometry.corners(center: PlayVector(x: Double(b.position.x), y: Double(b.position.y)), angle: Double(b.zRotation))
                    if ContactGeometry.distance(polygonA,polygonB) <= 2.5 { candidates.insert(ContactEdge(a.id,b.id)) }
                }
            }
            edges.formUnion(candidates.intersection(nearPairs))
            nearPairs = candidates
        }
        pendingGroups = MatchFinder.components(in: BoardSnapshot(colors: colors, contacts: edges))
    }

    private func isSlow(_ block: BlockNode) -> Bool {
        guard let body = block.physicsBody else { return false }
        return body.isResting || (hypot(body.velocity.dx, body.velocity.dy)*unitsPerVelocity < 30 && abs(body.angularVelocity)<0.4)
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
            if speed > 0.1, distance > 0.2 {
                let ratio = distance/(speed*CGFloat(frameDelta))
                if ratio.isFinite, ratio >= 0.5, ratio <= 250 { ratios.append(ratio) }
            }
        }
        if ratios.count >= 3 {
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
        let popped = Set(valid.flatMap { $0.map(\.id) })
        let points = manager?.resolve(sizes: valid.map(\.count), at: clock.time) ?? 0
        let level = JuiceTuning.popLevel(blockCount: valid.map(\.count).max() ?? 3,
                                       multiplier: manager?.multiplier ?? 1)
        manager?.haptics.pop(level: level)
        cameraShake.begin(level: level, reduceMotion: reduceMotion)
        for group in valid {
            for block in group {
                let velocity = block.physicsBody?.velocity ?? .zero
                burstRenderer.burst(in: self, at: block.position,
                    color: BlockNode.tint(block.blockColor),
                    velocity: CGVector(dx: velocity.dx*unitsPerVelocity,dy: velocity.dy*unitsPerVelocity),
                    level: level, reduceMotion: reduceMotion)
                blocks.removeValue(forKey: block.id)
                unassistedDrops.remove(block.id)
                block.physicsBody = nil
                // The retired block is no longer part of collision or match
                // state. Its remaining face collapses into the fragments.
                block.zPosition = 19
                block.face.run(.group([.scale(to: 0.15,duration: 0.075),.fadeOut(withDuration: 0.075)]))
                block.run(.sequence([.wait(forDuration: 0.085),.removeFromParent()]))
                if preciseID == block.id { preciseID = nil }
            }
        }
        nearPairs = nearPairs.filter { !popped.contains($0.low) && !popped.contains($0.high) }
        // Four blocks produce a physical shock; five or more attract at most
        // two remaining matching blocks. No extra score until genuine contact.
        for group in valid where group.count >= 4 {
            let center = CGPoint(x: group.map { $0.position.x }.reduce(0,+)/CGFloat(group.count),
                                 y: group.map { $0.position.y }.reduce(0,+)/CGFloat(group.count))
            if group.count == 4 {
                for block in blocks.values where block.id != hold?.id {
                    let dx = block.position.x-center.x, dy = block.position.y-center.y
                    let d = hypot(dx,dy)
                    guard d > 0.01, d < 120 else { continue }
                    let strength = 240 * pow(1-d/120,2)
                    push(block, dx: dx/d*strength, dy: dy/d*strength)
                }
            } else if let color = group.first?.blockColor {
                let nearest = blocks.values.filter { $0.blockColor == color && $0.id != hold?.id }.sorted {
                    hypot($0.position.x-center.x,$0.position.y-center.y) < hypot($1.position.x-center.x,$1.position.y-center.y)
                }.prefix(2)
                for block in nearest {
                    let dx = center.x-block.position.x, dy = center.y-block.position.y
                    let d = hypot(dx,dy)
                    if d > 0.01 { push(block, dx: dx/d*200, dy: dy/d*200) }
                }
            }
        }
        let positions = valid.flatMap { $0.map(\.position) }
        let center = CGPoint(x: positions.map(\.x).reduce(0,+)/CGFloat(positions.count),
                             y: positions.map(\.y).reduce(0,+)/CGFloat(positions.count))
        showPoints(points, at: center)
        clock.hitstop()
        physicsWorld.speed = 0
        nextSpawn = clock.time+0.35
    }

    private func push(_ block: BlockNode, dx: CGFloat, dy: CGFloat) {
        guard let body = block.physicsBody else { return }
        unassistedDrops.remove(block.id)
        body.isResting = false
        body.applyImpulse(CGVector(dx: dx*body.mass/unitsPerVelocity, dy: dy*body.mass/unitsPerVelocity))
    }

    private func showPoints(_ points: Int64, at center: CGPoint) {
        let label = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        label.text = "+\(points)"
        label.fontColor = .white
        label.fontSize = 25
        label.position = CGPoint(x: min(size.width-48,max(48,center.x)), y: min(size.height-45,center.y+18))
        label.zPosition = 30
        addChild(label)
        label.run(.sequence([.group([.moveBy(x: 0,y: 38,duration: 0.65),.fadeOut(withDuration: 0.65)]),.removeFromParent()]))
    }

    private func replenishIfNeeded() {
        guard blocks.count < 12, clock.time >= nextSpawn else { return }
        let palette: [BlockColor] = [.mint,.coral,.violet,.honey]
        let positions: [CGFloat] = [60,140,220,300]
        let x = positions[spawnIndex % positions.count]
        let position = CGPoint(x: x, y: size.height-32)
        guard !blocks.values.contains(where: { hypot($0.position.x-position.x,$0.position.y-position.y)<60 }) else {
            nextSpawn = clock.time+0.12
            return
        }
        addBlock(color: palette[(spawnIndex/2+spawnIndex%2)%palette.count], at: position)
        spawnIndex += 1
        nextSpawn = clock.time+0.42
    }
}
