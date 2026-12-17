import Foundation

/// Short, original crystalline impacts. Generate once, off the physics path.
enum GlassShatterSynth {
    static let sampleRate = 24_000

    static func samples(level: Int) -> [Int16] {
        let strength = min(2, max(0, level))
        let duration = [0.18, 0.22, 0.27][strength]
        let count = Int(duration * Double(sampleRate))
        var state = UInt64(0x29E4A9) + UInt64(strength) * 7919
        var previousNoise = 0.0
        var result = [Int16]()
        result.reserveCapacity(count)
        let frequencies = [1730.0, 2813, 4379, 6337, 8093]
        let offsets = [0.0, 0.007, 0.017, 0.029, 0.047]
        for i in 0..<count {
            let t = Double(i) / Double(sampleRate)
            state = state &* 6_364_136_223_846_793_005 &+ 1
            let noise = Double((state >> 40) & 0xFFFFFF) / 8_388_608.0 - 1
            // High-passed noise supplies the brittle crack instead of a hiss.
            let crack = (noise - previousNoise) * 0.5 * exp(-t * 100)
            previousNoise = noise
            var ring = 0.0
            for j in frequencies.indices {
                let age = t - offsets[j] * (1 + Double(strength) * 0.12)
                guard age >= 0 else { continue }
                let envelope = min(1, age * 1600) * exp(-age * (26 + Double(j) * 8))
                let frequency = frequencies[j] * (1 + Double(strength) * 0.027)
                ring += sin(2 * Double.pi * frequency * age) * envelope * (0.19 - Double(j) * 0.023)
            }
            let impact = sin(2 * Double.pi * 397 * t) * exp(-t * 70) * 0.19
            let attack = min(1, t * 2400)
            let tail = min(1, max(0, (duration - t) * 80))
            let signal = (crack * 0.52 + ring + impact) * attack * tail
            let limited = max(-0.85, min(0.85, signal))
            result.append(Int16((limited * Double(Int16.max)).rounded()))
        }
        return result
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
