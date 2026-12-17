import SpriteKit

enum PhysicsCategory {
    static let block: UInt32 = 1 << 0
    static let wall: UInt32 = 1 << 1
}

@MainActor
enum BodyFactory {
    static func block(side: CGFloat) -> SKPhysicsBody {
        precondition(side.isFinite && side > 0)
        let h = side * 0.5
        let k = h - side * 0.12
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -k, y: -h))
        path.addLine(to: CGPoint(x: k, y: -h))
        path.addLine(to: CGPoint(x: h, y: -k))
        path.addLine(to: CGPoint(x: h, y: k))
        path.addLine(to: CGPoint(x: k, y: h))
        path.addLine(to: CGPoint(x: -k, y: h))
        path.addLine(to: CGPoint(x: -h, y: k))
        path.addLine(to: CGPoint(x: -h, y: -k))
        path.closeSubpath()
        let body = SKPhysicsBody(polygonFrom: path)
        body.isDynamic = true
        body.allowsRotation = true
        body.affectedByGravity = true
        body.friction = 0.18
        body.restitution = 0.32
        body.linearDamping = 0.35
        body.usesPreciseCollisionDetection = false
        body.categoryBitMask = PhysicsCategory.block
        body.collisionBitMask = PhysicsCategory.block | PhysicsCategory.wall
        body.contactTestBitMask = PhysicsCategory.block | PhysicsCategory.wall
        return body
    }
}
