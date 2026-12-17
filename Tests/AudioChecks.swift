import Foundation

enum AudioChecks {
    static func run() {
        var lastCount = 0
        for level in 0...2 {
            let pcm = GlassShatterSynth.samples(level: level)
            precondition(pcm.count > lastCount)
            lastCount = pcm.count
            precondition(pcm.first == 0)
            let largest = pcm.map { abs(Int($0)) }.max() ?? 0
            precondition(largest >= 29_485 && largest <= 29_491)
            precondition(pcm.suffix(100).allSatisfy { abs(Int($0)) < 100 })
            precondition(pcm == GlassShatterSynth.samples(level: level))
            let bytes = Array(GlassShatterSynth.wav(level: level))
            func read32(_ offset: Int) -> Int {
                Int(bytes[offset]) | Int(bytes[offset+1]) << 8 |
                Int(bytes[offset+2]) << 16 | Int(bytes[offset+3]) << 24
            }
            precondition(bytes.count == 44 + pcm.count * 2)
            precondition(String(decoding: bytes[0..<4], as: UTF8.self) == "RIFF")
            precondition(String(decoding: bytes[8..<12], as: UTF8.self) == "WAVE")
            precondition(String(decoding: bytes[36..<40], as: UTF8.self) == "data")
            precondition(read32(4) == bytes.count - 8)
            precondition(read32(24) == GlassShatterSynth.sampleRate)
            precondition(read32(40) == pcm.count * 2)
        }
        print("PASS three deterministic non-clipping shatter cues, faded tails and valid PCM WAV headers")
    }
}
