import AVFoundation

@MainActor
final class AudioManager {
    private var music: AVAudioPlayer?
    private var voices: [AVAudioPlayer] = []
    private var effectsActive = false
    private var cursor = 0

    func apply(_ playback: AudioPlayback) {
        if !playback.effects { suspendEffects() }
        switch playback.music {
        case .stop:
            music?.stop()
            music?.currentTime = 0
        case .pause:
            music?.pause()
        case .play:
            break
        }

        guard playback.music == .play || playback.effects else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            if session.category != .ambient {
                try session.setCategory(.ambient, mode: .default, options: [])
            }
            try session.setActive(true)
        } catch {
            return
        }
        if playback.music == .play { playMusic() }
        if playback.effects { resumeEffects() }
    }

    private func playMusic() {
        if music == nil {
            guard let url = Bundle.main.url(forResource: "bgm-32s", withExtension: "wav"),
                  let player = try? AVAudioPlayer(contentsOf: url) else { return }
            player.numberOfLoops = -1
            player.volume = 0.32
            _ = player.prepareToPlay()
            music = player
        }
        if let music, !music.isPlaying { _ = music.play() }
    }

    private func resumeEffects() {
        guard !effectsActive else { return }
        if voices.isEmpty {
            guard let url = Bundle.main.url(forResource: "glass", withExtension: "wav") else { return }
            do {
                voices = try (0..<JuiceTuning.audioVoiceCapacity).map { _ in
                    try AVAudioPlayer(contentsOf: url)
                }
            } catch {
                return
            }
        }
        effectsActive = true
        for voice in voices { _ = voice.prepareToPlay() }
    }

    func suspend() {
        music?.pause()
        suspendEffects()
    }

    private func suspendEffects() {
        guard effectsActive else { return }
        effectsActive = false
        stopEffects()
    }

    func stopEffects() {
        for voice in voices {
            voice.stop()
            voice.currentTime = 0
            if effectsActive { _ = voice.prepareToPlay() }
        }
        cursor = 0
    }

    func pop() {
        guard effectsActive, !voices.isEmpty else { return }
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
