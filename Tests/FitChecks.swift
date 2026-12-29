import Foundation

enum FitChecks {
    private static func checkDeal() {
        // IMG_7912. Two big Ls and a corner, exactly seven legal moves, all losing.
        let rows = [".#..#...",".#..####",".##.###.",".##..#..",".##.#...",".##.##..",".##.##..","..#.##.."]
        let board: [BlockColor?] = rows.joined().map { $0 == "#" ? .mint : nil }
        let base = BlockFit(seed: 481, board: board)
        var fields = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(base)) as! [String: Any]
        fields["score"] = 481
        fields["rack"] = [13,13,9].map { ["cells": BlockFit.shapes[$0], "color": Int(BlockColor.orange.rawValue)] as [String: Any] }
        let data = try! JSONSerialization.data(withJSONObject: fields)
        let original = try! JSONDecoder().decode(BlockFit.self, from: data)
        precondition(!original.over && !original.canFinishTray)
        let valid = (0..<64).filter { original.targets(2, at: $0) != nil }
        precondition(valid == [2,22,29,30,38,46,54])
        for at in valid {
            var partial = original
            precondition(partial.place(2, at: at) == 0 && partial.over)
            precondition(BlockFit.restore(try! JSONEncoder().encode(partial)) == partial)
        }
        let fixed = BlockFit.restore(data)!
        precondition(fixed.board == board && fixed.score == 481 && fixed.canFinishTray)
        precondition(BlockFit.restore(data) == fixed && BlockFit.restore(try! JSONEncoder().encode(fixed)) == fixed)

        var random: UInt64 = 98293
        var orderMatters = 0
        for seed in 1...3000 {
            var cells = [BlockColor?](repeating: nil, count: 64)
            for i in cells.indices where i % 9 != 0 {
                random = random &* 6364136223846793005 &+ 1
                if Int((random >> 32) % 100) < seed % 101 { cells[i] = .mint }
            }
            var g = BlockFit(seed: UInt64(seed), board: cells)
            var same = g
            let proof = g.deal()
            same.deal()
            precondition(g == same && proof.count == 3 && g.board == cells && g.score == 0)
            if g.rack.indices.contains(where: { index in
                !g.board.indices.contains { g.targets(index, at: $0) != nil }
            }) { orderMatters += 1 }
            for move in proof { precondition(g.place(move.slot, at: move.at) != nil) }
            precondition(!g.over)
        }
        precondition(orderMatters > 0)
        print("PASS 481-point legacy trap and 3000 reproducible, playable hands")
    }

    static func run() {
        checkDeal()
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
