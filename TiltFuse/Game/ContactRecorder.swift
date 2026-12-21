import SpriteKit

// Capture the contact before the solver separates the bodies. Scene and
// physics changes happen outside this callback.
final class ContactRecorder: NSObject, SKPhysicsContactDelegate {
    struct Pair {
        let first: ObjectIdentifier
        let second: ObjectIdentifier
        let floorHit: Bool
        let floorSpeed: CGFloat
    }

    private var began: [Pair] = []

    func didBegin(_ contact: SKPhysicsContact) {
        let floorHit = DescentContact.isFloorHit(y: Double(contact.contactPoint.y),
                                                 normalY: Double(contact.contactNormal.dy))
        // Capture only floor events. Depending on solver timing, the velocity
        // may already reflect the bounce, so include impulse / mass.
        let body = contact.bodyA.categoryBitMask == PhysicsCategory.wall ? contact.bodyB : contact.bodyA
        let speed = floorHit ? max(-body.velocity.dy, contact.collisionImpulse / max(body.mass, 0.001)) : 0
        began.append(Pair(first: ObjectIdentifier(contact.bodyA),
                          second: ObjectIdentifier(contact.bodyB), floorHit: floorHit, floorSpeed: speed))
    }

    func drain() -> [Pair] {
        let events = began
        began.removeAll(keepingCapacity: true)
        return events
    }
}
