import Foundation

enum AudioChecks {
    static func run() {
        // Check the provided RIFF file, including optional metadata chunks.
        let bytes = Array(try! Data(contentsOf: URL(fileURLWithPath: "TiltFuse/Resources/glass.wav")))
        func u16(_ i: Int) -> Int { Int(bytes[i]) | Int(bytes[i+1]) << 8 }
        func u32(_ i: Int) -> Int { u16(i) | u16(i+2) << 16 }
        func tag(_ i: Int) -> String { String(decoding: bytes[i..<i+4], as: UTF8.self) }
        precondition(bytes.count == 262_240 && tag(0) == "RIFF" && tag(8) == "WAVE")
        precondition(u32(4) == bytes.count - 8)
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
}
