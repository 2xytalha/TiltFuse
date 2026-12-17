import AVFoundation

/// A pool warmed before gameplay. Ambient audio respects the silent switch.
@MainActor
final class GlassAudioController {
    private var voices: [AVAudioPlayer] = []
    private var active = false
    private var cursor = 0

    func resume() {
        guard !active else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [])
            try session.setActive(true)
            if voices.isEmpty {
                guard let url = Bundle.main.url(forResource: "glass", withExtension: "wav") else { return }
                voices = try (0..<JuiceTuning.audioVoiceCapacity).map { _ in
                    try AVAudioPlayer(contentsOf: url)
                }
            }
            active = true
            for voice in voices { _ = voice.prepareToPlay() }
        } catch {
            active = false
        }
    }

    func suspend() {
        active = false
        stopPlayers()
    }

    func stopPlayers() {
        for voice in voices {
            voice.stop()
            voice.currentTime = 0
            if active { _ = voice.prepareToPlay() }
        }
        cursor = 0
    }

    func pop() {
        guard active, !voices.isEmpty else { return }
        var idleIndex: Int?
        var playingCount = 0
        for offset in voices.indices {
            let index = (cursor + offset) % voices.count
            if voices[index].isPlaying {
                playingCount += 1
            } else if idleIndex == nil {
                idleIndex = index
            }
        }
        // If saturated, leave the already-playing tails intact.
        guard let index = idleIndex else { return }
        let voice = voices[index]
        cursor = (index + 1) % voices.count
        voice.volume = Float(0.88 / Double(playingCount + 1).squareRoot())
        voice.currentTime = 0
        _ = voice.play()
    }
}
