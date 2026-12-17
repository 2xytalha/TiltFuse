import Foundation

struct MatchPose: Sendable {
    let id: BlockID
    let color: BlockColor
    let center: PlayVector
    let angle: Double
    let resting: Bool
}

/// Rebuilds the full spatial contact graph on a regular cadence, with a fresh
/// graph on collision changes. Sleeping bodies don't need to send any events.
struct RestingMatchScanner: Sendable {
    private var lastPhysicalEdges: Set<ContactEdge> = []
    private var nextPeriodicScan = 0.0
    private var forced = true
    private(set) var pairs: [[BlockID]] = []

    mutating func invalidate() { forced = true }

    mutating func scan(poses: [MatchPose], physicalEdges: Set<ContactEdge>,
                       at time: Double) -> [[BlockID]]? {
        let colors = Dictionary(uniqueKeysWithValues: poses.map { ($0.id,$0.color) })
        let actual = Set(physicalEdges.filter { edge in
            guard edge.low != edge.high, let color = colors[edge.low] else { return false }
            return colors[edge.high] == color
        })
        let periodic = time >= nextPeriodicScan
        guard forced || periodic || actual != lastPhysicalEdges else { return nil }

        forced = false
        lastPhysicalEdges = actual
        if periodic { nextPeriodicScan = time + BlockLayout.scanInterval }

        var edges = actual
        let ordered = poses.sorted { $0.id < $1.id }
        let polygons = Dictionary(uniqueKeysWithValues: ordered.map {
            ($0.id, ContactGeometry.corners(center: $0.center, angle: $0.angle, side: BlockLayout.side))
        })
        let broadPhase = 2*BlockLayout.radius + BlockLayout.matchPadding
        for i in ordered.indices {
            let a = ordered[i]
            for j in ordered.indices where j > i {
                let b = ordered[j]
                guard a.color == b.color,
                      (a.center-b.center).length <= broadPhase,
                      let polygonA = polygons[a.id], let polygonB = polygons[b.id] else { continue }

                let gap = ContactGeometry.distance(polygonA,polygonB)
                guard gap <= BlockLayout.matchPadding + 0.000001 else { continue }
                // Widen face-to-face and stacked matches without accepting
                // extra purely diagonal gaps. True contact is still immediate.
                if gap <= BlockLayout.cornerPadding + 0.000001 ||
                    ContactGeometry.hasFaceOverlap(polygonA, polygonB, angles: [a.angle, b.angle]) {
                    edges.insert(ContactEdge(a.id,b.id))
                }
            }
        }

        // Detection has no dwell timer or sleeping-body requirement. Each scan uses only
        // fresh geometry and the currently reported physical contacts.
        let groups = MatchFinder.components(in: BoardSnapshot(colors: colors, contacts: edges), minimum: 2)
        pairs = groups.filter { $0.count == 2 }
        return groups.filter { $0.count >= 3 }
    }
}
