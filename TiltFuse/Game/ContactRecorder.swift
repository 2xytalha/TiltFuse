import SpriteKit

// SpriteKit invokes this synchronously during physics. Only body identities
// are recorded here; scene and physics mutations are deferred to update.
final class ContactRecorder: NSObject, SKPhysicsContactDelegate {
    struct Pair {
        let first: ObjectIdentifier
        let second: ObjectIdentifier
    }

    private var began: [Pair] = []

    func didBegin(_ contact: SKPhysicsContact) {
        began.append(Pair(first: ObjectIdentifier(contact.bodyA), second: ObjectIdentifier(contact.bodyB)))
    }

    func drain() -> [Pair] {
        let events = began
        began.removeAll(keepingCapacity: true)
        return events
    }
}
