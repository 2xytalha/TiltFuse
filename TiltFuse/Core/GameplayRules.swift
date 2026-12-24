import Foundation

struct PlayVector: Equatable, Sendable, Codable {
    var x: Double
    var y: Double
    static let zero = Self(x: 0, y: 0)

    static func + (a: Self, b: Self) -> Self { .init(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: Self, b: Self) -> Self { .init(x: a.x - b.x, y: a.y - b.y) }
    static func * (a: Self, b: Double) -> Self { .init(x: a.x * b, y: a.y * b) }
    var length: Double { hypot(x, y) }
    func dot(_ other: Self) -> Double { x * other.x + y * other.y }
    func limited(to maximum: Double) -> Self {
        let speed = length
        return speed > maximum && speed > 0 ? self * (maximum / speed) : self
    }
}

struct DragSample: Sendable {
    let position: PlayVector
    let time: Double
}

struct ThrowModel {
    static func velocity(samples: [DragSample], at time: Double, gain: Double = 0.9) -> PlayVector {
        let recent = samples.filter { $0.time >= time - 0.080001 && $0.time <= time }
            .suffix(8)
        guard let first = recent.first, let last = recent.last,
              last.time - first.time >= 0.012, time - last.time <= 0.08 else { return .zero }
        let delta = last.position - first.position
        return (delta * (gain / (last.time - first.time))).limited(to: 960)
    }
}

// Geometry follows the physical chamfered square, even when the face is enlarged.
enum ContactGeometry {
    // Projection of the same eight vertices as corners(), without an array.
    static func verticalExtent(angle: Double) -> Double {
        let h = BlockLayout.side * 0.5
        let k = h - BlockLayout.side * BlockLayout.chamferFraction
        let a = abs(sin(angle)), b = abs(cos(angle))
        return h * max(a, b) + k * min(a, b)
    }

    static func corners(center: PlayVector, angle: Double, side: Double = BlockLayout.side) -> [PlayVector] {
        let h = side / 2
        let k = h - side * BlockLayout.chamferFraction
        let c = cos(angle), s = sin(angle)
        let kc = k * c, ks = k * s, hc = h * c, hs = h * s
        let x = center.x, y = center.y
        return [
            PlayVector(x: x - kc + hs, y: y - ks - hc),
            PlayVector(x: x + kc + hs, y: y + ks - hc),
            PlayVector(x: x + hc + ks, y: y + hs - kc),
            PlayVector(x: x + hc - ks, y: y + hs + kc),
            PlayVector(x: x + kc - hs, y: y + ks + hc),
            PlayVector(x: x - kc - hs, y: y - ks + hc),
            PlayVector(x: x - hc - ks, y: y - hs + kc),
            PlayVector(x: x - hc + ks, y: y - hs - kc)
        ]
    }

    /// Compute projection bounds in one pass instead of allocating two
    /// temporary arrays for every separating axis.
    private static func projection(_ points: [PlayVector], axis: PlayVector) -> (min: Double, max: Double)? {
        guard let first = points.first else { return nil }
        var lower = first.dot(axis)
        var upper = lower
        for point in points.dropFirst() {
            let value = point.dot(axis)
            lower = min(lower, value)
            upper = max(upper, value)
        }
        return (lower, upper)
    }

    private static func overlaps(_ a: [PlayVector], _ b: [PlayVector], along axis: PlayVector) -> Bool {
        guard let aa = projection(a, axis: axis), let bb = projection(b, axis: axis) else { return false }
        return min(aa.max, bb.max) - max(aa.min, bb.min) >= BlockLayout.minimumFaceOverlap
    }

    static func hasFaceOverlap(_ a: [PlayVector], _ b: [PlayVector], angles: [Double]) -> Bool {
        for angle in angles {
            let c = cos(angle), s = sin(angle)
            if overlaps(a, b, along: PlayVector(x: c, y: s)) ||
                overlaps(a, b, along: PlayVector(x: -s, y: c)) {
                return true
            }
        }
        return false
    }

    private static func hasSeparatingAxis(from polygon: [PlayVector], _ a: [PlayVector], _ b: [PlayVector]) -> Bool {
        let count = polygon.count
        for i in 0..<count {
            let next = i + 1 < count ? i + 1 : 0
            let edge = polygon[next] - polygon[i]
            let normal = PlayVector(x: -edge.y, y: edge.x)
            if let aa = projection(a, axis: normal), let bb = projection(b, axis: normal),
               aa.max < bb.min || bb.max < aa.min {
                return true
            }
        }
        return false
    }

    private static func minimumVertexEdgeDistanceSquared(_ points: [PlayVector], to edges: [PlayVector]) -> Double {
        var answer = Double.infinity
        let edgeCount = edges.count
        for point in points {
            for i in 0..<edgeCount {
                let next = i + 1 < edgeCount ? i + 1 : 0
                let p = edges[i], q = edges[next]
                let edge = q - p
                let lengthSquared = edge.dot(edge)
                let offset = point - p
                let distSquared: Double
                if lengthSquared > 0 {
                    let t = min(1, max(0, offset.dot(edge) / lengthSquared))
                    let gap = point - (p + edge * t)
                    distSquared = gap.dot(gap)
                } else {
                    distSquared = offset.dot(offset)
                }
                if distSquared < answer { answer = distSquared }
            }
        }
        return answer
    }

    static func distance(_ a: [PlayVector], _ b: [PlayVector]) -> Double {
        guard !a.isEmpty, !b.isEmpty else { return .infinity }
        // A separating axis exists exactly when convex polygons do not overlap.
        guard hasSeparatingAxis(from: a, a, b) || hasSeparatingAxis(from: b, a, b) else { return 0 }
        // Work in squared distances, with a single square root at the end.
        // Board coordinates are finite and bounded by the scene/save validator.
        let answer = min(minimumVertexEdgeDistanceSquared(a, to: b),
                         minimumVertexEdgeDistanceSquared(b, to: a))
        return sqrt(answer)
    }

}

/// Integer tenths keep the HUD, floating labels and score in exact agreement.
/// Levelling raises the floor. Chain expiry removes only the temporary boost.
struct ScoreFactor: Equatable, Sendable, Codable {
    let tenths: Int

    init(level: Int, chain: Int) {
        tenths = 10 * chain + level - 1
    }

    func caption(in language: GameLanguage) -> String {
        "×" + language.decimal(Double(tenths) / 10)
    }

    func points(for size: Int) -> Int64 {
        RoundScoring.basePoints(for: size) * Int64(tenths) / 10
    }
}

struct RoundScoring: Sendable, Codable {
    private(set) var lastFactor = ScoreFactor(level: 1, chain: 1)
    private(set) var lastScoreBoost: Int64 = 1
    private let mode: GameMode
    private let comboWindow: Double
    private(set) var score: Int64 = 0
    private(set) var multiplier = 1
    private(set) var bestCombo = 1
    private var lastPop: Double?

    init(mode: GameMode = .endless, event: WeeklyEvent? = nil) {
        self.mode = mode
        comboWindow = mode == .weekly ? (event?.comboWindow ?? mode.comboWindow) : mode.comboWindow
    }

    var validEndlessState: Bool {
        mode == .endless && comboWindow == GameMode.endless.comboWindow && score >= 0 &&
            score < Int64.max / 4 && multiplier >= 1 && bestCombo >= multiplier &&
            bestCombo < 1_000_000 && lastFactor.tenths > 0 && lastFactor.tenths < 10_000_100 &&
            lastScoreBoost == 1 && (lastPop.map { $0.isFinite && $0 >= 0 } ?? true)
    }

    static func clusterBonus(for size: Int) -> Int {
        switch size {
        case 5...: return 3
        case 4: return 2
        case 3: return 1
        default: return 0
        }
    }

    static func basePoints(for size: Int) -> Int64 {
        guard size >= 3 else { return 0 }
        return Int64(size) * 100 * Int64(clusterBonus(for: size))
    }

    func lastMatchPoints(for size: Int) -> Int64 {
        lastFactor.points(for: size) * lastScoreBoost
    }

    @discardableResult
    mutating func resolve(sizes: [Int], cleared: Int = 0, at time: Double,
                          difficulty: DifficultyProfile = .initial, frenzy: Bool = false) -> Int64 {
        guard sizes.contains(where: { $0 >= 3 }) else { return 0 }
        if let previous = lastPop, time >= previous, time - previous < comboWindow {
            multiplier += 1
        } else { multiplier = 1 }
        lastPop = time
        bestCombo = max(bestCombo, multiplier)
        lastFactor = ScoreFactor(level: difficulty.level, chain: multiplier)
        lastScoreBoost = mode == .blitz && frenzy ? FlyByBonus.frenzyFactor : 1
        let matched = sizes.reduce(Int64(0)) { $0 + lastMatchPoints(for: $1) }
        let reward = MatchReward(sizes: sizes, multiplier: multiplier)
        let points = matched + reward.bonus(count: cleared) * lastScoreBoost
        score += points
        return points
    }
    mutating func resetChain() {
        lastPop = nil
        multiplier = 1
    }

    mutating func expire(at time: Double) {
        if let previous = lastPop, time - previous >= comboWindow { resetChain() }
    }
}

// The scene continues updating while only the physics world is stopped.
struct PlayClock: Sendable, Codable {
    static let preparationDuration = 4.5
    private(set) var preparationLeft = 0.0
    var preparing: Bool { preparationLeft > 0 }

    mutating func beginPreparation() {
        preparationLeft = Self.preparationDuration
        remainingHitstop = 0
        freezeLeft = 0
    }

    // activeTime runs through Freeze and hitstop; elapsed excludes Freeze.
    // time still drives drag, physics matching and combo expiry during Freeze.
    private(set) var activeTime: Double = 0
    // Visual particles and stage sweeps keep animating during preparation.
    private(set) var presentationTime: Double = 0
    private(set) var freezeLeft: Double = 0
    var progressFrozen: Bool { freezeLeft > 0 }

    mutating func freezeProgress(seconds: Double) {
        freezeLeft = max(freezeLeft, seconds)
    }

    private(set) var elapsed: Double = 0
    private(set) var time: Double = 0
    private(set) var remainingHitstop: Double = 0
    private(set) var isSuspended = false
    private var previous: Double?

    mutating func advance(to timestamp: Double) {
        guard !isSuspended else { return }
        guard let last = previous else { previous = timestamp; return }
        previous = timestamp
        let frame = max(0, timestamp - last)
        presentationTime += frame
        let waiting = min(frame, preparationLeft)
        preparationLeft -= waiting
        let delta = frame - waiting
        activeTime += delta
        let frozenProgress = min(freezeLeft, delta)
        freezeLeft = max(0, freezeLeft - frozenProgress)
        elapsed += delta - frozenProgress
        let frozen = min(remainingHitstop, delta)
        remainingHitstop = max(0, remainingHitstop - frozen)
        time += delta - frozen
    }

    mutating func hitstop(seconds: Double = 0.035) {
        remainingHitstop = max(remainingHitstop, seconds)
    }

    mutating func suspend() {
        isSuspended = true
        previous = nil
    }

    mutating func resume() {
        isSuspended = false
    }

    mutating func limitSavedFreeze(to maximum: Double) {
        freezeLeft = min(freezeLeft, maximum)
    }

    var validSavedState: Bool {
        [elapsed, time, activeTime, presentationTime, preparationLeft, freezeLeft, remainingHitstop]
            .allSatisfy { $0.isFinite && $0 >= 0 && $0 < 1_000_000_000 } &&
            elapsed <= activeTime + 0.000001 && time <= activeTime + 0.000001 && activeTime <= presentationTime + 0.000001 &&
            preparationLeft <= Self.preparationDuration && freezeLeft <= 7 &&
            remainingHitstop <= 1 && isSuspended && previous == nil
    }
}
