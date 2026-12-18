import Foundation

/// The physical ceiling is slightly inside the rounded board so its warning
/// line stays visible. New guided blocks start safely below it.
enum CeilingLayout {
    static let inset = 10.0
    static let dangerDepth = 90.0
    static let contactTolerance = 1.6
    static func ceilingY(height: Double) -> Double { height - inset }
    static func dangerY(height: Double) -> Double { ceilingY(height: height) - dangerDepth }
    static func spawnY(height: Double) -> Double { ceilingY(height: height) - BlockLayout.dragMargin - 4 }

    static func touching(center: PlayVector, angle: Double, height: Double) -> Bool {
        let line = dangerY(height: height) - contactTolerance
        guard center.y + BlockLayout.radius >= line else { return false }
        let top = ContactGeometry.corners(center: center, angle: angle).map(\.y).max() ?? center.y
        return top >= line
    }
}

/// One life on contact entry, never every frame. Sustained ceiling pressure
/// costs another life only after a grace period, so a jam cannot last forever.
struct CeilingHazard: Sendable, Codable {
    static let contactGrace = 0.9
    static let sustainedGrace = 3.0
    private var previous: Set<BlockID> = []
    private var occupiedSince: Double?
    private var lastDamage = -Double.infinity

    mutating func inspect(touching: Set<BlockID>, impacts: Set<BlockID>, at time: Double) -> Bool {
        let newContacts = touching.union(impacts).subtracting(previous)
        if touching.isEmpty { occupiedSince = nil }
        else if occupiedSince == nil { occupiedSince = time }
        previous = touching
        guard time-lastDamage >= Self.contactGrace else { return false }
        let sustained = occupiedSince.map {
            time-$0 >= Self.sustainedGrace && time-lastDamage >= Self.sustainedGrace
        } ?? false
        guard !newContacts.isEmpty || sustained else { return false }
        lastDamage = time
        return true
    }
}

struct RoundLives: Sendable, Codable {
    static let maximum = 5
    private(set) var remaining = RoundLives.maximum
    var isGameOver: Bool { remaining == 0 }

    @discardableResult
    mutating func lose() -> Bool {
        guard remaining > 0 else { return false }
        remaining -= 1
        return true
    }
}
