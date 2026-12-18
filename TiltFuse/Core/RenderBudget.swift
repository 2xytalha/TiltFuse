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
