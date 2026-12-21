import Foundation

/// A presentation-only policy. Never use it for scoring, simulation time,
/// spawn schedules, tilt sampling, match tolerances or fuse deadlines.
enum RenderBudget: Equatable, Sendable {
    case full, economical

    static func choose(lowPower: Bool, thermal: ProcessInfo.ThermalState) -> Self {
        if lowPower { return .economical }
        switch thermal {
        case .nominal, .fair: return .full
        case .serious, .critical: return .economical
        @unknown default: return .economical
        }
    }

    var framesPerSecond: Int { self == .full ? 120 : 60 }
    var backdropInterval: Double { self == .full ? 1.0 / 24 : 1.0 / 12 }
    var trailSparkleRate: Double { self == .full ? 6 : 0 }

    func shardCount(reduceMotion: Bool) -> Int {
        if reduceMotion { return JuiceTuning.reducedParticlesPerBlock }
        return self == .full ? JuiceTuning.particlesPerBlock : 4
    }
}

/// Constant-space local diagnostics. Only active frame deltas enter the sample.
struct FrameTiming {
    struct Report {
        let fps: Int
        let slow: Int
        let worstMS: Int
    }

    private var total = 0.0
    private var count = 0
    private var slow = 0
    private var worst = 0.0

    mutating func observe(delta: Double) -> Report? {
        guard delta.isFinite, delta > 0 else { return nil }
        total += delta
        count += 1
        if delta > 0.025 { slow += 1 }
        worst = max(worst, delta)
        guard total >= 10 else { return nil }
        defer { self = Self() }
        return Report(fps: Int((Double(count) / total).rounded()), slow: slow,
                      worstMS: Int((min(worst, 3600) * 1000).rounded()))
    }
}
