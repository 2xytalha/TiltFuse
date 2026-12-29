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

    // The queue bounds every column to twelve cells. Use stable coordinates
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

    // Public level numbers start at 1. Receipts and gameplay indexes start at 0.
    static let hardNumbers: Set<Int> = [5, 9, 13, 17, 23, 29, 34, 40, 45, 51, 56, 60]
    static func isHard(_ index: Int) -> Bool {
        levels.indices.contains(index) && hardNumbers.contains(index + 1)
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
        Puzzle(["20", "10221", "21", "00"], "2200"),
        Puzzle(["31332", "2", "32100", "32"], "10232"),
        Puzzle(["22", "3", "21", "01022"], "20331"),
        Puzzle(["3014", "20141", "44", "2"], "043243"),
        Puzzle(["42240", "3340", "41142", "2"], "024321"),
        Puzzle(["10", "102", "21", "21"], "011"),
        Puzzle(["00", "2", "231", "1300"], "01230"),
        Puzzle(["31", "30", "03", "032", "2"], "32113"),
        Puzzle(["1", "2", "02202", "0"], "2211"),
        Puzzle(["2", "31", "3", "10"], "203210"),
        Puzzle(["3", "2030", "1211", "33", "1"], "231013"),
        Puzzle(["32", "0203", "0", "1"], "3121"),
        Puzzle(["0", "3003", "233", "1", "1"], "12332"),
        Puzzle(["2", "303", "2", "1"], "310102"),
        Puzzle(["13", "31", "32", "1213", "01"], "002313"),
        Puzzle(["1", "2201", "4132", "43121"], "2340021"),
        Puzzle(["00", "1", "1001", "2"], "0220"),
        Puzzle(["230", "12321", "211", "2"], "110032"),
        Puzzle(["2", "3", "3103", "0", "33"], "132120"),
        Puzzle(["10", "10", "3121", "32"], "21301"),
        Puzzle(["0", "32113", "414", "41"], "2002311"),
        Puzzle(["03", "0122", "213", "2313", "1"], "2033211"),
        Puzzle(["2", "23", "3100", "3"], "0112"),
        Puzzle(["133", "10", "2310", "23212"], "3310122"),
        Puzzle(["03", "223", "112", "232", "3"], "331020"),
        Puzzle(["200", "32", "3133", "00", "1"], "210330"),
        Puzzle(["2140", "133", "2010", "01"], "43102041"),
        Puzzle(["33", "122", "1", "0"], "30102"),
        Puzzle(["13133", "32", "12", "13033"], "0321103"),
        Puzzle(["0400", "43", "1", "2", "2"], "214313"),
        Puzzle(["0", "2", "2332", "1"], "01301"),
        Puzzle(["3232", "2313", "2", "0", "0"], "3311202"),
        Puzzle(["3230", "023", "20", "1", "2300"], "3021132"),
        Puzzle(["11", "3", "320", "2"], "03102"),
        Puzzle(["304", "40", "21", "1"], "0313242"),
        Puzzle(["4224", "21", "230", "0"], "14231320"),
        Puzzle(["332", "02", "1303", "1", "0220"], "3221030"),
        Puzzle(["2", "322", "0", "14", "0"], "3431041"),
        Puzzle(["1", "10", "0322", "131"], "31021"),
        Puzzle(["4", "02", "3101", "020"], "12403430"),
        Puzzle(["11", "2001", "241", "32", "342"], "1212043"),
        Puzzle(["32", "131", "3031", "3", "1"], "0210231"),
    ]
}
