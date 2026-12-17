struct MatchReward {
    let rows: Int
    let combo: Bool

    init(sizes: [Int], multiplier: Int) {
        let largest = sizes.max() ?? 0
        rows = largest >= 6 ? 2 : (largest == 5 ? 1 : 0)
        combo = sizes.contains(4) || (largest >= 3 && multiplier >= 2)
    }

    func extraBlocks(heights: [BlockID: Double], matched: Set<BlockID>, held: BlockID?) -> Set<BlockID> {
        guard rows > 0 else { return [] }
        let limit = Double(rows) * BlockLayout.side
        return Set(heights.compactMap { id, height in
            height < limit && id != held && !matched.contains(id) ? id : nil
        })
    }

    static func bonus(count: Int) -> Int64 { Int64(max(0, count)) * 100 }
}
