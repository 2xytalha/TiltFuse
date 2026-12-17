import AVFoundation

/// Reusable players for the supplied glass.wav. No synthesized substitute.
/// Ambient audio respects the silent switch and mixes with existing audio.
@MainActor
final class GlassAudioController {
    private var voices: [AVAudioPlayer] = []
    private var active = false
    private var cursor = 0

    func resume() {
        guard !active else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
            if voices.isEmpty {
                guard let url = Bundle.main.url(forResource: "glass", withExtension: "wav") else { return }
                var prepared: [AVAudioPlayer] = []
                for _ in 0..<3 {
                    let player = try AVAudioPlayer(contentsOf: url)
                    player.volume = 0.94
                    _ = player.prepareToPlay()
                    prepared.append(player)
                }
                voices = prepared
            }
            active = true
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
        }
        cursor = 0
    }

    func pop() {
        guard active, !voices.isEmpty else { return }
        let index = (0..<voices.count).map { (cursor + $0) % voices.count }
            .first(where: { !voices[$0].isPlaying }) ?? cursor
        let voice = voices[index]
        cursor = (index + 1) % voices.count
        if voice.isPlaying { voice.stop() }
        let others = voices.filter { $0 !== voice && $0.isPlaying }
        let volume = Float(0.94 / Double(others.count + 1))
        for other in others { other.volume = volume }
        voice.volume = volume
        voice.currentTime = 0
        _ = voice.play()
    }
}
