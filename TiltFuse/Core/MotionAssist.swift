import Foundation

struct TiltBaseline {
    private var samples: [Double] = []
    private(set) var center: Double?

    mutating func observe(gravityX: Double, acceleration: Double) {
        guard center == nil else { return }
        guard acceleration < 0.12 else { samples.removeAll(); return }
        let first = samples.first ?? gravityX
        if abs(gravityX - first) > 0.04 { samples.removeAll() }
        samples.append(gravityX)
        if samples.count == 12 { center = samples.reduce(0, +) / 12 }
    }

    func offset(gravityX: Double, sensitivity: Double) -> Double? {
        center.map {
            let angle = asin(min(1, max(-1, gravityX))) - asin(min(1, max(-1, $0)))
            return sin(min(.pi / 2, max(-.pi / 2, angle * sensitivity)))
        }
    }
}

struct ShakeCooldown {
    static let duration = 8.0
    private var firstPeak: Double?
    private var dipped = false
    private var nextAllowed = 0.0

    func remaining(at time: Double) -> Int { Int(ceil(max(0, nextAllowed - time))) }

    mutating func clearGesture() {
        firstPeak = nil
        dipped = false
    }

    mutating func observe(acceleration: Double, at time: Double) -> Bool {
        guard time >= nextAllowed else { return false }
        if let firstPeak, time - firstPeak > 0.35 { clearGesture() }
        if acceleration < 0.45, firstPeak != nil { dipped = true }
        guard acceleration > 1.35 else { return false }
        if firstPeak != nil, dipped { return trigger(at: time) }
        if firstPeak == nil { firstPeak = time }
        return false
    }

    mutating func trigger(at time: Double) -> Bool {
        guard time >= nextAllowed else { return false }
        nextAllowed = time + Self.duration
        clearGesture()
        return true
    }
}

enum AimAssist {
    struct Approach {
        let target: BlockID
        let time: Double
    }

    static func approach(from origin: PlayVector, velocity: PlayVector, acceleration: PlayVector,
                         width: Double, ceiling: Double, obstacles: [MatchPose],
                         targets: Set<BlockID>) -> Approach? {
        guard velocity.length >= 160, !targets.isEmpty else { return nil }
        let wallMargin = BlockLayout.side / 2
        for step in 1...12 {
            let time = Double(step) * 0.05
            let point = origin + velocity * time + acceleration * (time * time * 0.5)
            guard point.x >= wallMargin, point.x <= width - wallMargin,
                  point.y >= wallMargin, point.y <= ceiling - wallMargin else { return nil }
            if let hit = obstacles.filter({ ($0.center - point).length <= BlockLayout.side + 8 }).min(by: {
                let a = ($0.center - point).length
                let b = ($1.center - point).length
                return a == b ? $0.id < $1.id : a < b
            }) {
                return targets.contains(hit.id) && step >= 3 ? Approach(target: hit.id, time: time) : nil
            }
        }
        return nil
    }

    static func corrected(_ velocity: PlayVector, toward offset: PlayVector) -> PlayVector {
        guard velocity.length >= 160, offset.length > 0, velocity.dot(offset) > 0 else { return velocity }
        let cross = velocity.x * offset.y - velocity.y * offset.x
        let limit = 4 * Double.pi / 180
        let turn = min(limit, max(-limit, atan2(cross, velocity.dot(offset))))
        return .init(x: velocity.x * cos(turn) - velocity.y * sin(turn),
                     y: velocity.x * sin(turn) + velocity.y * cos(turn))
    }
}
