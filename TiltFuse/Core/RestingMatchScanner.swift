import Foundation

struct MatchPose: Equatable, Sendable {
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
    private var lastPoses: [MatchPose] = []
    private var lastGroups: [[BlockID]] = []
    private(set) var geometryPasses: UInt64 = 0
    private(set) var pairs: [[BlockID]] = []

    mutating func invalidate() { forced = true }

    mutating func scan(poses: [MatchPose], physicalEdges: Set<ContactEdge>,
                       at time: Double) -> [[BlockID]]? {
        var colors: [BlockID: BlockColor] = [:]
        colors.reserveCapacity(poses.count)
        for pose in poses { colors[pose.id] = pose.color }
        let actual = Set(physicalEdges.filter { edge in
            guard edge.low != edge.high, let color = colors[edge.low] else { return false }
            return colors[edge.high] == color
        })
        let periodic = time >= nextPeriodicScan
        let contactChanged = actual != lastPhysicalEdges
        guard forced || periodic || contactChanged else { return nil }

        let ordered = poses.sorted { $0.id < $1.id }
        let canReuse = !forced && !contactChanged && ordered == lastPoses
        forced = false
        lastPhysicalEdges = actual
        if periodic { nextPeriodicScan = time + BlockLayout.scanInterval }

        // A stationary board still returns its groups on every due scan so
        // ClusterFuse advances normally. Reuse only an EXACT pose/contact
        // snapshot, not a velocity or sleep-based approximation.
        if canReuse { return lastGroups }
        geometryPasses &+= 1
        lastPoses = ordered

        var edges = actual
        let byColor = Dictionary(grouping: ordered, by: \.color)
        let broadPhase = 2*BlockLayout.radius + BlockLayout.matchPadding
        for group in byColor.values where group.count >= 2 {
            // Only same-color nearby pairs need polygons. Cache each outline
            // within this scan after its first use.
            var polygons: [BlockID: [PlayVector]] = [:]
            for i in group.indices {
                let a = group[i]
                for j in group.indices.dropFirst(i + 1) {
                    let b = group[j]
                    let offset = a.center - b.center
                    guard abs(offset.x) <= broadPhase, abs(offset.y) <= broadPhase,
                          offset.length <= broadPhase else { continue }
                    let edge = ContactEdge(a.id, b.id)
                    // Reported physical contacts already connect these IDs.
                    guard !edges.contains(edge) else { continue }
                    if polygons[a.id] == nil {
                        polygons[a.id] = ContactGeometry.corners(center: a.center, angle: a.angle)
                    }
                    if polygons[b.id] == nil {
                        polygons[b.id] = ContactGeometry.corners(center: b.center, angle: b.angle)
                    }
                    guard let polygonA = polygons[a.id], let polygonB = polygons[b.id] else { continue }
                    let gap = ContactGeometry.distance(polygonA,polygonB)
                    guard gap <= BlockLayout.matchPadding + 0.000001 else { continue }
                    if gap <= BlockLayout.cornerPadding + 0.000001 ||
                        ContactGeometry.hasFaceOverlap(polygonA, polygonB, angles: [a.angle, b.angle]) {
                        edges.insert(edge)
                    }
                }
            }
        }
        let groups = MatchFinder.components(in: BoardSnapshot(colors: colors, contacts: edges), minimum: 2)
        pairs = groups.filter { $0.count == 2 }
        lastGroups = groups.filter { $0.count >= 3 }
        return lastGroups

    }
}
