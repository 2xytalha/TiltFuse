import Foundation

enum DailyChecks {
    static func run() {
        let midnight = Date(timeIntervalSince1970: 1_797_552_000)
        let today = DailyChallenge(date: midnight.addingTimeInterval(-1))
        let tomorrow = DailyChallenge(date: midnight)
        precondition(today.dayUTC == 20261217 && today.dateLabel(in: .tr) == "17.12.2026")
        precondition(tomorrow.dayUTC == 20261218 && today != tomorrow)
        precondition(DailyChallenge(date: midnight.addingTimeInterval(86_399)) == tomorrow)
        precondition(DailyChallenge(date: Date(timeIntervalSince1970: 1_798_761_600)).dayUTC == 20270101)
        precondition(DailyChallenge(date: Date(timeIntervalSince1970: 1_835_395_200)).dayUTC == 20280229)
        precondition(today.recordKey != tomorrow.recordKey && DailyChallenge.rulesVersion == 1)
        precondition(GameMode.daily.recordKey(on: today) == "tiltfuse.daily.v1.20261217.highScore")
        precondition(![GameMode.blitz.recordKey(), GameMode.endless.recordKey()].contains(today.recordKey))

        checkStream(today: today, tomorrow: tomorrow)
        checkPacing()
        checkFinish(challenge: today)
        checkSharing(challenge: today)
        print("PASS T11 Daily Seed UTC rollover, v1 stream, 100 accepted drops, final grace, overflow and results")
    }

    private static func checkStream(today: DailyChallenge, tomorrow: DailyChallenge) {
        var source = DailySequence(dayUTC: today.dayUTC)
        let indices = (0..<DailyRound.limit).map { _ in source.nextColorIndex() }
        precondition(Array(indices.prefix(12)) == [0, 1, 1, 0, 0, 0, 3, 3, 0, 2, 2, 3])
        precondition(Array(indices.suffix(4)) == [0, 0, 1, 3])
        let checksum = indices.enumerated().reduce(0) { $0 + ($1.offset + 1) * $1.element }
        precondition(checksum == 6552)
        precondition(DailySequence.palette == [.mint, .coral, .violet, .honey])
        precondition(today.starters == today.starters)
        precondition(today.starters.count == 4 && Set(today.starters.map(\.color)).count == 4)
        precondition(Set(today.starters.map { $0.position.x }).count == 4)

        var first = DailyRound(challenge: today)
        var replay = DailyRound(challenge: today)
        let tomorrowRun = DailyRound(challenge: tomorrow)
        precondition(first.preview != tomorrowRun.preview)
        // Extra unrelated draws, delayed/blocked lanes and a fresh challenge
        // at midnight must not alter a run already in progress.
        var unrelated = DailySequence(dayUTC: 29)
        for index in indices.indices {
            let expected = DailySequence.palette[indices[index]]
            precondition(first.preview == expected && replay.preview == expected)
            for _ in 0...index { _ = unrelated.nextColorIndex() }
            let firstTime = Double(index + 1) * DailyRound.interval
            precondition(!first.isDue(at: firstTime - 0.001))
            precondition(first.acceptDrop(at: firstTime - 0.001) == nil)
            precondition(first.acceptDrop(at: firstTime) == expected)
            precondition(first.acceptDrop(at: firstTime) == nil)
            let replayTime = Double(index + 1) * 4
            precondition(replay.isDue(at: replayTime - 1))
            precondition(replay.isDue(at: replayTime - 0.5))
            precondition(replay.drops == index && replay.preview == expected)
            precondition(replay.acceptDrop(at: replayTime) == expected)
            precondition(first.challenge == today && replay.challenge == today)
            precondition(first.drops == index + 1 && first.preview == replay.preview)
        }
        precondition(first.drops == 100 && first.preview == nil && !first.isDue(at: 1_000))
        precondition(first.acceptDrop(at: 1_000) == nil && first.drops == 100)
    }

    private static func checkPacing() {
        let mode = GameMode.daily
        precondition(mode.usesOverflow && GameMode.blitz.usesOverflow && !GameMode.endless.usesOverflow)
        precondition(mode.comboWindow == 3 && mode.profile(at: 0) == mode.profile(at: 36_000))
        precondition(DifficultyProfile.daily.nextGoal == nil && DifficultyProfile.daily.level == 1)
        precondition(DifficultyProfile.daily.palette == DailySequence.palette)
        precondition(DifficultyProfile.daily.spawnInterval == 1.25)
        precondition(RoundCueSignals.progression(from: .initial, to: .daily, mode: mode) == nil)
        var scoring = RoundScoring(mode: mode)
        let cross = scoring.resolve(sizes: [4], cleared: 3, at: 0, difficulty: .daily)
        let clear = scoring.resolve(sizes: [5], cleared: 2, at: 2.99, difficulty: .daily)
        precondition(cross == 1_100 && clear == 8_200 && scoring.bestCombo == 2)
        precondition(scoring.score == 9_300)
    }

    private static func checkFinish(challenge: DailyChallenge) {
        var round = DailyRound(challenge: challenge)
        precondition(round.outcome(at: 1000, overflow: false) == nil)
        precondition(round.outcome(at: 0, overflow: true) == .overflow)
        var clock = PlayClock()
        clock.advance(to: 0)
        for i in 1...100 {
            clock.advance(to: Double(i) * 1.25)
            precondition(round.secondsLeft(at: clock.time) == nil)
            precondition(round.acceptDrop(at: clock.time) != nil)
        }
        precondition(round.secondsLeft(at: clock.time) == 3)
        clock.suspend()
        clock.advance(to: 155)
        clock.resume()
        clock.advance(to: 156)
        precondition(round.secondsLeft(at: clock.time) == 3)
        clock.hitstop(seconds: 0.25)
        clock.advance(to: 157.25)
        precondition(round.secondsLeft(at: clock.time) == 2)
        clock.advance(to: 159.24)
        precondition(round.secondsLeft(at: clock.time) == 1)
        precondition(round.outcome(at: clock.time, overflow: false) == nil)
        clock.advance(to: 159.25)
        precondition(round.outcome(at: clock.time, overflow: false) == .complete)
        precondition(round.outcome(at: clock.time, overflow: true) == .overflow)
        precondition(DailyRound(challenge: challenge).drops == 0)
    }

    private static func checkSharing(challenge: DailyChallenge) {
        let result = DailyResult(challenge: challenge, score: 8200, bestCombo: 6,
                                 drops: 100, outcome: .complete)
        let text = result.summary(in: .tr)
        precondition(text.contains(challenge.dateLabel(in: .tr)) && text.contains("UTC"))
        precondition(text.contains(GameLanguage.tr.number(result.score)) && text.contains("×6") && text.contains("v1"))
        precondition(text.contains("100/100") && text.contains("Tamamlandı"))
        for color in DailySequence.palette { precondition(!text.contains(String(describing: color))) }
        let early = DailyResult(challenge: challenge, score: 0, bestCombo: 1,
                                drops: 17, outcome: .overflow)
        precondition(early.summary(in: .tr).contains("Tahta taştı") && early.summary(in: .tr).contains("17/100"))
    }
}
