import Foundation

enum MergeChecks {
    static func run() {
        let zero = Array(repeating: 0, count: 12)
        var four = NumberMerge(seed: 7, board: [2,2,2,2] + zero)
        let turn = four.move(.left)!
        precondition(turn.gain == 8 && turn.merged == [0,1] && four.score == 8)
        precondition(four.board[0] == 4 && four.board[1] == 4)
        precondition(turn.travel == [
            .init(from: 0, to: 0, value: 2), .init(from: 1, to: 0, value: 2),
            .init(from: 2, to: 1, value: 2), .init(from: 3, to: 1, value: 2)])
        var once = NumberMerge(seed: 7, board: [2,2,4,0] + zero)
        let single = once.move(.left)!
        precondition(single.gain == 4 && once.board[0] == 4 && once.board[1] == 4)
        var reverse = NumberMerge(seed: 7, board: [2,2,2,0] + zero)
        precondition(reverse.move(.right)?.merged == [3] && reverse.board[2] == 2 && reverse.board[3] == 4)
        let vertical = [2,0,0,0, 0,0,0,0, 2,0,0,0, 4,0,0,0]
        var up = NumberMerge(seed: 7, board: vertical)
        var down = up
        precondition(up.move(.up)?.merged == [0] && up.board[0] == 4 && up.board[4] == 4)
        precondition(down.move(.down)?.merged == [8] && down.board[8] == 4 && down.board[12] == 4)
        var fixed = NumberMerge(seed: 7, board: [2,4,0,0] + zero)
        let before = fixed
        precondition(fixed.move(.left) == nil && fixed == before)
        var goal = NumberMerge(seed: 7, board: [1024,1024,0,0] + zero)
        precondition(goal.move(.left)?.reachedGoal == true && goal.highest == 2048 && !goal.over)
        precondition(goal.move(.right)?.reachedGoal == false)
        let checker = [2,4,2,4, 4,2,4,2, 2,4,2,4, 4,2,4,2]
        var exhausted = NumberMerge(seed: 7, board: checker)
        precondition(exhausted.over)
        for direction in NumberMerge.Direction.allCases { precondition(exhausted.move(direction) == nil) }
        var almost = checker
        almost[1] = 2
        precondition(!NumberMerge(seed: 7, board: almost).over)
        precondition(NumberMerge.restore(Data("{}".utf8)) == nil)
        precondition(NumberMerge.restore(Data("{\"board\":[3],\"score\":0,\"seed\":7}".utf8)) == nil)
        for seed in 1...64 {
            var session = NumberMerge(seed: UInt64(seed))
            precondition(session.board.filter { $0 > 0 }.count == 2)
            for step in 0..<180 {
                let encoded = try! JSONEncoder().encode(session)
                var restored = NumberMerge.restore(encoded)!
                let prior = session
                let direction = NumberMerge.Direction.allCases[(seed + step) % 4]
                let played = session.move(direction)
                precondition(restored.move(direction) == played && restored == session)
                if let played {
                    precondition(session.score == prior.score + played.gain && played.spawned >= 0)
                    let spawn = session.board[played.spawned]
                    precondition(spawn == 2 || spawn == 4)
                    precondition(session.board.reduce(0, +) == prior.board.reduce(0, +) + spawn)
                    precondition(session.board.filter { $0 > 0 }.count ==
                                 prior.board.filter { $0 > 0 }.count + 1 - played.merged.count)
                } else { precondition(session == prior) }
            }
        }
        print("PASS 2048 direction, single merges, scoring, goal, game over and deterministic continuation")
    }
}
