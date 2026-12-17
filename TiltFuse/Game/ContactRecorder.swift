import SpriteKit

// Capture the contact before the solver separates the bodies. Scene and
// physics changes happen outside this callback.
final class ContactRecorder: NSObject, SKPhysicsContactDelegate {
    struct Pair {
        let first: ObjectIdentifier
        let second: ObjectIdentifier
        let floorHit: Bool
    }

    private var began: [Pair] = []

    func didBegin(_ contact: SKPhysicsContact) {
        let floorHit = DescentContact.isFloorHit(y: Double(contact.contactPoint.y),
                                                 normalY: Double(contact.contactNormal.dy))
        began.append(Pair(first: ObjectIdentifier(contact.bodyA),
                          second: ObjectIdentifier(contact.bodyB), floorHit: floorHit))
    }

    func drain() -> [Pair] {
        let events = began
        began.removeAll(keepingCapacity: true)
        return events
    }
}
