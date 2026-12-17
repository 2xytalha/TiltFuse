import SwiftUI

@MainActor
final class GameManager: ObservableObject {
    @Published private(set) var score: Int64 = 0
    @Published private(set) var multiplier = 1
    @Published private(set) var bestCombo = 1
    @Published private(set) var difficulty = DifficultyProfile.initial
    private var scoring = RoundScoring()
    let haptics = HapticController()
    let audio = GlassAudioController()
    let tilt = TiltController()

    func reset() {
        haptics.stopPlayers()
        audio.stopPlayers()
        scoring = RoundScoring()
        publish(at: 0)
    }

    @discardableResult
    func resolve(sizes: [Int], at time: Double) -> Int64 {
        let points = scoring.resolve(sizes: sizes, at: time)
        publish(at: time)
        return points
    }

    func tick(at time: Double) {
        scoring.expire(at: time)
        publish(at: time)
    }

    private func publish(at time: Double) {
        let progress = DifficultyProfile.at(score: scoring.score, elapsed: time)
        if difficulty != progress { difficulty = progress }
        if score != scoring.score { score = scoring.score }
        if multiplier != scoring.multiplier { multiplier = scoring.multiplier }
        if bestCombo != scoring.bestCombo { bestCombo = scoring.bestCombo }
    }
}
