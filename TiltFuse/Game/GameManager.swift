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

    @Published private(set) var mode = GameMode.endless
    @Published private(set) var blitz = BlitzRound()
    @Published private(set) var dangerSeconds: Int?
    @Published private(set) var timeLeft = BlitzRound.duration
    var durationText: String { Self.timeText(mode == .blitz ? timeLeft : seconds) }

    static func record(for mode: GameMode) -> Int64 {
        Int64(UserDefaults.standard.integer(forKey: mode.recordKey))
    }

    var factor: ScoreFactor { ScoreFactor(level: difficulty.level, chain: multiplier) }
    var lastFactor: ScoreFactor { scoring.lastFactor }

    @Published private(set) var score: Int64 = 0
    @Published private(set) var multiplier = 1
    @Published private(set) var bestCombo = 1
    @Published private(set) var difficulty = DifficultyProfile.initial
    @Published private(set) var lives = RoundLives.maximum
    @Published private(set) var isGameOver = false
    @Published private(set) var highScore = GameManager.record(for: .endless)
    @Published private(set) var damageSerial = 0
    private var health = RoundLives()
    private var scoring = RoundScoring()
    private var cueSignals = RoundCueSignals()
    let haptics = HapticController()
    let audio = AudioManager()
    let tilt = TiltController()

    func reset(mode: GameMode) {
        self.mode = mode
        highScore = Self.record(for: mode)
        blitz = BlitzRound()
        timeLeft = BlitzRound.duration
        dangerSeconds = nil
        preview = BlockPreview(color: mode.profile(at: 0).palette.randomElement() ?? .mint)
        seconds = 0
        haptics.stopPlayers()
        audio.resetRound()
        cueSignals = RoundCueSignals()
        scoring = RoundScoring(mode: mode)
        health = RoundLives()
        lives = health.remaining
        isGameOver = false
        publish()
    }

    func expireBlitz(at elapsed: Double) -> Bool {
        guard mode == .blitz, elapsed >= blitz.deadline else { return false }
        seconds = Int(blitz.deadline)
        timeLeft = 0
        dangerSeconds = nil
        finishRound()
        return true
    }

    func updateOverflow(_ countdown: Int?) {
        guard mode == .blitz, !isGameOver, dangerSeconds != countdown else { return }
        dangerSeconds = countdown
        if countdown == 0 {
            haptics.damage()
            finishRound()
        }
    }

    func damage() {
        guard mode == .endless, health.lose() else { return }
        lives = health.remaining
        damageSerial += 1
        haptics.damage()
        audio.cue(.damage)
        if health.isGameOver { finishRound() }
    }

    private func finishRound() {
        guard !isGameOver else { return }
        audio.finishRound()
        isGameOver = true
    }

    @discardableResult
    func resolve(sizes: [Int], cleared: Int, at time: Double, elapsed: Double) -> Int64 {
        guard !isGameOver, !expireBlitz(at: elapsed) else { return 0 }
        let points = scoring.resolve(sizes: sizes, cleared: cleared, at: time, difficulty: difficulty)
        if mode == .blitz, points > 0 {
            let previous = blitz
            blitz.recordResolution(multiplier: scoring.multiplier, elapsed: elapsed)
            if RoundCueSignals.feverCompleted(from: previous, to: blitz) { audio.cue(.fever) }
            updateTimeLeft(at: elapsed)
        }
        publish()
        return points
    }

    func playMatchFeedback(sizes: [Int]) -> Int {
        let largestCluster = sizes.max() ?? 3
        let level = JuiceTuning.popLevel(blockCount: largestCluster, multiplier: multiplier)
        audio.pop(reward: MatchReward(sizes: sizes, multiplier: multiplier))
        if sizes.contains(4) { audio.cue(.crossBlast) }
        haptics.pop(level: level)
        return level
    }

    func tick(at time: Double, elapsed: Double) {
        if seconds != Int(elapsed) { seconds = Int(elapsed) }
        updateTimeLeft(at: elapsed)
        scoring.expire(at: time)
        publish()
    }

    private func updateTimeLeft(at elapsed: Double) {
        guard mode == .blitz else { return }
        let remaining = blitz.remaining(at: elapsed)
        if timeLeft != remaining {
            if let cue = cueSignals.countdown(from: timeLeft, to: remaining) { audio.cue(cue) }
            timeLeft = remaining
        }
    }

    private func publish() {
        let progress = mode.profile(at: Double(seconds))
        if difficulty != progress {
            let cue = RoundCueSignals.progression(from: difficulty, to: progress, mode: mode)
            if difficulty.stage != progress.stage {
                scoring.resetChain()
                audio.setStage(progress.stage)
            }
            difficulty = progress
            if let cue { audio.cue(cue) }
        }
        if score != scoring.score { score = scoring.score }
        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: mode.recordKey)
            if let cue = cueSignals.record(beaten: true) { audio.cue(cue) }
        }
        if multiplier != scoring.multiplier { multiplier = scoring.multiplier }
        if bestCombo != scoring.bestCombo { bestCombo = scoring.bestCombo }
    }
}
