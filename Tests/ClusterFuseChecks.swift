enum ClusterFuseChecks {
    static func run() {
        func ids(_ values: ClosedRange<Int>) -> [BlockID] {
            values.map { BlockID(rawValue: UInt64($0)) }
        }

        var growing = ClusterFuse()
        precondition(growing.inspect(components: [ids(1...3)], at: 0).fusing == Set(ids(1...3)))
        precondition(growing.inspect(components: [ids(1...4)], at: 0.15).ready.isEmpty)
        precondition(growing.inspect(components: [ids(1...5)], at: 0.30).ready.isEmpty)
        precondition(growing.inspect(components: [ids(1...5)], at: 0.59).ready.isEmpty)
        precondition(growing.inspect(components: [ids(1...5)], at: 0.60).ready == [ids(1...5)])

        var separate = ClusterFuse()
        precondition(separate.inspect(components: [ids(1...7)], at: 0).ready.isEmpty)
        precondition(separate.inspect(components: [ids(1...7), ids(8...10)], at: 0.15).ready.isEmpty)
        let first = separate.inspect(components: [ids(1...7), ids(8...10)], at: 0.30)
        precondition(first.ready == [ids(1...7)] && first.fusing == Set(ids(8...10)))
        precondition(separate.inspect(components: [ids(8...10)], at: 0.45).ready == [ids(8...10)])

        var split = ClusterFuse()
        precondition(split.inspect(components: [ids(1...3)], at: 0).ready.isEmpty)
        precondition(split.inspect(components: [], at: 0.2).fusing.isEmpty)
        precondition(split.inspect(components: [ids(1...3)], at: 2).ready.isEmpty)
        precondition(split.inspect(components: [ids(1...3)], at: 2.3).ready == [ids(1...3)])

        var merge = ClusterFuse()
        precondition(merge.inspect(components: [ids(1...3), ids(4...6)], at: 0).ready.isEmpty)
        precondition(merge.inspect(components: [ids(1...6)], at: 0.20).ready.isEmpty)
        precondition(merge.inspect(components: [ids(1...6)], at: 0.50).ready == [ids(1...6)])

        var cap = ClusterFuse()
        precondition(cap.inspect(components: [ids(1...3)], at: 0).ready.isEmpty)
        precondition(cap.inspect(components: [ids(1...4)], at: 0.25).ready.isEmpty)
        precondition(cap.inspect(components: [ids(1...5)], at: 0.50).ready.isEmpty)
        precondition(cap.inspect(components: [ids(1...6)], at: 0.74).ready.isEmpty)
        precondition(cap.inspect(components: [ids(1...6)], at: 0.75).ready == [ids(1...6)])

        var scanner = RestingMatchScanner()
        var live = ClusterFuse()
        func poses(_ count: Int) -> [MatchPose] {
            ids(1...count).enumerated().map { index, id in
                MatchPose(id: id, color: .mint,
                          center: .init(x: Double(index) * BlockLayout.side, y: 0),
                          angle: 0, resting: true)
            }
        }
        let three = scanner.scan(poses: poses(3), physicalEdges: [], at: 0) ?? []
        precondition(live.inspect(components: three, at: 0).fusing == Set(ids(1...3)))
        let six = scanner.scan(poses: poses(6), physicalEdges: [], at: 0.15) ?? []
        precondition(live.inspect(components: six, at: 0.15).ready.isEmpty)
        let settled = scanner.scan(poses: poses(6), physicalEdges: [], at: 0.45) ?? []
        precondition(live.inspect(components: settled, at: 0.45).ready == [ids(1...6)])
        print("PASS full cluster fuse: growth, independent groups, cancellation, merge, time cap and live resting graph")
    }
}
