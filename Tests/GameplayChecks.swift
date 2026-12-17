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

        var scoring = RoundScoring()
        precondition(scoring.resolve(sizes: [3,3], at: 0)==600)
        precondition(scoring.resolve(sizes: [4], at: 0.4)==800)
        precondition(scoring.resolve(sizes: [5], at: 0.7)==1500)
        precondition(scoring.score==2900 && scoring.bestCombo==3)
        scoring.expire(at: 3.3)
        precondition(scoring.multiplier==1 && scoring.resolve(sizes: [3],at: 3.3)==300)
        precondition(scoring.resolve(sizes: [1,2],at: 3.4)==0)
        print("PASS score batches, cascade multiplier and expiry")

        var clock = PlayClock()
        clock.advance(to: 10)
        clock.hitstop()
        clock.advance(to: 10.020)
        precondition(clock.remainingHitstop>0 && abs(clock.time)<0.00001)
        clock.advance(to: 10.050)
        precondition(clock.remainingHitstop==0 && abs(clock.time-0.015)<0.00001)
        clock.suspend()
        clock.advance(to: 50)
        precondition(abs(clock.time-0.015)<0.00001)
        print("PASS 35 ms hitstop, resume and pause clock")
    }
}
