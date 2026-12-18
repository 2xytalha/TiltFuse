import Foundation

/// Original, short arcade accents. Render in memory once; no bundled audio
/// files, private system sound IDs, or network resources are needed.
enum ArcadeCue: CaseIterable, Hashable, Sendable {
    case grab, crossBlast, damage, levelUp, stageUp, fever
    case countdown, gameOver, newRecord, start

    var gain: Float {
        switch self {
        case .grab: 0.32
        case .crossBlast: 0.42
        case .damage: 0.55
        case .levelUp: 0.48
        case .stageUp: 0.62
        case .fever: 0.58
        case .countdown: 0.42
        case .gameOver: 0.65
        case .newRecord: 0.56
        case .start: 0.48
        }
    }

    /// Keep celebratory melodies sequential rather than playing competing
    /// tunes on top of each other. Impacts and timer clicks have their own lane.
    var melodic: Bool {
        switch self {
        case .levelUp, .stageUp, .fever, .newRecord, .start: true
        default: false
        }
    }

    private struct Note {
        let offset: Double
        let length: Double
        let from: Double
        let to: Double
        let amplitude: Double
        let shimmer: Double
        let noise: Double
        let decay: Double

        init(_ offset: Double, _ length: Double, _ from: Double, _ amplitude: Double,
             to: Double? = nil, shimmer: Double = 0.18, noise: Double = 0,
             decay: Double = 5) {
            self.offset = offset
            self.length = length
            self.from = from
            self.to = to ?? from
            self.amplitude = amplitude
            self.shimmer = shimmer
            self.noise = noise
            self.decay = decay
        }
    }

    private var notes: [Note] {
        switch self {
        case .grab:
            // A compact, tactile little click, distinct from the menu sound.
            [Note(0, 0.066, 740, 0.76, to: 370, shimmer: 0.24, noise: 0.06, decay: 8)]
        case .crossBlast:
            // Bright accelerating energy sweep over a short low-frequency tap.
            [Note(0, 0.27, 400, 0.65, to: 1750, shimmer: 0.24, noise: 0.26, decay: 2.6),
             Note(0.018, 0.15, 145, 0.21, to: 78, decay: 6)]
        case .damage:
            [Note(0, 0.22, 230, 0.77, to: 100, shimmer: 0.12, noise: 0.09, decay: 3.5)]
        case .levelUp:
            [Note(0, 0.14, 523.25, 0.64),
             Note(0.095, 0.19, 783.99, 0.74)]
        case .stageUp:
            [Note(0, 0.17, 392, 0.60),
             Note(0.11, 0.20, 523.25, 0.67),
             Note(0.23, 0.20, 659.25, 0.70),
             Note(0.35, 0.28, 1046.50, 0.72, shimmer: 0.28)]
        case .fever:
            [Note(0, 0.12, 659.25, 0.66),
             Note(0.075, 0.12, 783.99, 0.66),
             Note(0.15, 0.15, 1046.50, 0.72),
             Note(0.25, 0.24, 1318.51, 0.74, shimmer: 0.28)]
        case .countdown:
            // A quiet time marker, not a notification or alarm sound.
            [Note(0, 0.095, 980, 0.74, shimmer: 0.08, decay: 6)]
        case .gameOver:
            // Leave room for the final damage impact before the descending cue.
            [Note(0.13, 0.24, 523.25, 0.68, shimmer: 0.10),
             Note(0.31, 0.25, 392, 0.66, shimmer: 0.10),
             Note(0.49, 0.36, 261.63, 0.74, shimmer: 0.10, decay: 3)]
        case .newRecord:
            [Note(0, 0.13, 523.25, 0.64),
             Note(0.085, 0.13, 659.25, 0.66),
             Note(0.17, 0.16, 783.99, 0.70),
             Note(0.28, 0.28, 1046.50, 0.74, shimmer: 0.30)]
        case .start:
            [Note(0, 0.14, 392, 0.62),
             Note(0.09, 0.14, 523.25, 0.67),
             Note(0.18, 0.22, 783.99, 0.73)]
        }
    }

    static let sampleRate = 44_100

    func waveform() -> Data {
        let pattern = notes
        let rate = Double(Self.sampleRate)
        let duration = pattern.map { $0.offset + $0.length }.max() ?? 0
        let frames = Int((duration * rate).rounded(.up)) + 1
        var samples = [Double](repeating: 0, count: frames)
        var seed: UInt32 = 0x43C2_914B
        for note in pattern {
            let start = Int((note.offset * rate).rounded())
            let length = max(1, Int((note.length * rate).rounded()))
            var filteredNoise = 0.0
            for i in 0..<length where start + i < frames {
                let t = Double(i) / rate
                let progress = min(1, t / note.length)
                let phase = 2 * Double.pi * (note.from * t + (note.to - note.from) * t * progress * 0.5)
                let tone = sin(phase) * (1 - note.shimmer) + sin(phase * 2.03) * note.shimmer
                seed = seed &* 1_664_525 &+ 1_013_904_223
                let white = Double(seed >> 8) / 8_388_607.5 - 1
                filteredNoise += 0.18 * (white - filteredNoise)
                let transient = white * 0.22 + filteredNoise * 0.78
                let attack = min(1, t / 0.004)
                let release = min(1, Double(length - 1 - i) / (rate * 0.018))
                let envelope = attack * release * exp(-note.decay * progress)
                samples[start + i] += note.amplitude * envelope *
                    (tone * (1 - note.noise) + transient * note.noise)
            }
        }
        // Avoid PCM clipping even when adjacent notes overlap. Never amplify
        // naturally quiet cues just to fill the available range.
        let peak = samples.reduce(0.0) { max($0, abs($1)) }
        let normalization = min(1, 0.88 / max(0.001, peak))
        var data = Data(capacity: 44 + 2 * frames)
        func write<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: "RIFF".utf8)
        write(UInt32(36 + frames * 2))
        data.append(contentsOf: "WAVEfmt ".utf8)
        write(UInt32(16))
        write(UInt16(1))
        write(UInt16(1))
        write(UInt32(Self.sampleRate))
        write(UInt32(Self.sampleRate * 2))
        write(UInt16(2))
        write(UInt16(16))
        data.append(contentsOf: "data".utf8)
        write(UInt32(frames * 2))
        for sample in samples {
            write(Int16((32_767 * normalization * sample).rounded()))
        }
        return data
    }
}

/// Per-round notifications depend on game events, not render callbacks.
struct RoundCueSignals: Sendable, Codable {
    private var celebratedRecord = false
    private var countdownSeconds: Set<Int> = []

    mutating func record(beaten: Bool) -> ArcadeCue? {
        guard beaten, !celebratedRecord else { return nil }
        celebratedRecord = true
        return .newRecord
    }

    mutating func countdown(from previous: Int, to next: Int) -> ArcadeCue? {
        if next > 5 {
            countdownSeconds.removeAll(keepingCapacity: true)
            return nil
        }
        guard next < previous, (1...5).contains(next),
              countdownSeconds.insert(next).inserted else { return nil }
        return .countdown
    }

    static func progression(from previous: DifficultyProfile, to next: DifficultyProfile,
                            mode: GameMode) -> ArcadeCue? {
        guard mode == .endless, next.level > previous.level else { return nil }
        return previous.stage == next.stage ? .levelUp : .stageUp
    }

    static func feverCompleted(from previous: BlitzRound, to next: BlitzRound) -> Bool {
        previous.fever == BlitzRound.feverTarget - 1 &&
            next.fever == 0 && next.bonusSeconds > previous.bonusSeconds
    }
}
