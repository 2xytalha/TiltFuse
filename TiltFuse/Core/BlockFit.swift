import Foundation

struct BlockFit: Codable, Equatable, Sendable {
    struct Piece: Codable, Equatable, Sendable {
        // Offsets use the same row stride as the board.
        let cells: [Int]
        let color: BlockColor
        var width: Int { (cells.map { $0 % 8 }.max() ?? 0) + 1 }
        var height: Int { (cells.max() ?? 0) / 8 + 1 }
    }

    static let shapes = [[0], [0,1], [0,8], [0,1,2], [0,8,16], [0,1,8,9],
                         [0,8,9], [0,1,8], [0,1,9], [1,8,9], [0,1,2,9],
                         [0,1,2,3], [0,8,16,24], [0,8,16,17,18], [0,1,2,8,9,10],
                         [0,1,2,8,9,10,16,17,18], [0,1,9,10], [0,1,2,3,4]]
    static let saveKey = "droprush.fit.round.v1"
    static let bestKey = "droprush.fit.best.v1"
    private(set) var board: [BlockColor?]
    private(set) var rack: [Piece?]
    private(set) var score = 0
    private(set) var combo = 0
    private var seed: UInt64

    init(seed: UInt64, board: [BlockColor?] = Array(repeating: nil, count: 64)) {
        self.seed = seed
        self.board = board.count == 64 ? board : Array(repeating: nil, count: 64)
        rack = [Piece(cells: [0,8,9], color: .orange), Piece(cells: [0,1,8,9], color: .mint),
                Piece(cells: [0,1,2], color: .violet)]
    }

    static func restore(_ data: Data?) -> Self? {
        guard let data, data.count < 8192, var value = try? JSONDecoder().decode(Self.self, from: data),
              value.board.count == 64, value.rack.count == 3, value.rack.contains(where: { $0 != nil }),
              value.rack.compactMap({ $0 }).allSatisfy({ shapes.contains($0.cells) }),
              (0...1_000_000_000).contains(value.score), (0...8).contains(value.combo) else { return nil }
        if value.rack.allSatisfy({ $0 != nil }), !value.canFinishTray {
            value.deal()
        }
        return value
    }

    func targets(_ slot: Int, at origin: Int) -> [Int]? {
        guard rack.indices.contains(slot), let piece = rack[slot], board.indices.contains(origin),
              origin % 8 + piece.width <= 8, origin / 8 + piece.height <= 8 else { return nil }
        let indices = piece.cells.map { $0 + origin }
        return indices.allSatisfy { board[$0] == nil } ? indices : nil
    }

    var over: Bool {
        !rack.indices.contains { slot in
            rack[slot] != nil && board.indices.contains { targets(slot, at: $0) != nil }
        }
    }

    private mutating func draw(_ count: Int) -> Int {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return Int((seed >> 32) % UInt64(count))
    }

    // Each mask is an actual legal translation of one shape on an empty grid.
    // Occupancy, not colour, determines simultaneous row and column clears.
    private struct Translation: Sendable {
        let at: Int
        let mask: UInt64
    }

    private static let translations: [[Translation]] = shapes.map { shape in
        let width = (shape.map { $0 % 8 }.max() ?? 0) + 1
        let last = shape.max() ?? 0
        let mask = shape.reduce(UInt64(0)) { $0 | (UInt64(1) << $1) }
        return (0..<(64 - last)).compactMap { at -> Translation? in
            guard at % 8 + width <= 8 else { return nil }
            return Translation(at: at, mask: mask << at)
        }
    }

    private static let stripes: [UInt64] = (0..<8).flatMap { i -> [UInt64] in
        [UInt64(255) << (8*i), UInt64(0x0101010101010101) << i]
    }

    private var occupied: UInt64 {
        board.indices.reduce(UInt64(0)) { board[$1] == nil ? $0 : $0 | (UInt64(1) << $1) }
    }

    private static func settle(_ filled: UInt64) -> UInt64 {
        var clear: UInt64 = 0
        for stripe in stripes where filled & stripe == stripe { clear |= stripe }
        return filled & ~clear
    }

    // Used once on restoration to recognize dead-on-arrival legacy trays.
    // A partial tray belongs to the player's actual decisions and stays intact.
    var canFinishTray: Bool {
        let indices = rack.compactMap { $0 }.compactMap { Self.shapes.firstIndex(of: $0.cells) }
        func search(_ filled: UInt64, _ pending: Int) -> Bool {
            if pending == 0 { return true }
            for i in indices.indices where pending & (1 << i) != 0 {
                let rest = pending ^ (1 << i)
                for move in Self.translations[indices[i]] where filled & move.mask == 0 {
                    if rest == 0 || search(Self.settle(filled | move.mask), rest) { return true }
                }
            }
            return false
        }
        return search(occupied, (1 << indices.count) - 1)
    }

    // Construct a witness in three moves on a shadow board, then hide its order.
    // This avoids repeated rerolling, timeouts and full game copies on the UI thread.
    @discardableResult
    mutating func deal() -> [(slot: Int, at: Int)] {
        let palette: [BlockColor] = [.mint, .coral, .violet, .honey, .blue, .orange]
        var filled = occupied
        var picks: [(shape: Int, at: Int, color: BlockColor)] = []
        for _ in 0..<3 {
            let dense = filled.nonzeroBitCount >= 34
            var options = Self.shapes.indices.filter { shape in
                Self.translations[shape].contains { filled & $0.mask == 0 }
            }
            guard !options.isEmpty else { return [] }
            let varied = options.filter { shape in
                !picks.contains { $0.shape == shape } &&
                    !(dense && Self.shapes[shape].count > 5) &&
                    !(score < 200 && Self.shapes[shape].count > 6)
            }
            if !varied.isEmpty { options = varied }
            if !dense && options.count > 3 { options.removeAll { $0 == 0 } }
            let shape = options[draw(options.count)]
            let legal = Self.translations[shape].filter { filled & $0.mask == 0 }
            let move = legal[draw(legal.count)]
            filled = Self.settle(filled | move.mask)
            picks.append((shape, move.at, palette[draw(palette.count)]))
        }
        var order = [0,1,2]
        for i in [2,1] { order.swapAt(i, draw(i+1)) }
        for (n, pick) in picks.enumerated() {
            rack[order[n]] = Piece(cells: Self.shapes[pick.shape], color: pick.color)
        }
        return picks.indices.map { (order[$0], picks[$0].at) }
    }

    // Fractional top-left cell. Search only the nearest neighbours and never
    // pull a piece from the tray or across an occupied cell into another slot.
    func snap(_ slot: Int, x: Double, y: Double) -> Int? {
        guard (-1...8).contains(x), (-1...8).contains(y) else { return nil }
        var nearest: Int?
        var radiusSquared = 0.85 * 0.85
        for row in Int(y.rounded(.down))...Int(y.rounded(.up)) where (0..<8).contains(row) {
            for col in Int(x.rounded(.down))...Int(x.rounded(.up)) where (0..<8).contains(col) {
                let dx = Double(col) - x
                let dy = Double(row) - y
                let distance = dx * dx + dy * dy
                let origin = row * 8 + col
                if distance < radiusSquared && targets(slot, at: origin) != nil {
                    nearest = origin
                    radiusSquared = distance
                }
            }
        }
        return nearest
    }

    struct Placement {
        let cells: [Int]
        let rows: [Int]
        let columns: [Int]
        var lines: Int { rows.count + columns.count }
        func clears(_ index: Int) -> Bool {
            rows.contains(index / 8) || columns.contains(index % 8)
        }
    }

    // The ghost and the committed move use the same line detection.
    func preview(_ slot: Int, at origin: Int) -> Placement? {
        guard let cells = targets(slot, at: origin) else { return nil }
        func occupied(_ i: Int) -> Bool { board[i] != nil || cells.contains(i) }
        let rows = (0..<8).filter { y in (0..<8).allSatisfy { occupied(y * 8 + $0) } }
        let columns = (0..<8).filter { x in (0..<8).allSatisfy { occupied($0 * 8 + x) } }
        return Placement(cells: cells, rows: rows, columns: columns)
    }

    @discardableResult
    mutating func place(_ slot: Int, at origin: Int) -> Int? {
        guard let move = preview(slot, at: origin), let piece = rack[slot] else { return nil }
        let cells = move.cells
        let lines = move.lines
        for i in cells { board[i] = piece.color }
        rack[slot] = nil
        if lines > 0 {
            for i in board.indices where move.clears(i) { board[i] = nil }
        }
        combo = lines > 0 ? min(8, combo + 1) : 0
        score = min(1_000_000_000, score + cells.count + 10 * lines * (lines + combo - 1))
        if rack.allSatisfy({ $0 == nil }) { deal() }
        return lines
    }
}
