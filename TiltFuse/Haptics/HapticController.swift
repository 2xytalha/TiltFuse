import CoreHaptics
import Foundation

/// A single engine for the entire game session. Game events never wait for hardware.
@MainActor
final class HapticController {
    private enum State { case idle, starting, running, stopping }
    private enum Cue: Hashable { case grab, release(Int), mediumPop, heavyPop, damage }

    private let supported = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    private var engine: CHHapticEngine?
    private var players: [Cue: any CHHapticPatternPlayer] = [:]
    private var state = State.idle
    private var wantsActive = false
    private var generation = 0
    private var restartAfterStop = false
    private var lastRetry = -Double.infinity

    var enabled = true {
        didSet { if !enabled { suspend() } }
    }

    func resume() {
        guard enabled else { return }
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
            case .mediumPop, .heavyPop, .damage: break
            }
        }
        play(level > 0 ? .heavyPop : .mediumPop)
    }

    private func startIfNeeded() {
        guard enabled, supported, wantsActive, state == .idle else { return }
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
        func make(_ events: [CHHapticEvent]) throws -> any CHHapticPatternPlayer {
            let pattern = try CHHapticPattern(events: events, parameters: [])
            return try engine.makePlayer(with: pattern)
        }
        prepared[.grab] = try make([transient(0.38,0.70)])
        prepared[.damage] = try make([transient(1,0.22), transient(0.78,0.35,time: 0.065)])
        for level in 0...5 {
            let sharpness = 0.42 + Float(level)*0.065
            prepared[.release(level)] = try make([transient(JuiceTuning.throwIntensity(level: level), sharpness)])
        }
        prepared[.mediumPop] = try make([transient(0.62, 0.45)])
        prepared[.heavyPop] = try make([transient(1, 0.36), transient(0.42, 0.62, time: 0.022)])
        players = prepared
    }

    private func play(_ cue: Cue) {
        guard enabled, supported, wantsActive else { return }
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
