import AVFoundation

/// The consumer creates and owns every player. FIFO commands keep a queued
/// match, pause and resume in order without crossing actors with AV objects.
private final class AudioChannel<Output>: Sendable {
    typealias Command = @Sendable (Output) -> Void
    private let input: AsyncStream<Command>.Continuation

    init(make: @escaping @Sendable () -> Output) {
        let (stream, input) = AsyncStream<Command>.makeStream()
        self.input = input
        Task.detached(priority: .userInitiated) {
            let output = make()
            for await command in stream { command(output) }
        }
    }

    func send(_ command: @escaping Command) { input.yield(command) }
    deinit { input.finish() }
}

@MainActor
final class AudioManager {
    private let channel: AudioChannel<AudioOutput>
    private let observers: AudioObservers

    init() {
        let channel = AudioChannel { AudioOutput() }
        self.channel = channel
        observers = AudioObservers(channel: channel)
    }
    var musicVolume: Float = 0.32 {
        didSet { channel.send { [musicVolume] in $0.musicVolume = musicVolume } }
    }
    var effectsVolume: Float = 1 {
        didSet { channel.send { [effectsVolume] in $0.effectsVolume = effectsVolume } }
    }

    private var sampleTimeout: Task<Void, Never>?

    #if UNSIGNED_PREVIEW
    func audition(_ store: CollectionStore) {
        guard case .music(let track) = store.wearing(.music),
              case .sound(let effect) = store.wearing(.sounds) else { return }
        stopSample()
        channel.send { $0.select(track, effect) }
    }
    #endif

    func select(_ progress: CollectionProgress) {
        stopSample()
        channel.send { [track = progress.musicPack, effect = progress.soundPack] in
            $0.select(track, effect)
        }
    }

    func sample(_ item: Cosmetic) {
        sampleTimeout?.cancel()
        channel.send { $0.sample(item) }
        sampleTimeout = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(item.category == .music ? 8 : 2)) }
            catch { return }
            self?.stopSample()
        }
    }

    func stopSample() {
        sampleTimeout?.cancel()
        sampleTimeout = nil
        channel.send { $0.stopSample() }
    }

    func apply(_ playback: AudioPlayback) { channel.send { $0.apply(playback) } }
    func suspend() { channel.send { $0.suspend() } }
    func setStage(_ next: DifficultyProfile.Stage) { channel.send { $0.setStage(next) } }
    func resetRound(playStart: Bool = true) { channel.send { $0.resetRound(playStart: playStart) } }
    func playStageSweep() { channel.send { $0.playStageSweep() } }
    func interfaceCue(_ cue: ArcadeCue) { channel.send { $0.interfaceCue(cue) } }
    func reward(_ reward: CollectionReward) {
        let checkIn = reward.streak != nil
        let unlocked = reward.unlocked != nil
        channel.send { $0.reward(checkIn: checkIn, unlocked: unlocked) }
    }
    func cue(_ cue: ArcadeCue, strength: Float = 1) {
        guard effectsVolume > 0 else { return }
        channel.send { $0.cue(cue, strength: strength) }
    }
    func pop(reward: MatchReward, chain: Int) {
        guard effectsVolume > 0 else { return }
        channel.send { $0.pop(reward: reward, chain: chain) }
    }
    func finishRound(cue: ArcadeCue = .gameOver, record: Bool = false) {
        channel.send { $0.finishRound(cue: cue, record: record) }
    }
}

/// The notification payload is reduced to Sendable values before enqueueing.
private final class AudioObservers {
    private let tokens: [NSObjectProtocol]

    init(channel: AudioChannel<AudioOutput>) {
        let center = NotificationCenter.default
        tokens = [
            center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { notification in
                let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
                let options = notification.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
                if type == AVAudioSession.InterruptionType.began.rawValue {
                    channel.send { $0.interruptionBegan() }
                } else if type == AVAudioSession.InterruptionType.ended.rawValue {
                    let resume = AVAudioSession.InterruptionOptions(rawValue: options).contains(.shouldResume)
                    channel.send { $0.interruptionEnded(shouldResume: resume) }
                }
            },
            center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: nil) { notification in
                if notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt ==
                    AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                    channel.send { $0.routeChanged() }
                }
            }
        ]
    }

    deinit { for token in tokens { NotificationCenter.default.removeObserver(token) } }
}

private final class AudioOutput {
    var musicVolume: Float = 0.32 { didSet { music?.volume = musicVolume } }
    var effectsVolume: Float = 1 {
        didSet {
            cueBank.updateVolume(effectsVolume)
            uiBank.updateVolume(effectsVolume)
        }
    }
    private var track = MusicPack.classic
    private var effect = SoundPack.classic
    private var preview: AVAudioPlayer?
    private var music: AVAudioPlayer?

    func select(_ nextTrack: MusicPack, _ nextEffect: SoundPack) {
        if effect != nextEffect {
            stopMatchEffects()
            voices.removeAll()
            effect = nextEffect
            if effectsActive { prepareMatchPlayers() }
        }
        if track != nextTrack {
            music?.stop()
            music = nil
            track = nextTrack
            if !interrupted, !resumeBlocked, requestedPlayback?.music == .play { playMusic() }
        }
    }

    func sample(_ item: Cosmetic) {
        guard !interrupted, !resumeBlocked, let playback = requestedPlayback, !playback.roundActive else { return }
        let url: URL?
        let volume: Float
        switch item {
        case .music(let pack):
            url = Bundle.main.url(forResource: pack.resource, withExtension: "m4a")
            volume = musicVolume
        case .sound(let pack):
            url = Bundle.main.url(forResource: pack.resource, withExtension: "wav")
            volume = effectsVolume
        default: return
        }
        guard volume > 0, let url, let player = try? AVAudioPlayer(contentsOf: url) else { return }
        stopSample(resume: false)
        music?.pause()
        player.volume = volume
        preview = player
        if !player.play() { stopSample() }
    }

    func stopSample(resume: Bool = true) {
        guard let preview else { return }
        preview.stop()
        self.preview = nil
        if resume, !interrupted, !resumeBlocked, requestedPlayback?.music == .play { playMusic() }
    }

    private var voices: [AVAudioPlayer] = []
    private var comboVoices: [AVAudioPlayer] = []
    private var whooshVoices: [AVAudioPlayer] = []
    private let cueBank = ArcadeCueBank()
    private let uiBank = ArcadeCueBank(interface: true)
    private var startPending = false
    private var resultCue = ArcadeCue.gameOver
    private var effectsActive = false
    private var sessionActivated = false
    private var requestedPlayback: AudioPlayback?
    private var interrupted = false
    private var resumeBlocked = false

    func interruptionBegan() {
        stopSample(resume: false)
        interrupted = true
        sessionActivated = false
        music?.pause()
        stopEffects()
        suspendEffects()
    }

    func interruptionEnded(shouldResume: Bool) {
        interrupted = false
        resumeBlocked = !shouldResume
        if shouldResume, let playback = requestedPlayback {
            synchronize(playback)
        }
    }

    func routeChanged() {
        stopSample(resume: false)
        guard !interrupted, !resumeBlocked, let playback = requestedPlayback else { return }
        synchronize(playback)
    }
    private var cursor = 0
    private var stage: DifficultyProfile.Stage = .opening

    func setStage(_ next: DifficultyProfile.Stage) {
        guard stage != next else { return }
        stage = next
        voices.removeAll()
        comboVoices.removeAll()
        cursor = 0
        if effectsActive {
            effectsActive = false
            resumeEffects()
        }
    }

    func apply(_ playback: AudioPlayback) {
        if requestedPlayback != playback { resumeBlocked = false }
        stopSample(resume: false)
        requestedPlayback = playback
        guard !interrupted, !resumeBlocked else {
            if playback.music == .stop {
                music?.stop()
                music?.currentTime = 0
            }
            if playback.roundActive { startPending = false }
            return
        }
        synchronize(playback)
    }

    private func synchronize(_ playback: AudioPlayback) {
        if !playback.effects { suspendEffects(keepResultTail: playback.resultEffects) }
        // Consume the start once, even if the round begins with SFX muted.
        let playStart = startPending && playback.roundActive
        if playStart { startPending = false }

        switch playback.music {
        case .stop:
            music?.stop()
            music?.currentTime = 0
        case .pause:
            music?.pause()
        case .play:
            break
        }

        guard playback.music == .play || playback.effects else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            if session.category != .ambient {
                try session.setCategory(.ambient, mode: .default, options: [])
            }
            try session.setActive(true)
            sessionActivated = true
        } catch {
            return
        }
        if playback.music == .play {
            playMusic()
            if effectsVolume > 0 && !playback.effects {
                uiBank.prepare()
                prepareMatchPlayers()
                cueBank.prepare()
            }
        }
        if playback.effects {
            resumeEffects()
            if playStart { cue(.start) }
        }
    }

    func resetRound(playStart: Bool = true) {
        stopEffects()
        startPending = playStart
    }

    func interfaceCue(_ cue: ArcadeCue) {
        guard !interrupted, !resumeBlocked, effectsVolume > 0 else { return }
        uiBank.prepare()
        uiBank.play(cue, volume: effectsVolume)
    }

    func reward(checkIn: Bool, unlocked: Bool) {
        guard !interrupted, !resumeBlocked, effectsVolume > 0 else { return }
        uiBank.prepare()
        uiBank.play(checkIn ? .checkIn : .mission, volume: effectsVolume)
        uiBank.play(.star, volume: effectsVolume)
        if unlocked { uiBank.play(.themeUnlock, volume: effectsVolume) }
    }

    func cue(_ cue: ArcadeCue, strength: Float = 1) {
        guard effectsActive, effectsVolume > 0 else { return }
        cueBank.play(cue, volume: effectsVolume, strength: strength)
    }

    /// Called once while the ending round is still active. The result
    /// playback policy lets this cue (and the final damage sound) finish.
    func finishRound(cue ending: ArcadeCue = .gameOver, record: Bool = false) {
        resultCue = ending
        guard effectsActive, effectsVolume > 0 else { return }
        cueBank.stop(keeping: [.damage])
        cue(ending)
        if record { cue(.newRecord) }
    }

    private func playMusic() {
        if music == nil {
            guard let url = Bundle.main.url(forResource: track.resource, withExtension: "m4a"),
                  let player = try? AVAudioPlayer(contentsOf: url) else { return }
            player.numberOfLoops = -1
            player.volume = musicVolume
            _ = player.prepareToPlay()
            music = player
        }
        if let music, !music.isPlaying { _ = music.play() }
    }

    private func resumeEffects() {
        guard !effectsActive else { return }
        prepareMatchPlayers()
        cueBank.prepare()
        effectsActive = true
    }

    private func prepareMatchPlayers() {
        if voices.isEmpty {
            for band in 0..<3 {
                let pitch = stage.effectRate * (1 + 0.035 * Double(band))
                voices += makePool(effect.resource, count: JuiceTuning.audioVoiceCapacity / 3, rate: pitch)
            }
        }
        if comboVoices.isEmpty { comboVoices = makePool("combo", rate: stage.effectRate) }
        if whooshVoices.isEmpty { whooshVoices = makePool("whoosh") }
    }

    private func makePool(_ name: String, count: Int = 4, rate: Double = 1) -> [AVAudioPlayer] {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return [] }
        let retimed: Data?
        if rate != 1, let source = try? Data(contentsOf: url) {
            retimed = EffectPitch.retimed(source, rate: rate)
        } else {
            retimed = nil
        }
        return (0..<count).compactMap { _ -> AVAudioPlayer? in
            let player: AVAudioPlayer
            if let retimed, let adjusted = try? AVAudioPlayer(data: retimed) {
                player = adjusted
            } else {
                guard let original = try? AVAudioPlayer(contentsOf: url) else { return nil }
                player = original
                if rate != 1 {
                    player.enableRate = true
                    player.rate = Float(rate)
                }
            }
            _ = player.prepareToPlay()
            return player
        }
    }

    private func playAccent(_ pool: [AVAudioPlayer], volume: Float) {
        guard let player = pool.first(where: { !$0.isPlaying }) else { return }
        player.currentTime = 0
        player.volume = volume * effectsVolume
        _ = player.play()
    }

    func suspend() {
        stopSample(resume: false)
        requestedPlayback = nil
        uiBank.stop()
        music?.pause()
        suspendEffects()
        // The application has become inactive. Release the system audio
        // session, but retain prewarmed players and the music playhead.
        if sessionActivated {
            do {
                try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
                sessionActivated = false
            } catch {
                // An interruption may own the session; retry on next suspend.
            }
        }
    }

    private func suspendEffects(keepResultTail: Bool = false) {
        let wasActive = effectsActive
        effectsActive = false
        if wasActive { stopMatchEffects() }
        cueBank.stop(keeping: keepResultTail ? [.damage, resultCue, .newRecord] : [])
    }

    private func stopMatchEffects() {
        for voice in voices + comboVoices + whooshVoices where voice.isPlaying {
            voice.pause()
            voice.currentTime = 0
        }
        cursor = 0
    }

    func stopEffects() {
        uiBank.stop()
        stopMatchEffects()
        cueBank.stop()
    }

    func playStageSweep() {
        guard effectsActive else { return }
        playAccent(whooshVoices, volume: 0.80)
    }

    func pop(reward: MatchReward, chain: Int) {
        guard effectsActive else { return }
        if reward.combo { playAccent(comboVoices, volume: reward.boardClear ? 0.42 : 0.72) }
        if reward.boardClear { playAccent(whooshVoices, volume: 0.85) }
        var idleIndex: Int?
        var playingCount = 0
        let band = chain >= 5 ? 2 : (chain >= 2 ? 1 : 0)
        let group = voices.count / 3
        for offset in voices.indices {
            let index = offset < group
                ? band * group + (cursor + offset) % group
                : (band * group + offset) % voices.count
            if voices[index].isPlaying {
                playingCount += 1
            } else if idleIndex == nil {
                idleIndex = index
            }
        }
        // If saturated, leave the already-playing tails intact.
        guard let index = idleIndex else { return }
        let voice = voices[index]
        cursor = (index + 1) % voices.count
        let glassGain = reward.boardClear || reward.combo ? 0.48 : 0.88
        voice.volume = Float(glassGain / Double(playingCount + 1).squareRoot()) * effectsVolume
        voice.currentTime = 0
        _ = voice.play()
    }
}

/// Short, pre-rendered two-tone click. Its own voices stay available when
/// gameplay effects are suspended in the menus.
enum MenuTap {
    private static let channel = AudioChannel { TapPlayers() }
    static func prepare() { _ = channel }
    static func play(volume: Double) {
        guard volume > 0 else { return }
        channel.send { $0.play(volume: volume) }
    }
}

private final class TapPlayers {
    private let voices: [AVAudioPlayer] = {
        let wave = TapSound.waveform()
        return (0..<3).compactMap { _ in
            guard let player = try? AVAudioPlayer(data: wave) else { return nil }
            _ = player.prepareToPlay()
            return player
        }
    }()

    func play(volume: Double) {
        guard volume > 0, let player = voices.first(where: { !$0.isPlaying }) else { return }
        player.volume = Float(min(1, volume))
        player.currentTime = 0
        _ = player.play()
    }
}
