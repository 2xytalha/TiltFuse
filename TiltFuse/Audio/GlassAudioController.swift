import AVFoundation

/// A small reusable AVAudioPlayer pool. The ambient category respects the
/// silent switch and mixes with the user's existing audio.
@MainActor
final class GlassAudioController {
    private var voices: [[AVAudioPlayer]] = []
    private var active = false

    func resume() {
        guard !active else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
            if voices.isEmpty {
                // Pre-generate and decode before the first match, not per pop.
                var prepared: [[AVAudioPlayer]] = []
                for level in 0...2 {
                    let sound = GlassShatterSynth.wav(level: level)
                    var pair: [AVAudioPlayer] = []
                    for _ in 0..<2 {
                        let player = try AVAudioPlayer(data: sound)
                        player.volume = 0.58
                        _ = player.prepareToPlay()
                        pair.append(player)
                    }
                    prepared.append(pair)
                }
                voices = prepared
            }
            active = true
        } catch {
            // Audio unavailability must never prevent playing the game.
            active = false
        }
    }

    func suspend() {
        active = false
        stopPlayers()
    }

    func stopPlayers() {
        for group in voices {
            for voice in group {
                voice.stop()
                voice.currentTime = 0
            }
        }
    }

    func pop(level: Int) {
        guard active, !voices.isEmpty else { return }
        let candidates = voices[min(2, max(0, level))]
        let voice = candidates.first(where: { !$0.isPlaying }) ?? candidates[0]
        // Limit overlapping impacts so a cascade cannot clip or overwhelm.
        let otherPlaying = voices.flatMap { $0 }.filter { $0 !== voice && $0.isPlaying }
        if otherPlaying.count >= 2 { otherPlaying[0].stop() }
        voice.currentTime = 0
        _ = voice.play()
    }
}
