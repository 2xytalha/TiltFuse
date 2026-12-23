import Foundation

enum EndlessSaveChecks {
    private struct Seeded: RandomNumberGenerator {
        var state: UInt64 = 2026
        mutating func next() -> UInt64 {
            state = state &* 6_364_136_223_846_793_005 &+ 1
            return state
        }
    }

    static func run() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let url = directory.appendingPathComponent("round.json")
        let store = EndlessSaveStore(url: url)
        defer { try? FileManager.default.removeItem(at: directory) }

        var clock = PlayClock()
        var random = Seeded()
        var bonus = FlyBySchedule()
        clock.advance(to: 0)
        bonus.update(at: 315, mode: .endless, profile: .at(elapsed: 315), using: &random)
        let first = bonus.nextLaunch!
        bonus.update(at: first, mode: .endless, profile: .at(elapsed: first), using: &random)
        precondition(bonus.claim(launchedAt: first, at: first) == .wipeout)
        let due = bonus.nextLaunch!
        clock.advance(to: due)
        bonus.update(at: due, mode: .endless, profile: .at(elapsed: due), using: &random)
        precondition(bonus.claim(launchedAt: due, at: due) == .freeze)
        clock.freezeProgress(seconds: FlyByBonus.freeze.duration)
        clock.advance(to: due + 2)
        clock.suspend()

        var scoring = RoundScoring()
        _ = scoring.resolve(sizes: [3], at: clock.time - 1, difficulty: .at(elapsed: clock.elapsed))
        _ = scoring.resolve(sizes: [3], at: clock.time, difficulty: .at(elapsed: clock.elapsed))
        var health = RoundLives()
        precondition(health.lose())
        var stages = StageSignals()
        _ = stages.advance(.at(elapsed: 0), elapsed: 0)
        _ = stages.advance(.at(elapsed: clock.elapsed), elapsed: clock.elapsed)
        let id = BlockID(rawValue: 7)
        let tile = SavedBlock(id: id, color: .mint, position: .init(x: 100, y: 200),
                              velocity: .init(x: 2, y: -4), rotation: 0.3, spin: 0.5,
                              resting: false, incomingLevel: 2,
                              contacted: false, protected: true, precise: true)
        let progress = EndlessProgress(scoring: scoring, health: health, preview: .coral,
                                       recordAtStart: 250, cues: RoundCueSignals())
        func snapshot(_ progress: EndlessProgress) -> EndlessSave {
            return EndlessSave(progress: progress, clock: clock, blocks: [tile], cadence: SpawnCadence(),
                                  stages: stages, bonuses: bonus, recolorGate: RecolorMatchGate(),
                                  clusterFuse: ClusterFuse(), rescue: EndlessRescue(), hazard: CeilingHazard(),
                                  magneticContacts: [:], pendingGroups: [], fusing: [], pendingDamage: false,
                                  nextID: 7, spawnIndex: 2, spawnBlockedUntil: 0, nextRescueCheck: 0,
                                  unitsPerVelocity: 10, calibrated: true, preciseID: id, preciseUntil: clock.time + 1)
        }
        var save = snapshot(progress)
        precondition(store.read() == nil)
        precondition(store.write(save))
        guard let restored = store.read() else { preconditionFailure("Missing saved round") }
        precondition(restored.progress.scoring.score == scoring.score && restored.progress.scoring.multiplier == 2)
        precondition(restored.progress.scoring.bestCombo == 2 && restored.progress.health.remaining == 4)
        precondition(restored.progress.preview == .coral && restored.progress.recordAtStart == 250)
        precondition(restored.blocks.first?.id == id && restored.blocks.first?.velocity.y == -4)
        precondition(restored.blocks.first?.protected == true && restored.blocks.first?.incomingLevel == 2)
        precondition(restored.bonuses.isActive(.freeze, at: restored.clock.activeTime))
        var legacyClock = restored.clock
        legacyClock.freezeProgress(seconds: 7)
        var legacyBonus = restored.bonuses
        precondition(legacyClock.validSavedState)
        legacyBonus.reconcileSavedRound(clock: &legacyClock)
        precondition(legacyClock.freezeLeft == 5)
        var earlyClock = PlayClock()
        earlyClock.freezeProgress(seconds: 7)
        legacyBonus.reconcileSavedRound(clock: &earlyClock)
        precondition(legacyBonus.active == nil && !earlyClock.progressFrozen)
        var resumedClock = restored.clock
        resumedClock.resume()
        resumedClock.advance(to: 10_000)
        precondition(resumedClock.elapsed == clock.elapsed && resumedClock.freezeLeft == 3)
        resumedClock.advance(to: 10_003)
        precondition(resumedClock.elapsed == clock.elapsed && !resumedClock.progressFrozen)
        resumedClock.advance(to: 10_003.5)
        var resumedScoring = restored.progress.scoring
        resumedScoring.expire(at: resumedClock.time)
        precondition(resumedScoring.multiplier == 1 && resumedScoring.bestCombo == 2)
        var resumedStages = restored.stages
        precondition(resumedStages.advance(.at(elapsed: resumedClock.elapsed), elapsed: resumedClock.elapsed) == nil)
        precondition(resumedStages.advance(.at(elapsed: 800), elapsed: 800) == .transition(.hard))

        let reopened = EndlessSaveStore(url: url)
        store.clear()
        store.enqueue(save)
        precondition(reopened.read()?.progress.scoring.score == scoring.score)
        var nextProgress = progress
        nextProgress.earnedStars = 2
        let newer = snapshot(nextProgress)
        for _ in 0..<8 { store.enqueue(save) }
        precondition(reopened.write(newer))
        precondition(store.read()?.progress.earnedStars == 2)
        store.enqueue(newer)
        reopened.clear()
        precondition(store.read() == nil)
        print("PASS ordered periodic saves, pause barrier and no resurrection after game over")
        precondition(store.write(save))

        // An invalid replacement cannot overwrite a valid checkpoint.
        save.schema = -1
        precondition(!store.write(save) && store.read()?.schema == EndlessSave.currentSchema)
        store.clear()
        precondition(store.read() == nil)
        try? Data("corrupt".utf8).write(to: url)
        precondition(store.read() == nil)
        try! Data(repeating: 0, count: 1_100_000).write(to: url)
        precondition(store.read() == nil)
        print("PASS oversized save rejection")
        print("PASS atomic Endless checkpoint, score/lives/preview/physics, freeze, stage and combo restore, and corruption")
    }
}
