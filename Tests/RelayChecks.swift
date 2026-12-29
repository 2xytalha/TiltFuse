enum RelayChecks {
    static func run() {
        func id(_ n: Int) -> BlockID { BlockID(rawValue: UInt64(n)) }
        for (mode, count) in [(GameMode.endless, 100), (.blitz, 140), (.weekly, 0), (.daily, 0)] {
            let drops = (1...1400).compactMap { Relay.kind(id($0), mode: mode) }
            precondition(drops.count == count && drops.filter { $0 == .pulse }.count == count / 2)
        }
        let keys = (1...80).map(id)
        let sources = Set(keys.filter { Relay.kind($0, mode: .endless) != nil })
        let entries = keys.map { key in
            (key, BlastPose(center: PlayVector(x: Double(key.rawValue) * 64, y: 0), angle: 0))
        }
        let forward = Dictionary(uniqueKeysWithValues: entries)
        let reverse = Dictionary(uniqueKeysWithValues: entries.reversed())
        let a = Relay.wave(sources, poses: forward, mode: .endless, excluding: sources)
        let b = Relay.wave(sources, poses: reverse, mode: .endless, excluding: sources)
        precondition(a == b && a.count == 6 && a.isDisjoint(with: sources))
        precondition(MatchReward(sizes: [3], multiplier: 1).bonus(count: a.count) == 600)
        let chain: [BlockID: BlastPose] = [
            id(14): BlastPose(center: .zero, angle: 0),
            id(28): BlastPose(center: PlayVector(x: 64, y: 0), angle: 0),
            id(29): BlastPose(center: PlayVector(x: 256, y: 0), angle: 0)
        ]
        let first = Relay.wave([id(14)], poses: chain, mode: .endless, excluding: [id(14)])
        let second = Relay.wave(first, poses: chain, mode: .endless, excluding: first.union([id(14)]))
        precondition(first == [id(28)] && second == [id(29)])
        print("PASS relay spacing, full board, bounded chains and deterministic scoring")
    }
}
