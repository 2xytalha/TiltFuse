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
    private var firstSeen: [ContactEdge: Double] = [:]
    private var lastPhysicalEdges: Set<ContactEdge> = []
    private var nextPeriodicScan = 0.0
    private var forced = true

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
        var current: [ContactEdge: Double] = [:]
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
                let edge = ContactEdge(a.id,b.id)
                let since = firstSeen[edge] ?? time
                current[edge] = since

                // True overlap or two sleeping bodies are already reliable.
                // For padding-only moving/false-awake pairs, require sustained
                // geometric adjacency rather than absolute velocity. This also
                // catches blocks that remain awake because of contact jitter.
                if gap <= 0.000001 || (a.resting && b.resting) ||
                    time-since >= BlockLayout.confirmationTime-0.000001 {
                    edges.insert(edge)
                }
            }
        }

        // Forget any separated or removed pair. Never join a new physical
        // contact to a stale proximity edge from an earlier frame.
        firstSeen = current
        return MatchFinder.components(in: BoardSnapshot(colors: colors, contacts: edges))
    }
}
