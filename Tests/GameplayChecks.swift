import Foundation

enum GameplayChecks {
    static func run() {
        func sample(_ x: Double, _ y: Double, _ t: Double) -> DragSample {
            DragSample(position: .init(x: x, y: y), time: t)
        }
        let velocity = ThrowModel.velocity(samples: [sample(0,0,0), sample(24,48,0.06)], at: 0.06)
        precondition(abs(velocity.x-360)<0.0001 && abs(velocity.y-720)<0.0001)
        let capped = ThrowModel.velocity(samples: [sample(0,0,0),sample(100,200,0.02)], at: 0.02)
        precondition(abs(capped.length-960)<0.0001)
        precondition(ThrowModel.velocity(samples: [sample(0,0,0),sample(24,48,0.06),sample(24,48,0.16)], at: 0.16) == .zero)
        precondition(ThrowModel.velocity(samples: [sample(0,0,1),sample(10,10,1)], at: 1) == .zero)
        print("PASS throw direction, clamp, stale release, duplicate timestamps")

        let a = ContactGeometry.corners(center: .zero, angle: 0, side: 40)
        let b = ContactGeometry.corners(center: .init(x: 42.4, y: 0), angle: 0, side: 40)
        let c = ContactGeometry.corners(center: .init(x: 42.6, y: 0), angle: 0, side: 40)
        let overlapping = ContactGeometry.corners(center: .zero, angle: .pi/4, side: 40)
        precondition(abs(ContactGeometry.distance(a,b)-2.4)<0.0001)
        precondition(ContactGeometry.distance(a,c)>2.5)
        precondition(ContactGeometry.distance(a,overlapping)==0)
        let diagonal = ContactGeometry.corners(center: .init(x: 40,y: 40), angle: 0, side: 40)
        precondition(ContactGeometry.distance(a,diagonal)>2.5)
        print("PASS chamfered contact tolerance, rotated overlap, diagonal separation")

        let incoming = ContactGeometry.corners(center: .zero, angle: 0)
        func clearance(_ x: Double, _ y: Double) -> Double {
            DescentContact.clearance(from: .zero, polygon: incoming, to: .init(x: x, y: y), angle: 0)
        }
        let side = BlockLayout.side
        precondition(clearance(0, -side) <= DescentContact.tolerance)
        precondition(clearance(side + 1, 0) <= DescentContact.tolerance)
        precondition(clearance(0, side + 1) <= DescentContact.tolerance)
        precondition(clearance(0, side + 4).isInfinite)
        precondition(clearance(0, -side - 4) > DescentContact.tolerance)
        precondition(DescentContact.isFloorHit(y: 0, normalY: -1))
        precondition(DescentContact.isFloorHit(y: 1, normalY: 1))
        precondition(!DescentContact.isFloorHit(y: 4, normalY: 0))
        precondition(!DescentContact.isFloorHit(y: 630, normalY: -1))
        print("PASS guided contact from all sides and floor vs wall hits")

        precondition(RoundScoring.basePoints(for: 3) == 300)
        precondition(RoundScoring.basePoints(for: 4) == 800)
        precondition(RoundScoring.basePoints(for: 5) == 1500)
        precondition(RoundScoring.basePoints(for: 6) == 1800)
        precondition(RoundScoring.basePoints(for: 2) == 0)
        var mixed = RoundScoring()
        precondition(mixed.resolve(sizes: [3,4,5], at: 0) == 7600)
        var scoring = RoundScoring()
        precondition(scoring.resolve(sizes: [3,3], at: 0)==600)
        precondition(scoring.resolve(sizes: [4], at: 0.4)==1600)
        precondition(scoring.resolve(sizes: [5], at: 0.7)==9500)
        precondition(scoring.score==11700 && scoring.bestCombo==3)
        scoring.expire(at: 2.49)
        precondition(scoring.multiplier==3)
        precondition(scoring.resolve(sizes: [3],at: 2.49)==1200)
        scoring.expire(at: 4.30)
        precondition(scoring.multiplier==1 && scoring.resolve(sizes: [3],at: 4.30)==300)
        precondition(scoring.resolve(sizes: [1,2],at: 9.1)==0)
        print("PASS score batches, cascade multiplier and expiry")

        let five = MatchReward(sizes: [5], multiplier: 1)
        let six = MatchReward(sizes: [6, 4], multiplier: 1)
        let ids = (1...5).map { BlockID(rawValue: UInt64($0)) }
        let poses: [BlockID: BlastPose] = [
            ids[0]: .init(center: .zero, angle: 0),
            ids[1]: .init(center: .init(x: 200, y: 0), angle: 0),
            ids[2]: .init(center: .init(x: 0, y: 400), angle: 0),
            ids[3]: .init(center: .init(x: 100, y: 100), angle: 0),
            ids[4]: .init(center: .init(x: 36, y: 240), angle: .pi / 4)
        ]
        let four = MatchReward(sizes: [4], multiplier: 1)
        let hit = four.extraBlocks(poses: poses, matched: [ids[0]], crosses: [.zero])
        precondition(hit == [ids[1], ids[2], ids[4]])
        let both = four.extraBlocks(poses: poses, matched: [ids[0]], crosses: [.zero, .init(x: 200, y: 100)])
        precondition(both.count == 4 && four.bonus(count: both.count) == 400)
        precondition(five.extraBlocks(poses: poses, matched: [ids[0]], crosses: []) == Set(ids.dropFirst()))
        precondition(!five.combo && six.combo && MatchReward(sizes: [3], multiplier: 2).combo)
        precondition(!MatchReward(sizes: [3, 3], multiplier: 1).boardClear)
        var clearScore = RoundScoring()
        precondition(clearScore.resolve(sizes: [5], cleared: 2, at: 0) == 6700)
        precondition(clearScore.resolve(sizes: [6, 4], cleared: 3, at: 1) == 10500)
        precondition(clearScore.score == 17200 && clearScore.multiplier == 2)
        precondition(clearScore.resolve(sizes: [5, 5], at: 4) == 8000)
        var preview = BlockPreview(color: .rose)
        precondition(preview.consume(next: .ice) == .rose && preview.color == .ice)
        precondition(preview.consume(next: .mint) == .ice && preview.color == .mint)
        print("PASS cross intersections, board clears, one bonus per batch and preview order")

        var cadence = SpawnCadence()
        precondition(!cadence.takeSlot(at: 0))
        precondition(!cadence.takeSlot(at: SpawnCadence.interval, incomingCount: 2))
        precondition(cadence.takeSlot(at: 1.8))
        precondition(!cadence.takeSlot(at: 1.8))
        precondition(cadence.takeSlot(at: 20))
        precondition(!cadence.takeSlot(at: 20))
        precondition(!cadence.takeSlot(at: 21.27))
        precondition(cadence.takeSlot(at: 21.29))
        let start = SpawnCadence.approachSpeed(distanceFallen: 0, clearance: 540)
        let mid = SpawnCadence.approachSpeed(distanceFallen: 150, clearance: 390)
        let lower = SpawnCadence.approachSpeed(distanceFallen: 300, clearance: 240)
        precondition(start == SpawnCadence.startingSpeed && mid > start && lower > mid)
        precondition(lower == SpawnCadence.maximumSpeed)
        precondition(SpawnCadence.approachSpeed(distanceFallen: 535, clearance: 5)<lower)
        precondition(SpawnCadence.approachSpeed(distanceFallen: -5, clearance: 540)==start)
        print("PASS faster single spawn, in-flight deferral, no catch-up, accelerating descent and soft landing")

        var clock = PlayClock()
        clock.advance(to: 10)
        clock.hitstop()
        clock.advance(to: 10.020)
        precondition(clock.remainingHitstop>0 && abs(clock.time)<0.00001)
        clock.advance(to: 10.050)
        precondition(clock.remainingHitstop==0 && abs(clock.time-0.015)<0.00001)
        clock.hitstop()
        clock.suspend()
        let frozen = clock.time
        clock.advance(to: 20)
        clock.advance(to: 30)
        precondition(clock.time == frozen && clock.remainingHitstop == 0.035)
        clock.resume()
        clock.advance(to: 50)
        precondition(abs(clock.time-0.015)<0.00001)
        precondition(abs(clock.elapsed - 0.05) < 0.00001)
        print("PASS 35 ms hitstop, resume and pause clock")
    }
}
