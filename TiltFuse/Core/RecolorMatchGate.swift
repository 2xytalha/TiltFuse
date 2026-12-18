/// A color bomb changes surfaces only. Components that already existed after
/// recoloring wait for a player's release or a new connection. Normal BFS
/// and normal fuse/scoring rules still decide every detonation.
struct RecolorMatchGate: Sendable, Codable {
    private var waiting: [Set<BlockID>] = []
    private var armed: Set<BlockID> = []

    mutating func begin(components: [[BlockID]]) {
        waiting = components.map { Set($0) }.filter { $0.count >= 3 }
        armed.removeAll()
    }

    mutating func release(_ id: BlockID) {
        if waiting.contains(where: { $0.contains(id) }) { armed.insert(id) }
    }

    mutating func eligible(_ components: [[BlockID]]) -> [[BlockID]] {
        guard !waiting.isEmpty else { return components }
        return components.filter { component in
            let ids = Set(component)
            let overlaps = waiting.contains { !$0.isDisjoint(with: ids) }
            let unchanged = waiting.contains { ids.isSubset(of: $0) }
            guard !unchanged || !armed.isDisjoint(with: ids) else { return false }
            if overlaps { armed.formUnion(ids) }
            return true
        }
    }

    mutating func remove(_ id: BlockID) {
        for index in waiting.indices { waiting[index].remove(id) }
        waiting.removeAll { $0.count < 3 }
        armed.remove(id)
        if waiting.isEmpty { armed.removeAll() }
    }
}
