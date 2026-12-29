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
        guard let data, data.count < 8192, let value = try? JSONDecoder().decode(Self.self, from: data),
              value.board.count == 64, value.rack.count == 3, value.rack.contains(where: { $0 != nil }),
              value.rack.compactMap({ $0 }).allSatisfy({ shapes.contains($0.cells) }),
              (0...1_000_000_000).contains(value.score), (0...8).contains(value.combo) else { return nil }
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
        if rack.allSatisfy({ $0 == nil }) {
            let palette: [BlockColor] = [.mint, .coral, .violet, .honey, .blue, .orange]
            for index in 0..<3 {
                let shape = Self.shapes[draw(Self.shapes.count)]
                let color = palette[draw(palette.count)]
                rack[index] = Piece(cells: shape, color: color)
            }
            // A fresh tray always offers a move. Remaining pieces still require planning.
            if over { rack[0] = Piece(cells: [0], color: .honey) }
        }
        return lines
    }
}
