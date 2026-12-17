enum MatchFinder {
    // Return maximal components in stable ID order. The minimum is applied
    // only after the entire BFS queue is exhausted; it is never a size cap.
    static func components(in board: BoardSnapshot, minimum: Int = 3) -> [[BlockID]] {
        precondition(minimum > 0)
        var graph: [BlockID: [BlockID]] = [:]
        graph.reserveCapacity(board.colors.count)
        for edge in board.contacts {
            guard edge.low != edge.high,
                  let color = board.colors[edge.low],
                  board.colors[edge.high] == color else { continue }
            graph[edge.low, default: []].append(edge.high)
            graph[edge.high, default: []].append(edge.low)
        }

        var seen: Set<BlockID> = []
        var result: [[BlockID]] = []
        for start in board.colors.keys.sorted() {
            guard seen.insert(start).inserted else { continue }
            var queue = [start]
            var cursor = 0
            while cursor < queue.count {
                let current = queue[cursor]
                cursor += 1
                for other in graph[current, default: []] where seen.insert(other).inserted {
                    queue.append(other)
                }
            }
            if queue.count >= minimum { result.append(queue.sorted()) }
        }
        return result
    }
}
