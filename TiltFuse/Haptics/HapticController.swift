import CoreHaptics
import Foundation

/// A single engine for the entire game session. Game events never wait for hardware.
@MainActor
final class HapticController {
    private enum State { case idle, starting, running, stopping }
    private enum Cue: Hashable { case grab, release(Int), pop(Int), damage }

    private let supported = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    private var engine: CHHapticEngine?
    private var players: [Cue: any CHHapticPatternPlayer] = [:]
    private var state = State.idle
    private var wantsActive = false
    private var generation = 0
    private var restartAfterStop = false
    private var lastRetry = -Double.infinity

    func resume() {
        wantsActive = true
        if state == .stopping { restartAfterStop = true }
        startIfNeeded()
    }

    func suspend() {
        wantsActive = false
        restartAfterStop = false
        stopPlayers()
        if state == .running { stopEngine() }
    }

    func stopPlayers() {
        for player in players.values { try? player.stop(atTime: CHHapticTimeImmediate) }
    }

    func grab() { play(.grab) }

    func damage() {
        stopPlayers()
        play(.damage)
    }

    func release(speed: Double, deltaSpeed: Double) {
        guard let level = JuiceTuning.throwLevel(speed: speed, deltaSpeed: deltaSpeed) else { return }
        play(.release(level))
    }

    func pop(level: Int) {
        // Suppress a weaker in-flight grab or release during the stronger beat.
        for (cue, player) in players {
            switch cue {
            case .grab, .release: try? player.stop(atTime: CHHapticTimeImmediate)
            case .pop, .damage: break
            }
        }
        play(.pop(min(2,max(0,level))))
    }

    private func startIfNeeded() {
        guard supported, wantsActive, state == .idle else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now-lastRetry >= 0.5 else { return }
        lastRetry = now
        do {
            if engine == nil {
                let newEngine = try CHHapticEngine()
                newEngine.playsHapticsOnly = true
                newEngine.isAutoShutdownEnabled = false
                newEngine.resetHandler = { [weak self] in
                    Task { @MainActor [weak self] in self?.engineReset() }
                }
                newEngine.stoppedHandler = { [weak self] _ in
                    Task { @MainActor [weak self] in self?.engineStopped() }
                }
                engine = newEngine
            }
            guard let engine else { return }
            state = .starting
            generation += 1
            let token = generation
            engine.start { [weak self] error in
                let succeeded = error == nil
                Task { @MainActor [weak self] in
                    self?.didStart(generation: token, success: succeeded)
                }
            }
        } catch {
            state = .idle
        }
    }

    private func didStart(generation token: Int, success: Bool) {
        guard generation == token, state == .starting else { return }
        guard success else { state = .idle; return }
        state = .running
        if !wantsActive { stopEngine(); return }
        do { try preparePlayers() }
        catch { players.removeAll(); stopEngine() }
    }

    private func stopEngine() {
        guard let engine, state == .running else { return }
        state = .stopping
        restartAfterStop = false
        stopPlayers()
        generation += 1
        let token = generation
        engine.stop { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.generation == token, self.state == .stopping else { return }
                self.state = .idle
                if self.wantsActive && self.restartAfterStop {
                    self.lastRetry = -.infinity
                    self.startIfNeeded()
                }
            }
        }
    }

    private func engineReset() {
        generation += 1
        players.removeAll()
        state = .idle
        lastRetry = -.infinity
        startIfNeeded()
    }

    private func engineStopped() {
        generation += 1
        players.removeAll()
        state = .idle
        // Do not repeatedly restart during a call or other interruption.
        // A subsequent active game event can retry.
    }

    private func transient(_ intensity: Float, _ sharpness: Float, time: Double = 0) -> CHHapticEvent {
        CHHapticEvent(eventType: .hapticTransient, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
        ], relativeTime: time)
    }

    private func preparePlayers() throws {
        guard let engine else { return }
        var prepared: [Cue: any CHHapticPatternPlayer] = [:]
        func make(_ events: [CHHapticEvent], curves: [CHHapticParameterCurve] = []) throws -> any CHHapticPatternPlayer {
            let pattern = try CHHapticPattern(events: events, parameterCurves: curves)
            return try engine.makePlayer(with: pattern)
        }
        prepared[.grab] = try make([transient(0.38,0.70)])
        prepared[.damage] = try make([transient(1,0.22), transient(0.78,0.35,time: 0.065)])
        for level in 0...5 {
            let sharpness = 0.42 + Float(level)*0.065
            prepared[.release(level)] = try make([transient(JuiceTuning.throwIntensity(level: level), sharpness)])
        }
        prepared[.pop(0)] = try make([transient(0.82,0.42), transient(0.55,0.55,time: 0.025)])
        for level in 1...2 {
            let intensity: Float = level == 1 ? 0.92 : 1
            let duration = level == 1 ? 0.080 : 0.120
            let tail = CHHapticEvent(eventType: .hapticContinuous, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity*0.56),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.25)
            ], relativeTime: 0.018, duration: duration)
            let curve = CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [
                .init(relativeTime: 0, value: 1),
                .init(relativeTime: duration, value: 0)
            ], relativeTime: 0.018)
            prepared[.pop(level)] = try make([transient(intensity,0.75), tail], curves: [curve])
        }
        players = prepared
    }

    private func play(_ cue: Cue) {
        guard supported, wantsActive else { return }
        guard state == .running, let player = players[cue] else {
            startIfNeeded()
            return
        }
        do {
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // The hardware may be unavailable mid-session. Never stop gameplay.
            stopEngine()
        }
    }
}
