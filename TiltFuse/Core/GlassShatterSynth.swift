import Foundation

/// Short, original crystalline impacts. Generate once, off the physics path.
enum GlassShatterSynth {
    static let sampleRate = 44_100

    static func samples(level: Int) -> [Int16] {
        let strength = min(2, max(0, level))
        let duration = [0.23, 0.28, 0.34][strength]
        let count = Int(duration * Double(sampleRate))
        var state = UInt64(0x29E4A9) + UInt64(strength) * 7919
        var previousNoise = 0.0
        var lowNoise = 0.0
        var result = [Double]()
        result.reserveCapacity(count)
        // Inharmonic resonances and closely spaced, irregular fragment hits.
        let frequencies = [1547.0, 2381, 3623, 5189, 7411, 10223]
        let offsets = [0.0, 0.004, 0.013, 0.026, 0.043, 0.066]
        let crackOffsets = [0.0, 0.009, 0.021, 0.037, 0.058, 0.083]
        for i in 0..<count {
            let t = Double(i) / Double(sampleRate)
            state = state &* 6_364_136_223_846_793_005 &+ 1
            let noise = Double((state >> 40) & 0xFFFFFF) / 8_388_608.0 - 1
            lowNoise += (noise - lowNoise) * 0.23
            let bright = (noise - previousNoise) * 0.5
            let mids = noise - lowNoise
            previousNoise = noise
            var crackEnvelope = 0.0
            for j in crackOffsets.indices {
                let age = t - crackOffsets[j] * (1 + Double(strength) * 0.1)
                if age >= 0 {
                    crackEnvelope += min(1, age * 5000) * exp(-age * (175 + Double(j) * 24)) *
                        pow(0.72, Double(j))
                }
            }
            let crack = (bright * 0.70 + mids * 0.38) * crackEnvelope
            var ring = 0.0
            for j in frequencies.indices {
                let age = t - offsets[j] * (1 + Double(strength) * 0.1)
                guard age >= 0 else { continue }
                let envelope = min(1, age * 2800) * exp(-age * (31 + Double(j) * 6))
                let frequency = frequencies[j] * (1 + Double(strength) * 0.023)
                ring += sin(2 * Double.pi * frequency * age) * envelope * (0.24 - Double(j) * 0.026)
            }
            let body = (sin(2 * Double.pi * 260 * t) * 0.30 +
                        sin(2 * Double.pi * 617 * t) * 0.18) * exp(-t * 58)
            let attack = min(1, t * 3200)
            let tail = min(1, max(0, (duration - t) * 100))
            let signal = (crack * 0.95 + ring + body) * attack
            result.append(tanh(signal * 1.65) * tail)
        }
        // Equalize the three cues, keep 10% digital peak headroom and leave
        // room for the audio controller's bounded two-voice cascade mix.
        let peak = result.map { abs($0) }.max() ?? 1
        let gain = peak > 0 ? 0.90 / peak : 1
        return result.map { Int16(($0 * gain * Double(Int16.max)).rounded()) }
    }

    static func wav(level: Int) -> Data {
        let pcm = samples(level: level)
        var data = Data()
        func ascii(_ value: String) { data.append(contentsOf: value.utf8) }
        func u16(_ value: UInt16) {
            data.append(UInt8(truncatingIfNeeded: value))
            data.append(UInt8(truncatingIfNeeded: value >> 8))
        }
        func u32(_ value: UInt32) {
            u16(UInt16(truncatingIfNeeded: value))
            u16(UInt16(truncatingIfNeeded: value >> 16))
        }
        let byteCount = UInt32(pcm.count * 2)
        ascii("RIFF"); u32(36 + byteCount); ascii("WAVE")
        ascii("fmt "); u32(16); u16(1); u16(1)
        u32(UInt32(sampleRate)); u32(UInt32(sampleRate * 2)); u16(2); u16(16)
        ascii("data"); u32(byteCount)
        for sample in pcm { u16(UInt16(bitPattern: sample)) }
        return data
    }
}
