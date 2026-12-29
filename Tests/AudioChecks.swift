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
        checkArcadeCues()
        checkCueSignals()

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
                for rate in [medium, hard, 1.07] {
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

    private static func checkArcadeCues() {
        var signatures = Set<Data>()
        precondition(ArcadeCue.allCases.count == 49)
        precondition(ArcadeCue.allCases.filter { $0.chainSound && $0.interface }.count == 7)
        let beat = ArcadeCue.allCases.filter { $0.blockBeat }
        precondition(beat.count == 13 && beat.allSatisfy { $0.interface && !$0.melodic })
        for lines in 0...5 {
            for combo in 0...8 {
                let cues = ArcadeCue.beatFeedback(lines: lines, combo: combo, empty: false, record: false, ended: false, refill: true)
                precondition(cues.count == 2 && cues.allSatisfy { $0.blockBeat })
                if lines >= 3 { precondition(cues.first == .beatBurst) }
                if lines == 0 { precondition(cues == [.beatSet, .beatDeal]) }
            }
        }
        precondition(ArcadeCue.beatFeedback(lines: 2, combo: 5, empty: true, record: true, ended: false, refill: true) == [.beatDouble, .beatPerfect])
        for cue in ArcadeCue.allCases {
            let data = cue.waveform()
            let bytes = Array(data)
            func word(_ index: Int) -> Int {
                Int(bytes[index]) | Int(bytes[index + 1]) << 8
            }
            func longWord(_ index: Int) -> Int { word(index) | word(index + 2) << 16 }
            precondition(bytes.count > 44 && bytes.count % 2 == 0)
            precondition(data.starts(with: "RIFF".utf8))
            precondition(data[8..<12].elementsEqual("WAVE".utf8))
            precondition(data[12..<16].elementsEqual("fmt ".utf8))
            precondition(data[36..<40].elementsEqual("data".utf8))
            precondition(longWord(4) == bytes.count - 8 && longWord(40) == bytes.count - 44)
            precondition(longWord(16) == 16 && word(20) == 1 && word(22) == 1)
            precondition(longWord(24) == ArcadeCue.sampleRate && longWord(28) == 2 * ArcadeCue.sampleRate)
            precondition(word(32) == 2 && word(34) == 16)
            let duration = Double((bytes.count - 44) / 2) / Double(ArcadeCue.sampleRate)
            precondition((0.05...1.0).contains(duration))
            precondition(cue.gain > 0 && cue.gain <= 1)
            let peak = stride(from: 44, to: bytes.count, by: 2).reduce(0) {
                max($0, abs(Int(Int16(bitPattern: UInt16(word($1))))))
            }
            precondition(peak > 100 && peak <= 28_836, "Missing or clipped generated cue")
            precondition(word(44) == 0 && word(bytes.count - 2) == 0, "Fade endpoints")
            precondition(signatures.insert(data).inserted, "Cues must have distinct waveforms")
            precondition(data == cue.waveform(), "Non-deterministic cue rendering")
        }
        print("PASS 49 distinct, deterministic, bounded 44.1 kHz PCM arcade cues")
    }

    private static func checkCueSignals() {
        var gate = PhysicsCueGate()
        precondition(!gate.landing(speed: 15, time: 0))
        precondition(gate.landing(speed: 260, time: 1))
        precondition(!gate.landing(speed: 160, time: 1.08))
        precondition(gate.landing(speed: 110, time: 1.25))
        precondition(!gate.danger(clearance: 50, time: 1))
        precondition(gate.danger(clearance: 23, time: 2))
        precondition(!gate.danger(clearance: 0, time: 10))
        precondition(!gate.danger(clearance: 80, time: 11))
        precondition(gate.danger(clearance: 28, time: 12))
        var signals = RoundCueSignals()
        precondition(signals.record(beaten: false) == nil)
        precondition(signals.record(beaten: true) == .newRecord)
        precondition(signals.record(beaten: true) == nil)
        signals = RoundCueSignals()
        precondition(signals.record(beaten: true) == .newRecord)

        precondition(signals.countdown(from: 7, to: 6) == nil)
        precondition(signals.countdown(from: 6, to: 5) == .countdown)
        precondition(signals.countdown(from: 5, to: 5) == nil)
        precondition(signals.countdown(from: 5, to: 4) == .countdown)
        // A small bonus must not cause the same final second to keep beeping.
        precondition(signals.countdown(from: 4, to: 5) == nil)
        precondition(signals.countdown(from: 5, to: 4) == nil)
        precondition(signals.countdown(from: 4, to: 3) == .countdown)
        // A larger Fever extension starts a fresh final-five countdown.
        precondition(signals.countdown(from: 3, to: 8) == nil)
        for value in (1...5).reversed() {
            precondition(signals.countdown(from: value + 1, to: value) == .countdown)
        }
        precondition(signals.countdown(from: 1, to: 0) == nil)

        func progress(_ from: Double, _ to: Double, _ mode: GameMode = .endless) -> ArcadeCue? {
            RoundCueSignals.progression(from: mode.profile(at: from), to: mode.profile(at: to), mode: mode)
        }
        precondition(progress(0, 20) == .levelUp)
        precondition(progress(20, 21) == nil)
        precondition(progress(135, 150) == .stageUp)
        precondition(progress(200, 220) == .levelUp)
        precondition(progress(585, 600) == .stageUp)
        precondition(progress(800, 820) == .levelUp)
        precondition(progress(800, 0) == nil)
        precondition(progress(0, 120, .blitz) == nil)

        var fever = BlitzRound()
        for index in 0..<BlitzRound.feverTarget {
            let previous = fever
            fever.recordResolution(multiplier: 2, elapsed: Double(index))
            let complete = RoundCueSignals.feverCompleted(from: previous, to: fever)
            precondition(complete == (index == BlitzRound.feverTarget - 1))
        }
        precondition(!RoundCueSignals.feverCompleted(from: fever, to: fever))
        print("PASS once-per-round record, last-five debounce, Fever completion and stage/level sound isolation")
    }

    private static func checkMusicAsset() {
        let url = URL(fileURLWithPath: "TiltFuse/Resources/bgm-32s.m4a")
        guard let file = try? AVAudioFile(forReading: url) else {
            preconditionFailure("Unable to decode bgm-32s.m4a")
        }
        let format = file.processingFormat
        let duration = Double(file.length) / format.sampleRate
        precondition(abs(duration - 32) < 0.05 && format.channelCount > 0)
        print("PASS bgm-32s.m4a: \(duration) seconds, \(format.sampleRate) Hz, \(format.channelCount) channels")
    }

    private static func checkPlayback() {
        func state(active: Bool = true, inGame: Bool = true, paused: Bool = false,
                   over: Bool = false, music: Bool = true, effects: Bool = true) -> AudioPlayback {
            AudioPlayback(active: active, inGame: inGame, paused: paused, gameOver: over,
                          musicEnabled: music, effectsEnabled: effects)
        }
        let menu = state(inGame: false)
        precondition(menu.music == .play && !menu.effects && !menu.roundActive && !menu.resultEffects)
        precondition(state(inGame: false, music: false).music == .pause)
        precondition(state().music == .play && state().effects && state().roundActive && !state().resultEffects)
        precondition(state(music: false).music == .pause && state(music: false).effects)
        precondition(state(effects: false).music == .play && !state(effects: false).effects)
        precondition(state(effects: false).roundActive)
        precondition(state(paused: true).music == .pause && !state(paused: true).effects)
        precondition(!state(paused: true).roundActive && !state(paused: true).resultEffects)
        precondition(state(active: false).music == .pause && !state(active: false).effects)
        precondition(state(over: true).music == .stop && !state(over: true).effects)
        precondition(state(over: true).resultEffects && !state(over: true).roundActive)
        precondition(!state(active: false, over: true).resultEffects)
        precondition(!state(over: true, effects: false).resultEffects)
        precondition(state(inGame: false, over: true).music == .play)
        print("PASS independent audio preferences, menu, active play, pause, background and game over")
    }
}
