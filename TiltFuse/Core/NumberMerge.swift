import Foundation

/// Independent, local number-merging game. Zero denotes an empty cell, in row-major order.
struct NumberMerge: Codable, Equatable, Sendable {
    enum Direction: String, CaseIterable, Sendable { case left, right, up, down }
    struct Travel: Equatable, Sendable {
        let from: Int
        let to: Int
        let value: Int
    }
    struct Turn: Equatable, Sendable {
        let travel: [Travel]
        let merged: [Int]
        let spawned: Int
        let gain: Int
        let reachedGoal: Bool
    }

    static let saveKey = "droprush.merge.round.v1"
    static let bestKey = "droprush.merge.best.v1"
    static let goal = 2048
    static let maxTile = 1 << 50
    private(set) var board: [Int]
    private(set) var score: Int
    private var seed: UInt64

    init(seed: UInt64, board: [Int]? = nil, score: Int = 0) {
        self.seed = seed
        self.score = max(0, score)
        self.board = board ?? Array(repeating: 0, count: 16)
        if !Self.valid(self.board) || self.board.allSatisfy({ $0 == 0 }) {
            self.board = Array(repeating: 0, count: 16)
            self.score = 0
            _ = spawn()
            _ = spawn()
        }
    }

    private static func valid(_ board: [Int]) -> Bool {
        board.count == 16 && board.allSatisfy {
            $0 == 0 || (2...maxTile).contains($0) && $0.nonzeroBitCount == 1
        }
    }

    static func restore(_ data: Data?) -> Self? {
        guard let data, data.count < 4096,
              let value = try? JSONDecoder().decode(Self.self, from: data),
              valid(value.board), value.board.contains(where: { $0 > 0 }), value.score >= 0 else { return nil }
        return value
    }

    var highest: Int { board.max() ?? 0 }
    var over: Bool { Direction.allCases.allSatisfy { plan($0).board == board } }

    private func indices(_ direction: Direction, _ line: Int) -> [Int] {
        (0..<4).map { position in
            switch direction {
            case .left: line * 4 + position
            case .right: line * 4 + 3 - position
            case .up: position * 4 + line
            case .down: (3 - position) * 4 + line
            }
        }
    }

    private func plan(_ direction: Direction) -> (board: [Int], travel: [Travel], merged: [Int], gain: Int) {
        var output = Array(repeating: 0, count: 16)
        var travel: [Travel] = []
        var merged: [Int] = []
        var gain = 0
        for line in 0..<4 {
            let positions = indices(direction, line)
            let occupied = positions.filter { board[$0] != 0 }
            var read = 0
            var write = 0
            while read < occupied.count {
                let source = occupied[read]
                let target = positions[write]
                let value = board[source]
                travel.append(Travel(from: source, to: target, value: value))
                read += 1
                if read < occupied.count && board[occupied[read]] == value && value < Self.maxTile {
                    travel.append(Travel(from: occupied[read], to: target, value: value))
                    read += 1
                    output[target] = value * 2
                    merged.append(target)
                    gain += value * 2
                } else {
                    output[target] = value
                }
                write += 1
            }
        }
        return (output, travel, merged, gain)
    }

    @discardableResult mutating func move(_ direction: Direction) -> Turn? {
        let result = plan(direction)
        guard result.board != board else { return nil }
        let previous = highest
        board = result.board
        score += min(Int.max - score, result.gain)
        let spawned = spawn()
        return Turn(travel: result.travel, merged: result.merged, spawned: spawned,
                    gain: result.gain, reachedGoal: previous < Self.goal && highest >= Self.goal)
    }

    private mutating func draw(_ count: Int) -> Int {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return Int((seed >> 32) % UInt64(count))
    }

    private mutating func spawn() -> Int {
        let empty = board.indices.filter { board[$0] == 0 }
        guard !empty.isEmpty else { return -1 }
        let index = empty[draw(empty.count)]
        board[index] = draw(10) == 0 ? 4 : 2
        return index
    }
}
