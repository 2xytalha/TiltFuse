import SwiftUI

@MainActor
final class GameManager: ObservableObject {
    @Published private var standardPreview = BlockPreview(color: .mint)
    @Published private(set) var daily: DailyRound?
    @Published private(set) var finalSeconds: Int?
    private(set) var dailyResult: DailyResult?
    private(set) var dailyRecordBeaten = false

    var nextColor: BlockColor? {
        if let daily { return daily.preview }
        return standardPreview.color
    }

    func consumePreview(next: BlockColor) -> BlockColor {
        standardPreview.consume(next: next)
    }

    func acceptDailyDrop(at time: Double) -> BlockColor? {
        guard !isGameOver, var round = daily,
              let color = round.acceptDrop(at: time) else { return nil }
        daily = round
        let remaining = round.secondsLeft(at: time)
        if finalSeconds != remaining { finalSeconds = remaining }
        return color
    }

    @Published private(set) var seconds = 0
    static func timeText(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    @Published private(set) var mode = GameMode.endless
    @Published private(set) var blitz = BlitzRound()
    @Published private(set) var dangerSeconds: Int?
    @Published private(set) var timeLeft = BlitzRound.duration
    @Published private(set) var timeBonusSerial = 0
    var durationText: String { Self.timeText(mode.timed ? timeLeft : seconds) }
    private(set) var weekly: WeeklyChallenge?
    var palette: [BlockColor] { weekly?.event.palette ?? difficulty.palette }
    private var careerRound = CareerRound()

    private var record = ModeRecord(.endless)
    private(set) var recordAtStart: Int64 = 0
    private var legacyTiming = false
    private(set) var roundStars = 0
    private(set) var missionCompleted = false
    var canCollectStar: Bool { mode == .endless && !legacyTiming && collection.progress.canCollectStar }
    func collectStar() {
        if canCollectStar, let reward = collection.collectStar() {
            roundStars += reward.stars
            audio.reward(reward)
        }
    }

    private func grant(_ reward: CollectionReward) {
        missionCompleted = true
        roundStars += reward.stars
        audio.reward(reward)
    }

    // A first score sets a baseline. A real improvement or an earned reward can
    // introduce reminders. Abandoning a round never triggers the prompt.
    var reminderMilestone: Bool {
        missionCompleted || roundStars > 0 || (recordAtStart > 0 && newRecord) ||
            dailyResult?.outcome == .complete
    }

    var recordFraction: Double {
        guard mode != .daily, recordAtStart > 0 else { return 0 }
        return min(1, Double(score) / Double(recordAtStart))
    }
    var newRecord: Bool { score > recordAtStart && score > 0 && score >= highScore }

    var factor: ScoreFactor { ScoreFactor(level: difficulty.level, chain: multiplier) }
    var lastScoreBoost: Int64 { scoring.lastScoreBoost }

    func lastMatchPoints(for size: Int) -> Int64 {
        scoring.lastMatchPoints(for: size)
    }

    @Published private(set) var score: Int64 = 0
    @Published private(set) var multiplier = 1
    @Published private(set) var bestCombo = 1
    @Published private(set) var difficulty = DifficultyProfile.initial
    @Published private(set) var lives = RoundLives.maximum
    @Published private(set) var isGameOver = false
    @Published private(set) var highScore = ModeRecord(.endless).best()
    @Published private(set) var damageSerial = 0
    private var health = RoundLives()
    private var scoring = RoundScoring()
    private var cueSignals = RoundCueSignals()
    let haptics = HapticController()
    let audio = AudioManager()
    let tilt = TiltController()
    let gameCenter = GameCenterService()
    let collection = CollectionStore()
    let career = CareerStore()
    let cloud = ProgressCloud()

    func reset(mode: GameMode) {
        legacyTiming = false
        roundStars = 0
        missionCompleted = false
        self.mode = mode
        careerRound = career.begin(mode: mode)
        let now = Date.now
        weekly = mode == .weekly ? WeeklyChallenge(date: now) : nil
        daily = mode == .daily ? DailyRound(challenge: DailyChallenge(date: now)) : nil
        dailyResult = nil
        dailyRecordBeaten = false
        finalSeconds = nil
        record = ModeRecord(mode, on: daily?.challenge, week: weekly)
        highScore = record.best()
        recordAtStart = highScore
        blitz = BlitzRound()
        timeLeft = BlitzRound.duration
        timeBonusSerial = 0
        dangerSeconds = nil
        if mode != .daily {
            let initial = weekly?.event.palette ?? mode.profile(at: 0).palette
            standardPreview = BlockPreview(color: initial.randomElement() ?? .mint)
        }
        seconds = 0
        haptics.stopPlayers()
        audio.resetRound()
        audio.setStage(.opening)
        cueSignals = RoundCueSignals()
        scoring = RoundScoring(mode: mode, event: weekly?.scoringEvent)
        health = RoundLives()
        lives = health.remaining
        isGameOver = false
        publish(updateDifficulty: true)
    }

    func endlessProgress() -> EndlessProgress? {
        guard mode == .endless, !isGameOver else { return nil }
        return EndlessProgress(scoring: scoring, health: health,
                               preview: standardPreview.color, recordAtStart: recordAtStart, cues: cueSignals,
                               accelerated: !legacyTiming, earnedStars: roundStars, career: careerRound)
    }

    func restoreEndless(_ save: EndlessSave) {
        reset(mode: .endless)
        let progress = save.progress
        careerRound = progress.career ?? careerRound
        legacyTiming = progress.legacyTiming
        roundStars = max(0, progress.earnedStars ?? 0)
        scoring = progress.scoring
        health = progress.health
        lives = health.remaining
        standardPreview = BlockPreview(color: progress.preview)
        recordAtStart = progress.recordAtStart
        cueSignals = progress.cues
        seconds = Int(save.clock.elapsed)
        difficulty = .at(elapsed: save.clock.elapsed, legacy: legacyTiming)
        score = scoring.score
        multiplier = scoring.multiplier
        bestCombo = scoring.bestCombo
        _ = record.submit(score)
        highScore = record.best()
        audio.resetRound(playStart: false)
        audio.setStage(difficulty.stage)
    }

    func expireTimedRound(at elapsed: Double) -> Bool {
        guard mode.timed, !isGameOver, elapsed >= blitz.deadline else { return false }
        seconds = Int(blitz.deadline)
        timeLeft = 0
        dangerSeconds = nil
        finishRound()
        return true
    }

    /// Called after pending matches and rescue input, before any new spawn.
    func updateOverflow(_ sample: Int?, at time: Double) {
        guard mode.usesOverflow, !isGameOver else { return }
        let countdown = weekly?.event.immediateOverflow == true && sample != nil ? 0 : sample
        if dangerSeconds != countdown { dangerSeconds = countdown }
        if let daily {
            let remaining = daily.secondsLeft(at: time)
            if finalSeconds != remaining { finalSeconds = remaining }
            guard let outcome = daily.outcome(at: time, overflow: countdown == 0) else { return }
            if outcome == .overflow { haptics.damage() }
            dailyResult = DailyResult(challenge: daily.challenge, score: score, bestCombo: bestCombo,
                                      drops: daily.drops, outcome: outcome)
            // A restart/abandoned run must not displace a finished daily score.
            if record.submit(score) {
                dailyRecordBeaten = true
                highScore = score
            }
            finishRound()
        } else if countdown == 0 {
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
        if mode == .endless { EndlessSaveStore.device?.clear() }
        if mode == .weekly, record.submit(score) { highScore = score }
        if dailyResult?.outcome == .complete {
            audio.finishRound(cue: .dailyComplete, record: dailyRecordBeaten)
        } else if newRecord || dailyRecordBeaten {
            audio.finishRound(cue: .newRecord)
        } else {
            audio.finishRound()
        }
        isGameOver = true
        if score > 0, let reward = collection.record(.finished) { grant(reward) }
        let now = Date.now
        if let weekly, let reward = collection.awardWeekly(weekly, score: score, at: now) {
            grant(reward)
        }
        career.finish(careerRound, mode: mode, score: score, combo: bestCombo, seconds: seconds,
                      level: difficulty.level, personalBest: mode == .daily ? dailyRecordBeaten : newRecord,
                      daily: dailyResult, collection: collection.progress)
        if let reward = collection.awardCareer(level: career.summary.level) { grant(reward) }
        let lost = mode == .endless || dangerSeconds == 0 || dailyResult?.outcome == .overflow
        LocalStatsStore.shared.finish(mode: mode, seconds: seconds, level: difficulty.level, lost: lost)
        if weekly?.isCurrent(at: now) != false && weekly?.ranked != false {
            gameCenter.submitFinished(mode: mode, score: score,
                                      dayUTC: weekly?.weekUTC ?? dailyResult?.challenge.dayUTC)
        }
    }

    @discardableResult
    func collectTimeBonus(at elapsed: Double) -> Bool {
        guard mode == .blitz, !isGameOver, blitz.collectTimeBonus(at: elapsed) else { return false }
        timeBonusSerial += 1
        updateTimeLeft(at: elapsed)
        return true
    }

    @discardableResult
    func resolve(sizes: [Int], cleared: Int, at time: Double, elapsed: Double,
                 frenzy: Bool = false, relay: Bool = false) -> Int64 {
        guard !isGameOver, !expireTimedRound(at: elapsed) else { return 0 }
        let points = scoring.resolve(sizes: sizes, cleared: cleared, at: time, difficulty: difficulty,
                                     frenzy: mode == .blitz && frenzy)
        if mode == .blitz, points > 0 {
            let previous = blitz
            blitz.recordResolution(multiplier: scoring.multiplier, elapsed: elapsed)
            if RoundCueSignals.feverCompleted(from: previous, to: blitz) { audio.cue(.fever) }
            updateTimeLeft(at: elapsed)
        }
        if points > 0 {
            let event = MissionEvent.resolution(sizes: sizes, extra: cleared, chain: scoring.multiplier, mode: mode, relay: relay)
            careerRound.record(event)
            if let reward = collection.record(event) { grant(reward) }
        }
        publish()
        return points
    }

    func playMatchFeedback(sizes: [Int], relay: Bool = false) -> Int {
        let largestCluster = max(sizes.max() ?? 3, relay ? 4 : 3)
        let level = JuiceTuning.popLevel(blockCount: largestCluster, multiplier: multiplier)
        audio.pop(reward: MatchReward(sizes: sizes, multiplier: multiplier), chain: multiplier)
        if relay || sizes.contains(4) || (weekly?.tripleBlast == true && sizes.contains(3)) { audio.cue(.crossBlast) }
        haptics.pop(level: level)
        return level
    }

    func tick(at time: Double, elapsed: Double) {
        let currentSecond = Int(elapsed)
        let changedSecond = seconds != currentSecond
        if changedSecond { seconds = currentSecond }
        updateTimeLeft(at: elapsed)
        scoring.expire(at: time)
        publish(updateDifficulty: changedSecond)
    }

    private func updateTimeLeft(at elapsed: Double) {
        guard mode.timed else { return }
        let remaining = blitz.remaining(at: elapsed)
        if timeLeft != remaining {
            if let cue = cueSignals.countdown(from: timeLeft, to: remaining) { audio.cue(cue) }
            timeLeft = remaining
        }
    }

    private func publish(updateDifficulty: Bool = false) {
        // Profiles depend only on the published integer second and mode.
        // Score/chain updates remain immediate on every tick and resolution.
        if updateDifficulty {
            let progress: DifficultyProfile
            if let weekly { progress = weekly.event.profile(at: Double(seconds)) }
            else if legacyTiming { progress = .at(elapsed: Double(seconds), legacy: true) }
            else { progress = mode.profile(at: Double(seconds)) }
            if difficulty != progress {
                let cue = RoundCueSignals.progression(from: difficulty, to: progress, mode: mode)
                let gainedColor = mode == .endless && progress.colorCount > difficulty.colorCount
                if difficulty.stage != progress.stage {
                    scoring.resetChain()
                    audio.setStage(progress.stage)
                }
                difficulty = progress
                if let cue, !gainedColor || cue == .stageUp { audio.cue(cue) }
                if gainedColor { audio.cue(.colorUnlock) }
            }
        }
        if score != scoring.score { score = scoring.score }
        if mode != .daily, mode != .weekly, score > highScore, record.submit(score) {
            highScore = score
            if let cue = cueSignals.record(beaten: true) { audio.cue(cue) }
        }
        if multiplier != scoring.multiplier { multiplier = scoring.multiplier }
        if bestCombo != scoring.bestCombo { bestCombo = scoring.bestCombo }
    }
}
