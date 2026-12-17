import Foundation

enum RestingMatchChecks {
    private static func id(_ value: UInt64) -> BlockID { BlockID(rawValue: value) }

    private static func pose(_ value: UInt64, _ x: Double, _ y: Double,
                             color: BlockColor = .coral, angle: Double = 0,
                             resting: Bool = false) -> MatchPose {
        MatchPose(id: id(value), color: color, center: .init(x: x, y: y),
                  angle: angle, resting: resting)
    }

    private static func edge(_ a: UInt64, _ b: UInt64) -> ContactEdge {
        ContactEdge(id(a),id(b))
    }

    static func run() {
        let side = BlockLayout.side
        // Reproduce the screenshot: two horizontal neighbors and one resting
        // above them, with roughly four scene points of physics-body gap.
        let triplet = [pose(1,0,0,resting: true),
                       pose(2,side+4.2,0,resting: true),
                       pose(3,side-6,side+3.5,resting: true)]
        let expected = [[id(1),id(2),id(3)]]
        var scanner = RestingMatchScanner()
        precondition(scanner.scan(poses: triplet,physicalEdges: [],at: 0) == expected)
        print("PASS screenshot-shaped sleeping triple without collision callbacks")

        let awake = [pose(1,0,0),pose(2,side+4.2,0),pose(3,side-6,side+3.5)]
        scanner = RestingMatchScanner()
        precondition(scanner.scan(poses: awake,physicalEdges: [],at: 0) == expected)
        precondition(scanner.scan(poses: awake,physicalEdges: [],at: 0.01) == nil)
        precondition(scanner.scan(poses: awake,physicalEdges: [],at: 0.017) == expected)
        print("PASS immediate awake matches and 60 Hz scan")

        scanner = RestingMatchScanner()
        let wider = [pose(1,0,0),pose(2,side+9.2,0),pose(3,2*(side+9.2),0)]
        precondition(scanner.scan(poses: wider,physicalEdges: [],at: 0) == expected)
        scanner = RestingMatchScanner()
        let stacked = [pose(1,0,0),pose(2,0,side+9.2),pose(3,0,2*(side+9.2))]
        precondition(scanner.scan(poses: stacked,physicalEdges: [],at: 0) == expected)
        print("PASS 9.5 point horizontal and vertical adjacency without dwell")

        // A new real contact arrives between regular scans. It can be combined
        // with the fresh proximity edge even when hardware reports no contact.
        scanner = RestingMatchScanner()
        let pair = Array(awake.prefix(2))
        precondition(scanner.scan(poses: pair,physicalEdges: [],at: 0) == [])
        precondition(scanner.scan(poses: pair,physicalEdges: [],at: 0.05) == [])
        let movedThird = pose(3,2*(side+4.2),0)
        precondition(scanner.scan(poses: pair+[movedThird],physicalEdges: [edge(2,3)],at: 0.06) == expected)
        print("PASS actual contact joins sleeping neighbors between periodic scans")

        scanner = RestingMatchScanner()
        precondition(scanner.scan(poses: pair,physicalEdges: [],at: 0) == [])
        precondition(scanner.scan(poses: pair,physicalEdges: [],at: 0.05) == [])
        let separatedFirst = pose(1,-100,0)
        precondition(scanner.scan(poses: [separatedFirst,pair[1],movedThird],
                                  physicalEdges: [edge(2,3)],at: 0.06) == [])
        print("PASS separated proximity edge cannot create a phantom match")

        scanner = RestingMatchScanner()
        let distant = [pose(1,0,0,resting: true),pose(2,side+9.7,0,resting: true),
                       pose(3,2*(side+9.7),0,resting: true)]
        precondition(scanner.scan(poses: distant,physicalEdges: [],at: 0) == [])
        scanner = RestingMatchScanner()
        let diagonal = [pose(1,0,0,resting: true),pose(2,side,side,resting: true),
                        pose(3,side*2,side*2,resting: true)]
        precondition(scanner.scan(poses: diagonal,physicalEdges: [],at: 0) == [])
        scanner = RestingMatchScanner()
        let mixed = [pose(1,0,0,resting: true),pose(2,side,0,color: .mint,resting: true),
                     pose(3,2*side,0,resting: true)]
        precondition(scanner.scan(poses: mixed,physicalEdges: [edge(1,2),edge(2,3)],at: 0) == [])
        print("PASS threshold boundaries, diagonal gaps and color separation")

        scanner = RestingMatchScanner()
        let rotated = [pose(1,0,0,angle: .pi/4,resting: true),
                       pose(2,side*1.25,0,angle: .pi/4,resting: true),
                       pose(3,side*2.5,0,angle: .pi/4,resting: true)]
        precondition(scanner.scan(poses: rotated,physicalEdges: [],at: 0) == expected)
        scanner.invalidate()
        precondition(scanner.scan(poses: Array(rotated.prefix(2)),physicalEdges: [edge(2,3)],at: 0.01) == [])
        scanner.invalidate()
        precondition(scanner.scan(poses: [],physicalEdges: [edge(1,2),edge(2,3)],at: 0.02) == [])
        print("PASS rotated enlarged bodies, held/removed blocks and stale contact IDs")

        var random = SystemRandomNumberGenerator()
        precondition(abs(side/47-64.0/47)<0.000001 && side/47 >= 1.35 && side/47 <= 1.40)
        for _ in 0..<100 {
            let positions = BlockLayout.starterPositions(using: &random)
            precondition(positions.count == 4)
            for i in positions.indices {
                let a = positions[i]
                precondition(a.x-side/2>0 && a.x+side/2<360 && a.y==side/2+1)
                for j in positions.indices where j>i {
                    precondition(abs(a.x-positions[j].x)>=side)
                }
            }
        }
        let lanes = BlockLayout.spawnLanes(width: 360)
        precondition(lanes.count == 4)
        precondition(lanes.allSatisfy { $0 >= BlockLayout.dragMargin && $0 <= 360-BlockLayout.dragMargin })
        precondition(BlockLayout.spawnClearance>2*BlockLayout.radius)
        precondition(BlockLayout.dragMargin>BlockLayout.radius)
        print("PASS 36 percent resize, four random floor blocks and spawn clearance")
    }
}
