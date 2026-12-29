import AVFoundation

/// Prewarmed in-memory players owned by the audio consumer. Scheduled melodic accents
/// share a single lane; short tactile cues may overlap with the existing
/// glass/combos without replacing their tails.
final class ArcadeCueBank {
    private var players: [ArcadeCue: AVAudioPlayer] = [:]
    private var ends: [ArcadeCue: TimeInterval] = [:]
    private var melodyReadyAt: TimeInterval = 0
    private var prepared = false
    private var beatReady = false

    private let interface: Bool

    init(interface: Bool = false) { self.interface = interface }

    func prepare() {
        guard !prepared else { return }
        prepared = true
        load(ArcadeCue.allCases.filter { $0.interface == interface && !$0.blockBeat && !$0.chainSound })
    }

    private var chainReady = false
    func prepareChain() {
        guard interface && !chainReady else { return }
        chainReady = true
        load(ArcadeCue.allCases.filter { $0.chainSound })
    }

    func prepareBeat() {
        guard interface && !beatReady else { return }
        beatReady = true
        load(ArcadeCue.allCases.filter { $0.blockBeat })
    }

    private func load(_ cues: [ArcadeCue]) {
        for cue in cues {
            guard let player = try? AVAudioPlayer(data: cue.waveform()) else { continue }
            if cue == .toss { player.enableRate = true }
            _ = player.prepareToPlay()
            players[cue] = player
        }
    }

    func play(_ cue: ArcadeCue, volume: Float, strength: Float = 1) {
        guard volume > 0, let player = players[cue] else { return }
        // The output-device clock can reset to zero during silence (for
        // example with music muted). Gate repeats by monotonic uptime instead.
        let now = ProcessInfo.processInfo.systemUptime
        // Also cover scheduled-but-not-yet-playing voices.
        guard !player.isPlaying, (ends[cue] ?? 0) <= now else { return }
        let scheduled = cue.melodic ? max(now, melodyReadyAt) : now
        // Under heavy play, don't build a queue of outdated level-up jingles.
        // A one-off record or Fever may wait a little longer than a normal level.
        let maxWait = cue == .levelUp || cue == .start ? 0.45 : 1.10
        guard scheduled - now <= maxWait else { return }

        player.currentTime = 0
        let amount = min(1, max(0, strength))
        if cue == .toss { player.rate = 0.82 + amount * 0.38 }
        player.volume = cue.gain * min(1, max(0, volume)) * amount
        let played: Bool
        if scheduled > now + 0.01 {
            played = player.play(atTime: player.deviceCurrentTime + scheduled - now)
        } else {
            played = player.play()
        }
        guard played else { return }
        let end = scheduled + player.duration
        ends[cue] = end
        if cue.melodic { melodyReadyAt = end + 0.025 }
    }

    func updateVolume(_ volume: Float) {
        let clamped = min(1, max(0, volume))
        if clamped == 0 {
            stop()
        } else {
            for (cue, player) in players where ends[cue] != nil { player.volume = cue.gain * clamped }
        }
    }

    func stop(keeping keep: Set<ArcadeCue> = []) {
        for cue in ends.keys where !keep.contains(cue) {
            guard let player = players[cue] else { continue }
            player.stop()
            player.currentTime = 0
        }
        ends = ends.filter { keep.contains($0.key) }
        melodyReadyAt = 0
    }
}
