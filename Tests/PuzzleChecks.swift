import Foundation

enum PuzzleChecks {
    static func run() {
        let solutions = [
            [2],
            [2],
            [0],
            [0, 2],
            [2, 2],
            [0, 1],
            [3, 2, 0],
            [3, 0, 0],
            [1, 0, 2],
            [1, 0, 2, 2],
            [2, 2, 0, 2],
            [1, 1, 0, 3],
            [2, 0, 1, 1, 0],
            [2, 3, 0, 2, 3],
            [3, 1, 1, 1, 0],
            [0, 3, 2, 0, 1, 3],
            [3, 0, 1, 1, 1, 2],
            [0, 0, 1, 0, 0, 1],
            [0, 1, 0, 2],
            [1, 1, 0, 2, 3],
            [0, 2, 0, 2, 1],
            [0, 1, 0, 2, 2, 0],
            [0, 1, 3, 2, 2, 3],
            [2, 0, 3],
            [0, 3, 3, 1, 2],
            [3, 4, 0, 0, 0],
            [2, 3, 0, 0],
            [1, 2, 2, 1, 2, 3],
            [2, 0, 3, 0, 3, 4],
            [0, 2, 2, 3],
            [3, 3, 0, 1, 3],
            [2, 2, 0, 3, 0, 1],
            [3, 3, 2, 0, 0, 1],
            [1, 3, 3, 0, 0, 0, 2],
            [0, 1, 2, 1],
            [0, 1, 0, 0, 0, 3],
            [0, 3, 2, 1, 1, 3],
            [3, 0, 1, 2, 3],
            [2, 1, 1, 2, 2, 0, 3],
            [0, 1, 0, 0, 1, 4, 0],
            [3, 1, 1, 0],
            [0, 1, 2, 1, 0, 1, 2],
            [1, 4, 3, 0, 4, 0],
            [0, 3, 4, 0, 1, 1],
            [1, 1, 1, 0, 1, 0, 0, 3],
            [1, 1, 0, 2, 2],
            [2, 1, 3, 1, 3, 2, 0],
            [3, 0, 1, 2, 1, 2],
            [1, 1, 1, 0, 2],
            [1, 2, 0, 0, 1, 3, 3],
            [3, 3, 2, 3, 3, 4, 3],
            [1, 0, 1, 2, 3],
            [1, 0, 3, 0, 1, 1, 2],
            [0, 1, 1, 3, 0, 3, 2, 3],
            [0, 1, 3, 4, 1, 1, 3],
            [2, 3, 2, 3, 3, 4, 4],
            [1, 2, 2, 1, 0],
            [1, 2, 0, 3, 1, 0, 2, 2],
            [0, 3, 1, 1, 2, 3, 2],
            [1, 0, 3, 1, 0, 0, 0],
        ]
        precondition(Puzzle.levels.count == 60 && !Puzzle.isHard(-1) && !Puzzle.isHard(60))
        for i in Puzzle.levels.indices where Puzzle.isHard(i) {
            precondition(!Puzzle.isHard(i-1) && !Puzzle.isHard(i+1))
            if i >= 18 && i+1 < Puzzle.levels.count {
                precondition(Puzzle.levels[i+1].queue.count < Puzzle.levels[i].queue.count)
            }
        }
        precondition(solutions.count == Puzzle.levels.count)
        var wallet = CollectionProgress(date: .now)
        let legacy = Data(#"{"day":20261221,"stars":0,"selected":"classic","counters":[]}"#.utf8)
        wallet = try! JSONDecoder().decode(CollectionProgress.self, from: legacy)
        wallet.solvePuzzle(1)
        precondition(wallet.stars == 0)
        for (i, solution) in solutions.enumerated() {
            var game = Puzzle.levels[i]
            game.drop(-1)
            precondition(game == Puzzle.levels[i])
            for move in solution {
                var shadow = game.columns
                shadow[move].append(game.queue[0])
                var count = 0
                let waves = game.drop(move) { wave in
                    count += 1
                    precondition(wave.removed.count >= 3)
                    for x in shadow.indices {
                        shadow[x] = shadow[x].enumerated().compactMap { y, color in
                            wave.removed.contains(.init(lane: x, row: y)) ? nil : color
                        }
                    }
                    precondition(shadow == wave.remaining)
                }
                precondition(waves == count && shadow == game.columns)
                if i == 0 { precondition(waves == 2) }
            }
            precondition(game.won && game.queue.isEmpty)
            wallet.solvePuzzle(i)
            wallet.solvePuzzle(i)
            let data = try! JSONEncoder().encode(wallet)
            let copy = try! JSONDecoder().decode(CollectionProgress.self, from: data)
            wallet.merge(copy)
            if i == 17 { wallet = copy; precondition(wallet.solvedPuzzles == Set(0..<18)) }
            precondition(wallet.stars == i + 1 && wallet == copy)
        }
        var failed = Puzzle.levels[0]
        failed.drop(1)
        precondition(failed.finished && !failed.won)
        print("PASS puzzle solutions, retries, migration and receipt union")
    }
}
