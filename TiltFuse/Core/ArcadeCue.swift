import Foundation

/// Original, short arcade accents. Render in memory once; no bundled audio
/// files, private system sound IDs, or network resources are needed.
enum ArcadeCue: CaseIterable, Hashable, Sendable {
    case grab, crossBlast, damage, levelUp, stageUp, fever
    case countdown, gameOver, newRecord, start

    case toss, land, flyIn, danger, freeze
    case thaw, paint, frenzyOn, frenzyOff, timeAdded
    case mission, star, checkIn, themeUnlock, colorUnlock
    case assemble, pause, resume, dailyComplete

    case beatLift, beatSet, beatReturn, beatDeal
    case beatLine, beatDouble, beatBurst, beatCombo2, beatCombo3, beatCombo4
    case beatPerfect, beatRecord, beatEnd

    var blockBeat: Bool {
        switch self {
        case .beatLift, .beatSet, .beatReturn, .beatDeal, .beatLine, .beatDouble, .beatBurst,
             .beatCombo2, .beatCombo3, .beatCombo4, .beatPerfect, .beatRecord, .beatEnd: true
        default: false
        }
    }

    // One attack and at most one accent. The placement sound is built into the sweep.
    static func beatFeedback(lines: Int, combo: Int, empty: Bool, record: Bool,
                             ended: Bool, refill: Bool) -> [Self] {
        let attack: Self = lines >= 3 ? .beatBurst : (lines == 2 ? .beatDouble : (lines == 1 ? .beatLine : .beatSet))
        if ended { return [attack, .beatEnd] }
        if empty && lines > 0 { return [attack, .beatPerfect] }
        if record { return [attack, .beatRecord] }
        if combo >= 2 && lines > 0 {
            return [attack, combo == 2 ? .beatCombo2 : (combo == 3 ? .beatCombo3 : .beatCombo4)]
        }
        return refill ? [attack, .beatDeal] : [attack]
    }

    // These sounds can play in menus and across round transitions.
    var interface: Bool {
        switch self {
        case .mission, .star, .checkIn, .themeUnlock, .assemble, .pause, .resume: true
        default: blockBeat
        }
    }

    var gain: Float {
        switch self {
        case .beatLift: 0.25
        case .beatSet: 0.49
        case .beatReturn: 0.30
        case .beatDeal: 0.29
        case .beatLine, .beatDouble, .beatBurst: 0.48
        case .beatCombo2, .beatCombo3, .beatCombo4: 0.36
        case .beatPerfect, .beatRecord, .beatEnd: 0.43
        case .toss: 0.39
        case .land: 0.41
        case .flyIn: 0.38
        case .danger: 0.4
        case .freeze: 0.51
        case .thaw: 0.49
        case .paint: 0.49
        case .frenzyOn: 0.51
        case .frenzyOff: 0.35
        case .timeAdded: 0.48
        case .mission: 0.43
        case .star: 0.35
        case .checkIn: 0.41
        case .themeUnlock: 0.48
        case .colorUnlock: 0.43
        case .assemble: 0.39
        case .pause: 0.37
        case .resume: 0.37
        case .dailyComplete: 0.53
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
        case .levelUp, .stageUp, .fever, .newRecord, .start, .colorUnlock, .dailyComplete,
             .mission, .star, .checkIn, .themeUnlock: true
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

    private static func sweep(_ strength: Int) -> [Note] {
        var result = [Note(0, 0.19, 225, 0.80, to: 80, shimmer: 0.24, noise: 0.12),
                      Note(0, 0.078, 1790, 0.48, to: 665, noise: 0.20)]
        for n in 0..<strength {
            let start = Double(n) * 0.047 + 0.012
            let base = 460.0 + 172.0 * Double(n)
            result.append(Note(start, 0.215, base, 0.52, to: base * 3.4, shimmer: 0.17, noise: 0.32, decay: 2.8))
            result.append(Note(start + 0.082, 0.182, base * 2, 0.26, to: base * 2.02, decay: 4.3))
        }
        return result
    }

    private static func glint(_ base: Double) -> [Note] {
        [Note(0.052, 0.23, base, 0.57, shimmer: 0.29, decay: 3.8),
         Note(0.112, 0.24, base * 1.5, 0.47, to: base * 1.51, decay: 3.4)]
    }

    private var notes: [Note] {
        switch self {
        case .beatLift:
            [Note(0, 0.082, 430, 0.69, to: 1010, shimmer: 0.16, noise: 0.05, decay: 3.3),
             Note(0.006, 0.055, 1870, 0.24, to: 1500)]
        case .beatSet:
            [Note(0, 0.108, 264, 0.83, to: 105, shimmer: 0.22, noise: 0.08, decay: 4.6),
             Note(0, 0.054, 1540, 0.38, to: 690, noise: 0.19),
             Note(0.017, 0.096, 525, 0.31, to: 460, decay: 4)]
        case .beatReturn:
            [Note(0, 0.124, 615, 0.58, to: 194, noise: 0.07, decay: 3),
             Note(0.065, 0.073, 310, 0.27, to: 414)]
        case .beatDeal:
            [Note(0.018, 0.081, 390, 0.54, to: 860, noise: 0.21),
             Note(0.068, 0.082, 550, 0.51, to: 1150, noise: 0.18),
             Note(0.118, 0.095, 790, 0.49, to: 1680, noise: 0.15)]
        case .beatLine, .beatDouble, .beatBurst:
            Self.sweep(self == .beatLine ? 1 : (self == .beatDouble ? 2 : 3))
        case .beatCombo2, .beatCombo3, .beatCombo4:
            Self.glint(self == .beatCombo2 ? 740 : (self == .beatCombo3 ? 988 : 1245))
        case .beatPerfect:
            [Note(0.06, 0.36, 225, 0.51, to: 455, shimmer: 0.35, decay: 3),
             Note(0.135, 0.41, 1110, 0.54, to: 1114, shimmer: 0.24, decay: 3.4),
             Note(0.195, 0.39, 1662, 0.39, to: 1670, decay: 3.2),
             Note(0.267, 0.43, 2218, 0.26, noise: 0.08, decay: 3)]
        case .beatRecord:
            [Note(0.043, 0.185, 540, 0.51, to: 1630, noise: 0.16, decay: 2),
             Note(0.157, 0.39, 1318, 0.51, shimmer: 0.35, decay: 3.6),
             Note(0.179, 0.34, 1977, 0.35, decay: 3.1)]
        case .beatEnd:
            [Note(0.08, 0.25, 405, 0.6, to: 187, shimmer: 0.09, decay: 3),
             Note(0.235, 0.41, 234, 0.58, to: 106, noise: 0.07, decay: 3.8)]
        case .toss:
            [Note(0, 0.145, 330, 0.62, to: 980, shimmer: 0.04, noise: 0.86, decay: 2.3),
             Note(0.028, 0.085, 510, 0.24, to: 1300, shimmer: 0.1, noise: 0.65, decay: 3)]
        case .land:
            [Note(0, 0.114, 186, 0.75, to: 92, shimmer: 0.19, noise: 0.2, decay: 6),
             Note(0.004, 0.063, 495, 0.23, to: 250, shimmer: 0.14, noise: 0.1, decay: 8)]
        case .flyIn:
            [Note(0, 0.18, 560, 0.6, to: 925, shimmer: 0.23, noise: 0.08, decay: 3),
             Note(0.064, 0.19, 1380, 0.35, to: 1550, shimmer: 0.16, noise: 0, decay: 4)]
        case .danger:
            [Note(0, 0.135, 415, 0.68, to: 370, shimmer: 0.1, noise: 0, decay: 3),
             Note(0.156, 0.165, 415, 0.63, to: 350, shimmer: 0.12, noise: 0, decay: 4)]
        case .freeze:
            [Note(0, 0.41, 520, 0.43, to: 1980, shimmer: 0.11, noise: 0.82, decay: 2.2),
             Note(0.022, 0.21, 1420, 0.4, to: 1440, shimmer: 0.28, noise: 0.12, decay: 4),
             Note(0.081, 0.31, 2110, 0.42, to: 2130, shimmer: 0.25, noise: 0.08, decay: 5),
             Note(0.14, 0.34, 2850, 0.31, to: 2920, shimmer: 0.24, noise: 0.05, decay: 5),
             Note(0.205, 0.22, 3450, 0.2, to: 3460, shimmer: 0.21, noise: 0.03, decay: 5)]
        case .thaw:
            [Note(0, 0.106, 850, 0.72, to: 170, shimmer: 0.16, noise: 0.68, decay: 6),
             Note(0.043, 0.11, 3120, 0.45, to: 1690, shimmer: 0.18, noise: 0.4, decay: 7),
             Note(0.094, 0.15, 2030, 0.52, to: 1430, shimmer: 0.34, noise: 0.14, decay: 5),
             Note(0.17, 0.17, 2570, 0.26, to: 1750, shimmer: 0.22, noise: 0.05, decay: 5)]
        case .paint:
            [Note(0, 0.29, 196, 0.65, to: 680, shimmer: 0.25, noise: 0.07, decay: 2.6),
             Note(0.083, 0.3, 392, 0.52, to: 1319, shimmer: 0.16, noise: 0.03, decay: 3),
             Note(0.19, 0.21, 1175, 0.4, to: 784, shimmer: 0.15, noise: 0, decay: 4)]
        case .frenzyOn:
            [Note(0, 0.21, 110, 0.65, to: 220, shimmer: 0.23, noise: 0.2, decay: 4),
             Note(0.04, 0.23, 293, 0.58, to: 586, shimmer: 0.39, noise: 0.04, decay: 3),
             Note(0.113, 0.22, 440, 0.59, to: 880, shimmer: 0.3, noise: 0.04, decay: 3),
             Note(0.212, 0.32, 880, 0.52, to: 1760, shimmer: 0.3, noise: 0.08, decay: 4)]
        case .frenzyOff:
            [Note(0, 0.21, 880, 0.58, to: 440, shimmer: 0.18, noise: 0.03, decay: 3),
             Note(0.08, 0.25, 440, 0.49, to: 220, shimmer: 0.13, noise: 0.06, decay: 3.5)]
        case .timeAdded:
            [Note(0, 0.06, 1240, 0.69, to: 580, shimmer: 0.07, noise: 0.3, decay: 5),
             Note(0.07, 0.065, 1660, 0.7, to: 870, shimmer: 0.1, noise: 0.2, decay: 5),
             Note(0.142, 0.19, 988, 0.58),
             Note(0.203, 0.26, 1480, 0.59)]
        case .mission:
            [Note(0, 0.125, 523, 0.53),
             Note(0.068, 0.15, 659, 0.55),
             Note(0.136, 0.19, 784, 0.55)]
        case .star:
            [Note(0, 0.122, 1568, 0.61),
             Note(0.044, 0.198, 2349, 0.41)]
        case .checkIn:
            [Note(0, 0.135, 440, 0.6, to: 523, shimmer: 0.2, noise: 0.01, decay: 4),
             Note(0.105, 0.194, 659, 0.61)]
        case .themeUnlock:
            [Note(0, 0.16, 587, 0.53),
             Note(0.086, 0.2, 740, 0.53),
             Note(0.172, 0.23, 880, 0.56),
             Note(0.258, 0.37, 1175, 0.6, to: 1175, shimmer: 0.32, noise: 0, decay: 3.2)]
        case .colorUnlock:
            [Note(0, 0.14, 658, 0.53, to: 780),
             Note(0.085, 0.17, 988, 0.51),
             Note(0.16, 0.23, 1318, 0.44)]
        case .assemble:
            [Note(0, 0.12, 268, 0.57, to: 196, shimmer: 0.15, noise: 0.09, decay: 5),
             Note(0.118, 0.13, 419, 0.56, to: 294, shimmer: 0.2, noise: 0.09, decay: 5),
             Note(0.26, 0.18, 588, 0.57, to: 440, shimmer: 0.19, noise: 0.08, decay: 5),
             Note(0.29, 0.3, 880, 0.42)]
        case .pause:
            [Note(0, 0.13, 659, 0.6),
             Note(0.082, 0.17, 440, 0.65)]
        case .resume:
            [Note(0, 0.11, 440, 0.55),
             Note(0.076, 0.17, 659, 0.63)]
        case .dailyComplete:
            [Note(0, 0.16, 523, 0.56),
             Note(0.107, 0.19, 698, 0.54),
             Note(0.214, 0.2, 880, 0.58),
             Note(0.321, 0.19, 1047, 0.6),
             Note(0.428, 0.39, 1397, 0.55)]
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

/// Cue filters use unpaused time. Hysteresis prevents a stack rocking near
/// the line or a bouncing tile from becoming a stream of repeated sounds.
struct PhysicsCueGate {
    private var lastFloor = -Double.infinity
    private var lastWarning = -Double.infinity
    private var armed = true

    mutating func landing(speed: Double, time: Double) -> Bool {
        guard speed >= 95, time - lastFloor >= 0.16 else { return false }
        lastFloor = time
        return true
    }

    mutating func danger(clearance: Double, time: Double) -> Bool {
        if clearance > 52 { armed = true }
        guard armed, clearance <= 32, time - lastWarning >= 6 else { return false }
        armed = false
        lastWarning = time
        return true
    }
}
