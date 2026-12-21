import Foundation

/// A single decision for the two independent channels across SwiftUI transitions.
struct AudioPlayback: Equatable, Sendable {
    enum Music: Equatable, Sendable { case play, pause, stop }

    let music: Music
    let effects: Bool
    let roundActive: Bool
    /// Result cues are permitted to finish, without re-enabling any gameplay audio.
    let resultEffects: Bool

    init(active: Bool, inGame: Bool, paused: Bool, gameOver: Bool,
         musicEnabled: Bool, effectsEnabled: Bool) {
        let ended = inGame && gameOver
        let audible = active && !(inGame && paused) && !ended
        roundActive = audible && inGame
        effects = roundActive && effectsEnabled
        resultEffects = active && ended && effectsEnabled
        if ended {
            music = .stop
        } else {
            music = audible && musicEnabled ? .play : .pause
        }
    }
}

enum TapSound {
    static func waveform() -> Data {
        let rate = 44_100
        let frames = rate / 12
        var data = Data()
        func write<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        write(UInt32(36 + frames * 2))
        data.append(contentsOf: "WAVEfmt ".utf8)
        write(UInt32(16))
        write(UInt16(1))
        write(UInt16(1))
        write(UInt32(rate))
        write(UInt32(rate * 2))
        write(UInt16(2))
        write(UInt16(16))
        data.append(contentsOf: "data".utf8)
        write(UInt32(frames * 2))
        for i in 0..<frames {
            let t = Double(i) / Double(rate)
            let body = sin(2 * Double.pi * (680 * t - 2350 * t * t)) * exp(-64 * t)
            let snap = sin(2 * Double.pi * 1960 * t) * exp(-165 * t)
            let envelope = min(1, t * 1800, Double(frames - i) / 110)
            write(Int16(32_000 * envelope * (0.70 * body + 0.30 * snap)))
        }
        return data
    }
}

extension DifficultyProfile.Stage {
    var effectRate: Double {
        switch self {
        case .opening: 1
        case .medium: 0.94
        case .hard: 0.88
        }
    }
}

/// Retiming PCM samples without time stretching changes pitch and duration together.
/// Only the two rate fields of an in-memory copy change. Never write to the bundle.
enum EffectPitch {
    static func retimed(_ wave: Data, rate: Double) -> Data? {
        guard rate > 0, rate <= 1.1, rate != 1, wave.count >= 44,
              wave.starts(with: "RIFF".utf8), wave[8..<12].elementsEqual("WAVE".utf8) else { return nil }
        func word(_ index: Int) -> Int {
            Int(wave[index]) + (Int(wave[index + 1]) << 8)
        }
        func longWord(_ index: Int) -> Int {
            word(index) + (word(index + 2) << 16)
        }
        var offset = 12
        while offset + 8 <= wave.count {
            let length = longWord(offset + 4)
            let start = offset + 8
            guard start + length <= wave.count else { return nil }
            if wave[offset..<(offset + 4)].elementsEqual("fmt ".utf8) {
                guard length >= 16, [1, 3, 65534].contains(word(start)) else { return nil }
                let frequency = Int((Double(longWord(start + 4)) * rate).rounded())
                let bytesPerSecond = frequency * word(start + 12)
                guard frequency > 0, bytesPerSecond > 0, bytesPerSecond <= Int(UInt32.max) else { return nil }
                var result = wave
                for i in 0..<4 {
                    result[start + 4 + i] = UInt8(truncatingIfNeeded: frequency >> (8 * i))
                    result[start + 8 + i] = UInt8(truncatingIfNeeded: bytesPerSecond >> (8 * i))
                }
                return result
            }
            offset = start + length + length % 2
        }
        return nil
    }
}
