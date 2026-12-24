import Foundation

// Frozen pre-Phase-4 geometry, only in the test executable.
private enum ReferenceGeometry {
    static func corners(center: PlayVector, angle: Double, side: Double = BlockLayout.side) -> [PlayVector] {
        let h = side / 2
        let k = h - side * BlockLayout.chamferFraction
        let c = cos(angle), s = sin(angle)
        return [(-k,-h),(k,-h),(h,-k),(h,k),(k,h),(-k,h),(-h,k),(-h,-k)].map { x,y in
            center + PlayVector(x: x*c-y*s, y: x*s+y*c)
        }
    }

    static func hasFaceOverlap(_ a: [PlayVector], _ b: [PlayVector], angles: [Double]) -> Bool {
        for angle in angles {
            let c = cos(angle), s = sin(angle)
            for axis in [PlayVector(x: c, y: s), PlayVector(x: -s, y: c)] {
                let aa = a.map { $0.dot(axis) }, bb = b.map { $0.dot(axis) }
                if let aMin = aa.min(), let aMax = aa.max(),
                   let bMin = bb.min(), let bMax = bb.max(),
                   min(aMax,bMax) - max(aMin,bMin) >= BlockLayout.minimumFaceOverlap {
                    return true
                }
            }
        }
        return false
    }

    static func distance(_ a: [PlayVector], _ b: [PlayVector]) -> Double {
        guard !a.isEmpty, !b.isEmpty else { return .infinity }
        // A separating axis exists exactly when convex polygons do not overlap.
        var separated = false
        for polygon in [a,b] {
            for i in polygon.indices {
                let edge = polygon[(i+1)%polygon.count] - polygon[i]
                let normal = PlayVector(x: -edge.y, y: edge.x)
                let aa = a.map { $0.dot(normal) }, bb = b.map { $0.dot(normal) }
                if let aMin = aa.min(), let aMax = aa.max(),
                   let bMin = bb.min(), let bMax = bb.max(),
                   aMax < bMin || bMax < aMin {
                    separated = true
                    break
                }
            }
            if separated { break }
        }
        if !separated { return 0 }

        func pointDistance(_ point: PlayVector, to p: PlayVector, _ q: PlayVector) -> Double {
            let edge = q-p, lengthSquared = edge.dot(edge)
            guard lengthSquared > 0 else { return (point-p).length }
            let t = min(1, max(0, (point-p).dot(edge)/lengthSquared))
            return (point-(p+edge*t)).length
        }
        var answer = Double.infinity
        for (points, edges) in [(a,b),(b,a)] {
            for point in points {
                for i in edges.indices {
                    answer = min(answer, pointDistance(point, to: edges[i], edges[(i+1)%edges.count]))
                }
            }
        }
        return answer
    }
}

enum PerformanceChecks {
    private struct Seeded: RandomNumberGenerator {
        var state: UInt64 = 0x123456
        mutating func next() -> UInt64 {
            state = state &* 6_364_136_223_846_793_005 &+ 1
            return state
        }
    }

    static func run() {
        precondition(RenderBudget.choose(lowPower: false, thermal: .nominal) == .full)
        precondition(RenderBudget.choose(lowPower: false, thermal: .fair) == .full)
        precondition(RenderBudget.choose(lowPower: true, thermal: .nominal) == .economical)
        precondition(RenderBudget.choose(lowPower: false, thermal: .serious) == .economical)
        precondition(RenderBudget.choose(lowPower: false, thermal: .critical) == .economical)
        precondition(RenderBudget.full.framesPerSecond == 120 && RenderBudget.economical.framesPerSecond == 60)
        precondition(RenderBudget.full.shardCount(reduceMotion: false) == JuiceTuning.particlesPerBlock)
        precondition(RenderBudget.economical.shardCount(reduceMotion: false) == 4)
        precondition(RenderBudget.economical.shardCount(reduceMotion: true) == JuiceTuning.reducedParticlesPerBlock)
        precondition(RenderBudget.full.trailSparkleRate == 6 && RenderBudget.economical.trailSparkleRate == 0)
        print("PASS presentation-only low-power and thermal budgets; full-quality defaults")

        var rng = Seeded()
        for _ in 0..<800 {
            let angle = Double.random(in: -Double.pi...Double.pi, using: &rng)
            let otherAngle = Double.random(in: -Double.pi...Double.pi, using: &rng)
            let center = PlayVector(x: Double.random(in: 0...360, using: &rng),
                                    y: Double.random(in: 0...640, using: &rng))
            let delta = PlayVector(x: Double.random(in: -140...140, using: &rng),
                                   y: Double.random(in: -140...140, using: &rng))
            let a = ReferenceGeometry.corners(center: center, angle: angle)
            let b = ReferenceGeometry.corners(center: center + delta, angle: otherAngle)
            let optA = ContactGeometry.corners(center: center, angle: angle)
            let optB = ContactGeometry.corners(center: center + delta, angle: otherAngle)
            precondition(optA.count == a.count && optB.count == b.count)
            for idx in a.indices {
                precondition(abs(optA[idx].x - a[idx].x) < 0.000001 && abs(optA[idx].y - a[idx].y) < 0.000001)
                precondition(abs(optB[idx].x - b[idx].x) < 0.000001 && abs(optB[idx].y - b[idx].y) < 0.000001)
            }
            let original = ReferenceGeometry.distance(a, b)
            let optimized = ContactGeometry.distance(optA, optB)
            precondition(abs(original - optimized) < 0.000001)
            precondition(ReferenceGeometry.hasFaceOverlap(a, b, angles: [angle, otherAngle]) ==
                         ContactGeometry.hasFaceOverlap(optA, optB, angles: [angle, otherAngle]))
            let originalCeiling = (a.map(\.y).max() ?? center.y) >= CeilingLayout.dangerY(height: 640) - CeilingLayout.contactTolerance
            precondition(CeilingLayout.touching(center: center, angle: angle, height: 640) == originalCeiling)
        }
        precondition(ContactGeometry.distance([], ContactGeometry.corners(center: .zero, angle: 0)) == .infinity)
        let sameSquare = ContactGeometry.corners(center: PlayVector(x: 180, y: 200), angle: 0.4)
        precondition(ContactGeometry.distance(sameSquare, sameSquare) == 0)
        // DescentContact: a block trailing above must not slow a descending block below.
        let lowerCenter = PlayVector(x: 180, y: 300)
        let lowerPoly = ContactGeometry.corners(center: lowerCenter, angle: 0)
        let trailingAbove = PlayVector(x: 180, y: 380)
        let restingBelow = PlayVector(x: 180, y: 220)
        precondition(DescentContact.clearance(from: lowerCenter, polygon: lowerPoly, to: trailingAbove, angle: 0) == .infinity)
        precondition(abs(DescentContact.clearance(from: lowerCenter, polygon: lowerPoly, to: restingBelow, angle: 0) - (80 - BlockLayout.side)) < 0.0001)
        print("PASS 800 deterministic rotated polygon vertex/distance/overlap, ceiling and descent clearance checks")

        // Compare optimized connected components with the unoptimized
        // all-pairs graph, including transient true contacts and mixed colors.
        for _ in 0..<120 {
            let poses = (1...18).map { index in
                MatchPose(id: .init(rawValue: UInt64(index)),
                          color: [BlockColor.mint, .coral, .violet][Int.random(in: 0..<3, using: &rng)],
                          center: .init(x: Double.random(in: 35...325, using: &rng),
                                        y: Double.random(in: 32...608, using: &rng)),
                          angle: Double.random(in: -Double.pi...Double.pi, using: &rng),
                          resting: Bool.random(using: &rng))
            }
            let edges: Set<ContactEdge> = [ContactEdge(poses[0].id, poses[1].id),
                                           ContactEdge(poses[2].id, poses[3].id)]
            let expected = referenceGroups(poses, physical: edges)
            var scan = RestingMatchScanner()
            precondition(scan.scan(poses: poses, physicalEdges: edges, at: 0) == expected.filter { $0.count >= 3 })
            precondition(scan.pairs == expected.filter { $0.count == 2 })
        }
        print("PASS 120 seeded board graph comparisons against pre-optimization algorithm")

        let poses = (0..<3).map { index in
            MatchPose(id: .init(rawValue: UInt64(index + 1)), color: .mint,
                      center: .init(x: Double(index) * 68, y: 100), angle: 0, resting: true)
        }
        let ids = poses.map(\.id)
        var scan = RestingMatchScanner()
        var fuse = ClusterFuse()
        precondition(scan.scan(poses: poses, physicalEdges: [], at: 0) == [ids])
        let first = fuse.inspect(components: [ids], at: 0)
        precondition(first.ready.isEmpty)
        let cached = scan.scan(poses: Array(poses.reversed()), physicalEdges: [], at: 0.32)!
        precondition(fuse.inspect(components: cached, at: 0.32).ready == [ids])
        precondition(scan.geometryPasses == 1)
        let moved = MatchPose(id: poses[2].id, color: .mint, center: .init(x: 270, y: 100), angle: 0, resting: true)
        precondition(scan.scan(poses: [poses[0], poses[1], moved], physicalEdges: [], at: 0.35) == [])
        precondition(scan.geometryPasses == 2)
        precondition(scan.scan(poses: poses, physicalEdges: [ContactEdge(ids[1], ids[2])], at: 0.351) == [ids])
        precondition(scan.geometryPasses == 3)
        scan.invalidate()
        precondition(scan.scan(poses: [], physicalEdges: [], at: 0.352) == [])
        precondition(scan.pairs.isEmpty && scan.geometryPasses == 4)
        print("PASS cached resting fuse, immediate contacts, movement and forced invalidation")

        // Fly-by power-up trail tangent and progress invariants across the board.
        let sceneWidth = Double(RoundLayout.sceneSize.width)
        let sceneHeight = Double(RoundLayout.sceneSize.height)
        for direction in [true, false] {
            let flight = FlyByFlight(kind: .freeze, launchedAt: 10.0, leftToRight: direction)
            var lastProgress = -1.0
            for step in 0...10 {
                let sampleTime = 10.0 + FlyByFlight.duration * Double(step) / 10.0
                let progress = flight.progress(at: sampleTime)
                precondition(progress >= lastProgress && progress >= 0 && progress <= 1)
                lastProgress = progress
                let tangent = flight.tangent(at: sampleTime, width: sceneWidth, height: sceneHeight)
                precondition(tangent.x.isFinite && tangent.y.isFinite && tangent.length > 0)
                precondition(direction ? tangent.x > 0 : tangent.x < 0)
            }
        }

        // FrameTiming ignores invalid deltas and resets cleanly after each 10s window.
        var frameTiming = FrameTiming()
        precondition(frameTiming.observe(delta: 0) == nil)
        precondition(frameTiming.observe(delta: -0.5) == nil)
        precondition(frameTiming.observe(delta: .nan) == nil)
        precondition(frameTiming.observe(delta: .infinity) == nil)
        var report: FrameTiming.Report?
        for i in 0..<600 {
            report = frameTiming.observe(delta: i == 10 ? 0.040 : (1.0 / 60.0))
            if report != nil { break }
        }
        precondition(report != nil && report!.slow == 1 && report!.worstMS == 40 && report!.fps >= 58 && report!.fps <= 61)
        precondition(frameTiming.observe(delta: 1.0 / 60.0) == nil)

        // 45 simulated active minutes at 60 Hz, with a repeated stationary
        // graph. This is a domain stress test, NOT a measured device FPS test.
        var longScan = RestingMatchScanner()
        var clock = PlayClock()
        clock.advance(to: 0)
        var due = 0
        for frame in 0...162_000 {
            let time = Double(frame) / 60
            clock.advance(to: time)
            if let groups = longScan.scan(poses: poses, physicalEdges: [], at: clock.time) {
                precondition(groups == [ids])
                due += 1
            }
        }
        precondition(abs(clock.elapsed - 2_700) < 0.000001 && due > 70_000)
        precondition(longScan.geometryPasses == 1)
        clock.suspend()
        clock.advance(to: 9_000)
        clock.resume()
        clock.advance(to: 9_100)
        precondition(abs(clock.elapsed - 2_700) < 0.000001)
        // Verify freeze holds elapsed while advancing active/simulation time.
        let activeBeforeFreeze = clock.activeTime
        let elapsedBeforeFreeze = clock.elapsed
        clock.freezeProgress(seconds: 2.0)
        clock.advance(to: 9_101)
        precondition(clock.progressFrozen && abs(clock.elapsed - elapsedBeforeFreeze) < 0.000001)
        precondition(abs((clock.activeTime - activeBeforeFreeze) - 1.0) < 0.000001)
        print("PASS simulated 45-minute clock, fly-by trail vectors, frame timing and freeze/pause lifecycle")
    }

    private static func referenceGroups(_ poses: [MatchPose], physical: Set<ContactEdge>) -> [[BlockID]] {
        let colors = Dictionary(uniqueKeysWithValues: poses.map { ($0.id, $0.color) })
        var edges = Set(physical.filter { edge in
            guard edge.low != edge.high, let color = colors[edge.low] else { return false }
            return color == colors[edge.high]
        })
        let ordered = poses.sorted { $0.id < $1.id }
        let polygons = ordered.map { ReferenceGeometry.corners(center: $0.center, angle: $0.angle) }
        let broad = 2 * BlockLayout.radius + BlockLayout.matchPadding
        for i in ordered.indices {
            for j in ordered.indices where j > i {
                let a = ordered[i], b = ordered[j]
                guard a.color == b.color, (a.center-b.center).length <= broad else { continue }
                let gap = ReferenceGeometry.distance(polygons[i], polygons[j])
                guard gap <= BlockLayout.matchPadding + 0.000001 else { continue }
                if gap <= BlockLayout.cornerPadding + 0.000001 ||
                    ReferenceGeometry.hasFaceOverlap(polygons[i], polygons[j], angles: [a.angle, b.angle]) {
                    edges.insert(ContactEdge(a.id, b.id))
                }
            }
        }
        return MatchFinder.components(in: BoardSnapshot(colors: colors, contacts: edges), minimum: 2)
    }
}
