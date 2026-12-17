import AVFoundation

@MainActor
final class AudioManager {
    var musicVolume: Float = 0.32 { didSet { music?.volume = musicVolume } }
    var effectsVolume: Float = 1
    private var music: AVAudioPlayer?
    private var voices: [AVAudioPlayer] = []
    private var comboVoices: [AVAudioPlayer] = []
    private var whooshVoices: [AVAudioPlayer] = []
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
            player.volume = musicVolume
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
        if comboVoices.isEmpty { comboVoices = makePool("combo") }
        if whooshVoices.isEmpty { whooshVoices = makePool("whoosh") }
        effectsActive = true
        for voice in voices + comboVoices + whooshVoices { _ = voice.prepareToPlay() }
    }

    private func makePool(_ name: String) -> [AVAudioPlayer] {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return [] }
        return (0..<4).compactMap { _ in try? AVAudioPlayer(contentsOf: url) }
    }

    private func playAccent(_ pool: [AVAudioPlayer], volume: Float) {
        guard let player = pool.first(where: { !$0.isPlaying }) else { return }
        player.currentTime = 0
        player.volume = volume * effectsVolume
        _ = player.play()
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
        for voice in voices + comboVoices + whooshVoices {
            voice.stop()
            voice.currentTime = 0
            if effectsActive { _ = voice.prepareToPlay() }
        }
        cursor = 0
    }

    func pop(reward: MatchReward) {
        guard effectsActive, !voices.isEmpty else { return }
        if reward.combo { playAccent(comboVoices, volume: reward.boardClear ? 0.42 : 0.72) }
        if reward.boardClear { playAccent(whooshVoices, volume: 0.85) }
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
        let glassGain = reward.boardClear || reward.combo ? 0.48 : 0.88
        voice.volume = Float(glassGain / Double(playingCount + 1).squareRoot()) * effectsVolume
        voice.currentTime = 0
        _ = voice.play()
    }
}

/// Short, pre-rendered two-tone click. Its own voices stay available when
/// gameplay effects are suspended in the menus.
@MainActor
enum MenuTap {
    private static let voices: [AVAudioPlayer] = {
        let wave = TapSound.waveform()
        return (0..<3).compactMap { _ in
            guard let player = try? AVAudioPlayer(data: wave) else { return nil }
            _ = player.prepareToPlay()
            return player
        }
    }()

    static func prepare() { _ = voices }

    static func play(volume: Double) {
        guard volume > 0, let player = voices.first(where: { !$0.isPlaying }) else { return }
        player.volume = Float(min(1, volume))
        player.currentTime = 0
        _ = player.play()
    }
}
