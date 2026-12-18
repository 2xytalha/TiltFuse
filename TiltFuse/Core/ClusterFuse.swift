/// Debounce detonation, not detection. A fresh connected component can grow
/// while its fuse is lit; every scan replaces its membership with live IDs.
struct ClusterFuse: Sendable, Codable {
    static let quietWindow = 0.30
    static let maximumWindow = 0.75

    private struct Candidate: Sendable, Codable {
        let members: Set<BlockID>
        let startedAt: Double
        let changedAt: Double
    }

    struct Result: Sendable {
        let ready: [[BlockID]]
        let fusing: Set<BlockID>
    }

    private var candidates: [Candidate] = []

    mutating func inspect(components: [[BlockID]], at time: Double) -> Result {
        var next: [Candidate] = []
        var ready: [[BlockID]] = []
        var fusing: Set<BlockID> = []
        for component in components {
            let members = Set(component)
            guard members.count >= 3 else { continue }
            // A merger inherits the oldest fuse. A component with only one
            // surviving member is a genuinely new match, not a stale fuse.
            let predecessors = candidates.filter { $0.members.intersection(members).count >= 2 }
            let started = predecessors.map(\.startedAt).min() ?? time
            let unchanged = predecessors.first { $0.members == members }
            let changed = unchanged?.changedAt ?? time
            if time - changed >= Self.quietWindow - 0.000001 ||
                time - started >= Self.maximumWindow - 0.000001 {
                ready.append(members.sorted())
            } else {
                next.append(Candidate(members: members, startedAt: started, changedAt: changed))
                fusing.formUnion(members)
            }
        }
        candidates = next
        return Result(ready: ready, fusing: fusing)
    }
}
