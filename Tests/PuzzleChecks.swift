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
        ]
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
            for move in solution { game.drop(move) }
            precondition(game.won && game.queue.isEmpty)
            wallet.solvePuzzle(i)
            wallet.solvePuzzle(i)
            let data = try! JSONEncoder().encode(wallet)
            let copy = try! JSONDecoder().decode(CollectionProgress.self, from: data)
            wallet.merge(copy)
            precondition(wallet.stars == i + 1 && wallet == copy)
        }
        var failed = Puzzle.levels[0]
        failed.drop(1)
        precondition(failed.finished && !failed.won)
        print("PASS puzzle solutions, retries, migration and receipt union")
    }
}
