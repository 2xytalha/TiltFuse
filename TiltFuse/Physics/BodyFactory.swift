import SpriteKit

enum PhysicsCategory {
    static let block: UInt32 = 1 << 0
    static let wall: UInt32 = 1 << 1
    static let ceiling: UInt32 = 1 << 2
}

@MainActor
enum BodyFactory {
    static func block(side: CGFloat) -> SKPhysicsBody {
        precondition(side.isFinite && side > 0)
        let vertices = ContactGeometry.corners(center: .zero, angle: 0, side: Double(side))
        let path = CGMutablePath()
        path.addLines(between: vertices.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) })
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
        body.collisionBitMask = PhysicsCategory.block | PhysicsCategory.wall | PhysicsCategory.ceiling
        body.contactTestBitMask = PhysicsCategory.block | PhysicsCategory.wall | PhysicsCategory.ceiling
        return body
    }
}
