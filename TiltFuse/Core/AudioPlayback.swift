import Foundation

/// A single decision for the two independent channels across SwiftUI transitions.
struct AudioPlayback: Equatable, Sendable {
    enum Music: Equatable, Sendable { case play, pause, stop }

    let music: Music
    let effects: Bool

    init(active: Bool, inGame: Bool, paused: Bool, gameOver: Bool,
         musicEnabled: Bool, effectsEnabled: Bool) {
        let ended = inGame && gameOver
        let audible = active && !(inGame && paused) && !ended
        effects = audible && inGame && effectsEnabled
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
