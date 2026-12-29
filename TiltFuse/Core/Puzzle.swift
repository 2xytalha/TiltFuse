struct Puzzle: Equatable, Sendable {
    private(set) var columns: [[BlockColor]]
    private(set) var queue: [BlockColor]
    var won: Bool { columns.allSatisfy { $0.isEmpty } }
    var finished: Bool { won || queue.isEmpty }

    private init(_ layout: [String], _ drops: String) {
        func colors(_ text: String) -> [BlockColor] {
            text.utf8.map { BlockColor(rawValue: $0 - 48)! }
        }
        columns = layout.map(colors)
        queue = colors(drops)
    }

    // The queue bounds every column to ten cells. Use stable coordinates
    // within each snapshot and rebuild contacts only after gravity settles.
    struct Cell: Hashable, Sendable {
        let lane: Int
        let row: Int
    }

    struct Wave: Sendable {
        let removed: Set<Cell>
        let remaining: [[BlockColor]]
    }

    @discardableResult
    mutating func drop(_ lane: Int, wave: (Wave) -> Void = { _ in }) -> Int {
        guard columns.indices.contains(lane), !finished else { return 0 }
        columns[lane].append(queue.removeFirst())
        var waves = 0
        func id(_ x: Int, _ y: Int) -> BlockID { BlockID(rawValue: UInt64(1 + x * 16 + y)) }
        while true {
            var colors: [BlockID: BlockColor] = [:]
            var edges = Set<ContactEdge>()
            for (x, column) in columns.enumerated() {
                for (y, color) in column.enumerated() {
                    let key = id(x, y)
                    colors[key] = color
                    if x > 0 && columns[x-1].count > y { edges.insert(ContactEdge(key, id(x-1,y))) }
                    if y > 0 { edges.insert(ContactEdge(key, id(x,y-1))) }
                }
            }
            let snapshot = BoardSnapshot(colors: colors, contacts: edges)
            let gone = Set(MatchFinder.components(in: snapshot).flatMap { $0 })
            if gone.isEmpty { return waves }
            waves += 1
            var removed = Set<Cell>()
            for x in columns.indices {
                columns[x] = columns[x].enumerated().compactMap { y, color in
                    guard gone.contains(id(x,y)) else { return color }
                    removed.insert(Cell(lane: x, row: y))
                    return nil
                }
            }
            wave(Wave(removed: removed, remaining: columns))
        }
    }

    static let levels: [Puzzle] = [
        Puzzle(["1", "011", "0"], "0"),
        Puzzle(["0", "010", "1"], "1"),
        Puzzle(["", "1100", "0"], "1"),
        Puzzle(["01", "2201", "0"], "12"),
        Puzzle(["21", "2021", "1"], "00"),
        Puzzle(["12", "1001", "2"], "02"),
        Puzzle(["232", "131", "10", "0"], "032"),
        Puzzle(["13", "1030", "21", "2"], "230"),
        Puzzle(["3", "21", "2123", "00"], "310"),
        Puzzle(["4", "42", "3212", "3013"], "1400"),
        Puzzle(["3", "310", "414", "4022"], "2310"),
        Puzzle(["1", "1233", "2040", "24"], "3014"),
        Puzzle(["20", "301", "3414", "4"], "21320"),
        Puzzle(["31", "4134", "24", "20"], "00312"),
        Puzzle(["1002", "32", "142", "4"], "40313"),
        Puzzle(["3", "410", "1210", "4"], "324302"),
        Puzzle(["434", "42", "103", "0"], "012312"),
        Puzzle(["204", "0", "1331", "1"], "443220"),
    ]
}
