struct MatchReward: Sendable {
    let boardClear: Bool
    let combo: Bool

    init(sizes: [Int], multiplier: Int) {
        let largest = sizes.max() ?? 0
        boardClear = largest >= 5
        combo = sizes.contains(4) || (largest >= 3 && multiplier >= 2)
    }

    func bonus(count: Int) -> Int64 {
        (boardClear ? 5_000 : 0) + Int64(max(0, count)) * 100
    }

    // Resolve against a single snapshot. An intersection, even between
    // different crosses, can only retire a body once.
    func extraBlocks(poses: [BlockID: BlastPose], matched: Set<BlockID>,
                     crosses: [PlayVector]) -> Set<BlockID> {
        if boardClear { return Set(poses.keys).subtracting(matched) }
        guard !crosses.isEmpty else { return [] }
        return Set(poses.compactMap { id, pose -> BlockID? in
            guard !matched.contains(id), crosses.contains(where: { pose.intersects($0) }) else { return nil }
            return id
        })
    }
}

struct BlastPose {
    let center: PlayVector
    let angle: Double

    func intersects(_ origin: PlayVector) -> Bool {
        let corners = ContactGeometry.corners(center: center, angle: angle)
        let horizontal = corners.contains { $0.y <= origin.y } && corners.contains { $0.y >= origin.y }
        let vertical = corners.contains { $0.x <= origin.x } && corners.contains { $0.x >= origin.x }
        return horizontal || vertical
    }
}

enum Relay: Sendable {
    case pulse, beam

    static func kind(_ id: BlockID, mode: GameMode) -> Self? {
        guard mode == .endless || mode == .blitz else { return nil }
        let step: UInt64 = mode == .blitz ? 10 : 14
        guard id.rawValue > 0, id.rawValue % step == 0 else { return nil }
        return (id.rawValue / step).isMultiple(of: 2) ? .beam : .pulse
    }

    var glyph: String { self == .pulse ? "◎" : "↔" }

    static func wave(_ sources: Set<BlockID>, poses: [BlockID: BlastPose],
                     mode: GameMode, excluding: Set<BlockID>) -> Set<BlockID> {
        var hits = Set<BlockID>()
        for id in sources.sorted() {
            guard let type = kind(id, mode: mode), let origin = poses[id]?.center else { continue }
            let nearby = poses.keys.filter { !excluding.contains($0) && !hits.contains($0) }
                .compactMap { key -> (BlockID, Double)? in
                    guard let p = poses[key]?.center else { return nil }
                    let x = p.x - origin.x, y = p.y - origin.y
                    let distance = x*x + y*y
                    let hit = type == .pulse ? distance <= 100*100 : abs(y) <= 32
                    return hit ? (key, distance) : nil
                }.sorted { $0.1 == $1.1 ? $0.0 < $1.0 : $0.1 < $1.1 }
            hits.formUnion(nearby.prefix(3).map { $0.0 })
            if hits.count >= 6 { break }
        }
        return Set(hits.sorted().prefix(6))
    }
}
