struct MatchReward {
    let boardClear: Bool
    let combo: Bool

    init(sizes: [Int], multiplier: Int, megaWipeout: Bool = false) {
        let largest = sizes.max() ?? 0
        boardClear = megaWipeout || largest >= 5
        combo = (!megaWipeout && sizes.contains(4)) || (largest >= 3 && multiplier >= 2)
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
