import SwiftUI

@MainActor
final class GameManager: ObservableObject {
    @Published private(set) var score: Int64 = 0
    @Published private(set) var multiplier = 1
    @Published private(set) var bestCombo = 1
    private var scoring = RoundScoring()
    let haptics = HapticController()

    func reset() {
        haptics.stopPlayers()
        scoring = RoundScoring()
        publish()
    }

    @discardableResult
    func resolve(sizes: [Int], at time: Double) -> Int64 {
        let points = scoring.resolve(sizes: sizes, at: time)
        publish()
        return points
    }

    func tick(at time: Double) {
        scoring.expire(at: time)
        publish()
    }

    private func publish() {
        if score != scoring.score { score = scoring.score }
        if multiplier != scoring.multiplier { multiplier = scoring.multiplier }
        if bestCombo != scoring.bestCombo { bestCombo = scoring.bestCombo }
    }
}
