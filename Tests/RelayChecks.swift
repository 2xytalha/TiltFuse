// Regression for IDs once used by the experimental pulse and beam rules.
enum OrdinaryBlockChecks {
    static func run() {
        for n in [10,14,20,28,140] {
            let ids = (n...n+3).map { BlockID(rawValue: UInt64($0)) }
            let board = BoardSnapshot(colors: [ids[0]: .mint, ids[1]: .mint, ids[2]: .mint, ids[3]: .blue],
                                      contacts: Set((0..<3).map { ContactEdge(ids[$0],ids[$0+1]) }))
            let matched = Set(MatchFinder.components(in: board).flatMap { $0 })
            precondition(matched == Set(ids.prefix(3)))
            let poses = [ids[3]: BlastPose(center: PlayVector(x: 20, y: 0), angle: 0)]
            let normal = MatchReward(sizes: [3], multiplier: 1)
            precondition(normal.extraBlocks(poses: poses, matched: matched, crosses: []).isEmpty)
            let cross = MatchReward(sizes: [4], multiplier: 1)
            precondition(cross.extraBlocks(poses: poses, matched: matched, crosses: [.zero]) == [ids[3]])
            precondition(MatchReward(sizes: [5], multiplier: 1).boardClear)
        }
        print("PASS ordinary blocks independent of old special IDs, crosses and board clears")
    }
}
