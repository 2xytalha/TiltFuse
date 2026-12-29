import Foundation

enum FitChecks {
    static func run() {
        var game = BlockFit(seed: 42)
        let first = game
        precondition(first.snap(0, x: -0.35, y: 0.1) == 0)
        precondition(first.snap(0, x: 6.6, y: 6) == 54)
        precondition(first.snap(2, x: 6.1, y: 4) == nil)
        precondition(first.snap(2, x: 0, y: .infinity) == nil)
        precondition(first.snap(0, x: 2, y: 8.5) == nil)
        precondition(game.place(2, at: 6) == nil && game.place(0, at: -1) == nil && game == first)
        precondition(game.place(0, at: 0) == 0 && game.place(0, at: 6) == nil)
        precondition(game.place(1, at: 0) == nil && game.place(1, at: 2) == 0)
        precondition(game.place(2, at: 4) == 0 && game.score == 10 && !game.over)
        let data = try! JSONEncoder().encode(game)
        precondition(BlockFit.restore(data) == game && BlockFit.restore(Data()) == nil)
        var cells = [BlockColor?](repeating: nil, count: 64)
        for i in 3..<8 { cells[i] = .blue }
        for i in 1..<8 { cells[i*8] = .honey }
        var cross = BlockFit(seed: 1, board: cells)
        let projection = cross.preview(2, at: 0)!
        precondition(projection.rows == [0] && projection.columns == [0])
        precondition((0..<64).filter { projection.clears($0) }.count == 15 && cross.board == cells)
        precondition(cross.snap(2, x: 0.55, y: 0) == 0)
        precondition(cross.place(2, at: 0) == 2 && cross.score == 43 && cross.board.allSatisfy { $0 == nil })
        var stuck = [BlockColor?](repeating: .mint, count: 64)
        for n in 0..<8 { stuck[n*9] = nil }
        precondition(BlockFit(seed: 1, board: stuck).over)
        for seed in 1...40 {
            var round = BlockFit(seed: UInt64(seed))
            for _ in 0..<120 {
                if round.over { break }
                let before = round.score
                outer: for i in 0..<3 {
                    for n in 0..<64 {
                        if let hint = round.preview(i, at: n) {
                            precondition(round.snap(i, x: Double(n%8), y: Double(n/8)) == n)
                            precondition(round.place(i, at: n) == hint.lines)
                            precondition(round.board.indices.allSatisfy { !hint.clears($0) || round.board[$0] == nil })
                            break outer
                        }
                    }
                }
                precondition(round.score > before && round.board.count == 64)
            }
        }
        print("PASS Block Fit collision, intersection, replay, refills and terminal states")
    }
}
