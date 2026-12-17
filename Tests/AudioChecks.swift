import AVFoundation
import Foundation

enum AudioChecks {
    static func run() {
        for name in ["combo", "whoosh"] {
            let url = URL(fileURLWithPath: "TiltFuse/Resources/\(name).wav")
            let file = try! AVAudioFile(forReading: url)
            precondition(file.length > 0)
        }
        let opening = DifficultyProfile.at(elapsed: 0).stage.effectRate
        let medium = DifficultyProfile.at(elapsed: 200).stage.effectRate
        let hard = DifficultyProfile.at(elapsed: 800).stage.effectRate
        precondition(opening == 1 && medium < opening && hard < medium)
        precondition(EffectPitch.retimed(Data(), rate: medium) == nil)
        let click = TapSound.waveform()
        precondition(click.count == 44 + 2 * (44_100 / 12))
        precondition(click.starts(with: "RIFF".utf8) && click.dropFirst(44).contains { $0 != 0 })
        checkMusicAsset()
        checkPlayback()

        // Check the provided RIFF file, including optional metadata chunks.
        let bytes = Array(try! Data(contentsOf: URL(fileURLWithPath: "TiltFuse/Resources/glass.wav")))
        func u16(_ i: Int) -> Int { Int(bytes[i]) | Int(bytes[i+1]) << 8 }
        func u32(_ i: Int) -> Int { u16(i) | u16(i+2) << 16 }
        func tag(_ i: Int) -> String { String(decoding: bytes[i..<i+4], as: UTF8.self) }
        precondition(bytes.count == 262_240 && tag(0) == "RIFF" && tag(8) == "WAVE")
        precondition(u32(4) == bytes.count - 8)
        let original = Data(bytes)
        precondition(EffectPitch.retimed(original, rate: opening) == nil)
        var offset = 12
        var formatFound = false
        var samplesFound = false
        while offset + 8 <= bytes.count {
            let length = u32(offset+4)
            let start = offset+8
            precondition(start+length <= bytes.count)
            if tag(offset) == "fmt " {
                precondition(length >= 16)
                precondition(u16(start)==1 && u16(start+2)==2 && u32(start+4)==44_100 && u16(start+14)==16)
                for rate in [medium, hard] {
                    guard let adjusted = EffectPitch.retimed(original, rate: rate) else {
                        preconditionFailure("Missing PCM")
                    }
                    let frequency = Int(adjusted[start + 4]) + (Int(adjusted[start + 5]) << 8)
                    precondition(frequency == Int((44_100 * rate).rounded()))
                    precondition(adjusted.prefix(start + 4) == original.prefix(start + 4))
                    precondition(adjusted.dropFirst(start + 12) == original.dropFirst(start + 12))
                }
                formatFound = true
            } else if tag(offset) == "data" {
                precondition(length == 261_072)
                samplesFound = true
            }
            offset = start + length + length % 2
        }
        precondition(formatFound && samplesFound)
        print("PASS original 1.48-second stereo PCM glass.wav")
    }

    private static func checkMusicAsset() {
        let url = URL(fileURLWithPath: "TiltFuse/Resources/bgm-32s.wav")
        guard let file = try? AVAudioFile(forReading: url) else {
            preconditionFailure("Unable to decode bgm-32s.wav")
        }
        let format = file.processingFormat
        let duration = Double(file.length) / format.sampleRate
        precondition(abs(duration - 32) < 0.05 && format.channelCount > 0)
        print("PASS bgm-32s.wav: \(duration) seconds, \(format.sampleRate) Hz, \(format.channelCount) channels")
    }

    private static func checkPlayback() {
        func state(active: Bool = true, inGame: Bool = true, paused: Bool = false,
                   over: Bool = false, music: Bool = true, effects: Bool = true) -> AudioPlayback {
            AudioPlayback(active: active, inGame: inGame, paused: paused, gameOver: over,
                          musicEnabled: music, effectsEnabled: effects)
        }
        let menu = state(inGame: false)
        precondition(menu.music == .play && !menu.effects)
        precondition(state(inGame: false, music: false).music == .pause)
        precondition(state().music == .play && state().effects)
        precondition(state(music: false).music == .pause && state(music: false).effects)
        precondition(state(effects: false).music == .play && !state(effects: false).effects)
        precondition(state(paused: true).music == .pause && !state(paused: true).effects)
        precondition(state(active: false).music == .pause && !state(active: false).effects)
        precondition(state(over: true).music == .stop && !state(over: true).effects)
        precondition(state(inGame: false, over: true).music == .play)
        print("PASS independent audio preferences, menu, active play, pause, background and game over")
    }
}
