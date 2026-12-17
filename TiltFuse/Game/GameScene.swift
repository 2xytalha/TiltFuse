import SpriteKit

@MainActor
final class GameScene: SKScene {
    static let boardSize = CGSize(width: 360, height: 600)

    // Build a new scene only when a run begins, before SpriteView presents it.
    static func makeDemo() -> GameScene {
        let scene = GameScene(size: boardSize)
        scene.scaleMode = .aspectFit
        scene.backgroundColor = SKColor(red: 0.065, green: 0.085, blue: 0.16, alpha: 1)
        scene.physicsWorld.gravity = CGVector(dx: 0, dy: -9.8)
        let walls = SKPhysicsBody(edgeLoopFrom: CGRect(origin: .zero, size: boardSize))
        walls.categoryBitMask = PhysicsCategory.wall
        walls.collisionBitMask = PhysicsCategory.block
        walls.contactTestBitMask = 0
        walls.friction = 0.18
        walls.restitution = 0.32
        scene.physicsBody = walls

        let colors = [
            SKColor(red: 0.36, green: 0.89, blue: 0.80, alpha: 1),
            SKColor(red: 0.97, green: 0.56, blue: 0.42, alpha: 1),
            SKColor(red: 0.67, green: 0.56, blue: 1.00, alpha: 1),
            SKColor(red: 0.99, green: 0.79, blue: 0.36, alpha: 1)
        ]
        let side: CGFloat = 40
        for index in 0..<12 {
            let root = SKNode()
            let offset: CGFloat = index.isMultiple(of: 2) ? -4 : 4
            root.position = CGPoint(
                x: 72 + CGFloat(index % 4) * 72 + offset,
                y: 216 + CGFloat(index / 4) * 106 + CGFloat(index % 4) * 26
            )
            root.zRotation = offset * 0.035
            root.physicsBody = BodyFactory.block(side: side)
            let face = SKSpriteNode(
                color: colors[(index + index / 4) % colors.count],
                size: CGSize(width: side - 2, height: side - 2)
            )
            root.addChild(face)
            scene.addChild(root)
        }
        return scene
    }
}
