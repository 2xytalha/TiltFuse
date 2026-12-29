import Foundation

enum ArcadeChecks {
    static func run() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let blank = CollectionProgress(date: now)
        var phone = blank
        var pad = blank
        for goal in ArcadeMission.allCases {
            let target = goal.target(phone.day)
            for _ in 1..<target { precondition(!phone.recordArcade(goal, amount: 1, date: now)) }
            precondition(phone.recordArcade(goal, amount: 1, date: now))
            precondition(!phone.recordArcade(goal, amount: 1, date: now))
            precondition(pad.recordArcade(goal, amount: Int.max, date: now))
        }
        phone.merge(pad)
        pad.merge(phone)
        precondition(phone.dailyCompletions == 3 && phone.completedMissions == 0)
        precondition(phone.balance == 3 && pad.balance == 3 && phone.stars == 0)
        let data = try! JSONEncoder().encode(phone)
        precondition(CollectionProgress.decode(data, date: now) == phone)
        let later = now.addingTimeInterval(86400)
        phone.refresh(date: later)
        precondition(phone.dailyCompletions == 0 && phone.balance == 3)
        precondition(!phone.recordArcade(.beat, amount: 5, date: now))
        precondition(phone.recordArcade(.beat, amount: 5, date: later))
        phone.merge(pad)
        precondition(phone.balance == 4 && phone.dailyCompletions == 1)

        var career = CareerProgress()
        career.trackArcade(beat: 999, merge: 2044, tile: 1024)
        precondition(career.summary.earned.isEmpty)
        career.trackArcade(beat: 1000, merge: 2048, tile: 1024)
        precondition(career.summary.earned == Set([CareerBadge.beatThousand.id, CareerBadge.mergeRank.id]))
        var other = CareerProgress()
        other.trackArcade(beat: 5000, merge: 3000, tile: 2048)
        for i in 0..<60 { pad.solvePuzzle(i) }
        other.track(CareerCollection(pad))
        career.merge(other)
        let xp = career.summary.xp
        career.merge(other)
        precondition(career.summary.xp == xp && career.summary.earned.count == 6)
        precondition(career.summary.completedRounds == 0 && career.summary.basisPoints(.mergeCrown) == 10000)
        print("PASS independent DC missions, duplicate and UTC checks, six arcade milestones")
    }
}
