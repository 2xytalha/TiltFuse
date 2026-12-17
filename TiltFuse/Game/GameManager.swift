import SwiftUI

@MainActor
final class GameManager: ObservableObject {
    @Published private(set) var preview = BlockPreview(color: .mint)

    func consumePreview(next: BlockColor) -> BlockColor {
        preview.consume(next: next)
    }

    @Published private(set) var seconds = 0
    static func timeText(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    var durationText: String { Self.timeText(seconds) }
    var factor: ScoreFactor { ScoreFactor(level: difficulty.level, chain: multiplier) }
    var lastFactor: ScoreFactor { scoring.lastFactor }

    @Published private(set) var score: Int64 = 0
    @Published private(set) var multiplier = 1
    @Published private(set) var bestCombo = 1
    @Published private(set) var difficulty = DifficultyProfile.initial
    @Published private(set) var lives = RoundLives.maximum
    @Published private(set) var isGameOver = false
    @Published private(set) var highScore = Int64(UserDefaults.standard.integer(forKey: "tiltfuse.highScore"))
    @Published private(set) var damageSerial = 0
    private var health = RoundLives()
    private var scoring = RoundScoring()
    let haptics = HapticController()
    let audio = AudioManager()
    let tilt = TiltController()

    func reset() {
        preview = BlockPreview(color: DifficultyProfile.initial.palette.randomElement() ?? .mint)
        seconds = 0
        haptics.stopPlayers()
        audio.stopEffects()
        scoring = RoundScoring()
        health = RoundLives()
        lives = health.remaining
        isGameOver = false
        publish()
    }

    func damage() {
        guard health.lose() else { return }
        lives = health.remaining
        damageSerial += 1
        haptics.damage()
        isGameOver = health.isGameOver
    }

    @discardableResult
    func resolve(sizes: [Int], cleared: Int, at time: Double) -> Int64 {
        guard !isGameOver else { return 0 }
        let points = scoring.resolve(sizes: sizes, cleared: cleared, at: time, difficulty: difficulty)
        publish()
        return points
    }

    func playMatchFeedback(sizes: [Int]) -> Int {
        let largestCluster = sizes.max() ?? 3
        let level = JuiceTuning.popLevel(blockCount: largestCluster, multiplier: multiplier)
        audio.pop(reward: MatchReward(sizes: sizes, multiplier: multiplier))
        haptics.pop(level: level)
        return level
    }

    func tick(at time: Double, elapsed: Double) {
        if seconds != Int(elapsed) { seconds = Int(elapsed) }
        scoring.expire(at: time)
        publish()
    }

    private func publish() {
        let progress = DifficultyProfile.at(elapsed: Double(seconds))
        if difficulty != progress {
            if difficulty.stage != progress.stage {
                scoring.resetChain()
                audio.setStage(progress.stage)
            }
            difficulty = progress
        }
        if score != scoring.score { score = scoring.score }
        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: "tiltfuse.highScore")
        }
        if multiplier != scoring.multiplier { multiplier = scoring.multiplier }
        if bestCombo != scoring.bestCombo { bestCombo = scoring.bestCombo }
    }
}
