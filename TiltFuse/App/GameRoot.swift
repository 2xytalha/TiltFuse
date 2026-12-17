import SpriteKit
import SwiftUI

@MainActor
struct GameRoot: View {
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var manager = GameManager()
    @State private var scene: GameScene?
    @State private var showingGame = false
    @State private var showingSettings = false
    @State private var manuallyPaused = false
    @State private var flashOpacity = 0.0
    @AppStorage("tiltfuse.musicVolume") private var musicVolume: Double =
        (UserDefaults.standard.object(forKey: "tiltfuse.musicEnabled") as? Bool) == false ? 0 : 0.32
    @AppStorage("tiltfuse.effectsVolume") private var effectsVolume: Double =
        (UserDefaults.standard.object(forKey: "tiltfuse.soundEffectsEnabled") as? Bool) == false ? 0 : 1
    @AppStorage("tiltfuse.tiltEnabled") private var tiltEnabled = true
    @AppStorage("tiltfuse.tiltSensitivity") private var tiltSensitivity = 1
    @State private var recenterQueued = false

    private let ink = TiltFuseColors.ink
    private let mint = TiltFuseColors.mint
    private let danger = Color(red: 1, green: 0.27, blue: 0.32)
    private var isPlaying: Bool {
        showingGame && scene != nil && phase == .active && !manuallyPaused && !manager.isGameOver
    }

    private var playback: AudioPlayback {
        AudioPlayback(active: phase == .active, inGame: showingGame, paused: manuallyPaused,
                      gameOver: manager.isGameOver, musicEnabled: musicVolume > 0,
                      effectsEnabled: effectsVolume > 0)
    }

    var body: some View {
        Group {
            if showingGame {
                gameplay
            } else if showingSettings {
                ScrollView {
                    VStack(spacing: 22) {
                        Label("Ayarlar", systemImage: "gearshape.fill").font(.title.bold())
                        AudioLevels(music: $musicVolume, effects: $effectsVolume)
                        MenuAction("Tamam", symbol: "checkmark") { showingSettings = false }
                    }
                    .padding(22).frame(maxWidth: 350).arcadeCard().padding(20)
                }
                .scrollBounceBehavior(.basedOnSize)
                .defaultScrollAnchor(.center)
            } else {
                MainMenu(start: startGame) { showingSettings = true }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(ink)
        .background {
            if showingGame {
                TimelineView(.animation(minimumInterval: 1.0 / 24, paused: !isPlaying || reduceMotion)) { _ in
                    TiltFuseColors.spectrum(elapsed: reduceMotion ? 0 : (scene?.elapsed ?? 0))
                }
                .ignoresSafeArea()
            } else {
                TiltFuseColors.canvas.ignoresSafeArea()
            }
        }
        .contentShape(Rectangle())
        .simultaneousGesture(TapGesture().onEnded {
            if !showingGame { ArcadeFeedback.click() }
        }, including: showingGame ? .subviews : .all)
        .preferredColorScheme(.light)
        .onChange(of: musicVolume) { _, volume in manager.audio.musicVolume = Float(volume) }
        .onChange(of: effectsVolume) { _, volume in manager.audio.effectsVolume = Float(volume) }
        .onAppear {
            MenuTap.prepare()
            manager.audio.musicVolume = Float(musicVolume)
            manager.audio.effectsVolume = Float(effectsVolume)
            if isPlaying {
                scene?.resumeRound()
                resumeServices()
            }
            manager.audio.apply(playback)
        }
        .onDisappear {
            scene?.suspend()
            suspendServices()
        }
        .onChange(of: reduceMotion) { _, value in scene?.reduceMotion = value }
        .onChange(of: isPlaying, initial: true) { _, value in
            if value {
                scene?.resumeRound()
                resumeServices()
            } else {
                scene?.suspend()
                manager.tilt.suspend()
                if !manager.isGameOver { manager.haptics.suspend() }
            }
        }
        .onChange(of: playback) { _, newValue in
            manager.audio.apply(newValue)
        }
        .onChange(of: phase) { _, next in
            if next != .active {
                scene?.suspend()
                suspendServices()
                if showingGame && !manager.isGameOver { manuallyPaused = true }
            }
        }
        .task(id: manager.damageSerial) {
            guard showingGame, manager.damageSerial > 0 else { return }
            flashOpacity = reduceMotion ? 0.20 : 0.43
            try? await Task.sleep(for: .milliseconds(80))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.28)) { flashOpacity = 0 }
        }
    }

    private var gameplay: some View {
        GeometryReader { geometry in
            let width = max(0, geometry.size.width - 20)
            let compact = geometry.size.height < 680
            let gap: CGFloat = compact ? 6 : 8
            let footerHeight: CGFloat = compact ? 84 : 90
            let room = max(0, geometry.size.height - 44 - footerHeight - 2 * gap - 8)
            let ratio = GameScene.boardSize.width / GameScene.boardSize.height
            let boardWidth = min(width, room * ratio)
            let panelWidth = min(width, max(340, boardWidth))
            VStack(spacing: gap) {
                header
                    .frame(width: panelWidth, height: 44)
                playfield
                    .frame(width: boardWidth, height: boardWidth / ratio)
                    .frame(maxHeight: .infinity, alignment: .top)
                RoundFooter(manager: manager)
                    .frame(width: panelWidth, height: footerHeight)
            }
            .padding(.vertical, 4)
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .task(id: manager.isGameOver) {
            guard manager.isGameOver else { return }
            // Let the last damage haptic finish before shutting the engine down.
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled, manager.isGameOver else { return }
            manager.haptics.suspend()
        }
    }

    private var playfield: some View {
        let frame = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return ZStack {
            if let scene {
                SpriteView(scene: scene, isPaused: !isPlaying, preferredFramesPerSecond: isPlaying ? 120 : 30,
                           options: [.allowsTransparency])
                    .id(ObjectIdentifier(scene))
                    .allowsHitTesting(isPlaying)
            }
            if isPlaying, let remaining = manager.dangerSeconds {
                Label("TAŞMA  \(remaining) sn", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(.subheadline, design: .rounded, weight: .heavy))
                    .monospacedDigit().foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(Color(red: 0.81, green: 0.08, blue: 0.19), in: Capsule())
                    .padding(.top, 10)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .allowsHitTesting(false)
            }
            if manager.isGameOver { gameOverOverlay }
            else if manuallyPaused || phase != .active { pauseOverlay }
            frame.fill(danger.opacity(flashOpacity))
                .overlay(frame.strokeBorder(danger.opacity(min(1, flashOpacity * 2)), lineWidth: 5))
                .allowsHitTesting(false)
        }
        .clipShape(frame)
        .overlay(frame.strokeBorder(TiltFuseColors.rim.opacity(0.65), lineWidth: 2.5).allowsHitTesting(false))
    }

    private var header: some View {
        HStack(spacing: 5) {
            VStack(spacing: 1) {
                Label("SKOR", systemImage: "trophy.fill")
                    .foregroundStyle(Color(red: 0.67, green: 0.34, blue: 0.02))
                Text(manager.score.formatted())
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.55)
            }
            .padding(.horizontal, 8)
            .hudCard(TiltFuseColors.sky)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Skor \(manager.score.formatted())")

            VStack(spacing: 4) {
                Text(manager.mode == .blitz ? "BLITZ" : "SV \(manager.difficulty.level)")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                HStack(spacing: manager.difficulty.colorCount > 8 ? 1.5 : 3) {
                    ForEach(manager.difficulty.palette, id: \.self) { color in
                        Circle()
                            .fill(Color(uiColor: BlockNode.tint(color)))
                            .frame(maxWidth: 9, maxHeight: 9)
                    }
                }
            }
            .padding(.horizontal, 9)
            .hudCard(Color(red: 0.93, green: 0.98, blue: 0.94))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(manager.mode == .blitz ? "Blitz, \(manager.difficulty.colorCount) renk"
                                : "Seviye \(manager.difficulty.level), \(manager.difficulty.colorCount) renk")

            VStack(spacing: 1) {
                Text(manager.mode == .blitz ? "KALAN" : "SÜRE")
                Text(manager.durationText)
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 6)
            .foregroundStyle(manager.mode == .blitz && manager.timeLeft <= 10 ? Color.red : ink)
            .hudCard(Color(red: 0.94, green: 0.92, blue: 1))
            .frame(width: 74)
            .accessibilityElement(children: .combine)

            Button {
                ArcadeFeedback.click()
                scene?.suspend()
                manuallyPaused = true
            } label: {
                Image(systemName: "pause.fill")
                    .font(.system(size: 17, weight: .bold))
                    .hudCard(Color(red: 0.95, green: 0.93, blue: 1))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 22))
            .accessibilityLabel("Duraklat")
            .disabled(!isPlaying)
        }
        .font(.system(size: 10, weight: .bold, design: .rounded))
        .lineLimit(1)
    }

    private var pauseOverlay: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 14) {
                    Label("Duraklatıldı", systemImage: "pause.circle.fill")
                        .font(.title2.bold())
                        .foregroundStyle(mint)
                        .accessibilityAddTraits(.isHeader)

                    if manager.mode == .blitz {
                        Text("×2 ve üstü her kombo Fever’a 1 puan ve +0,5 sn kazandırır. 5 puanda ek +5 sn (toplam +7,5 sn). Çizgiyi aşan blokları 3 saniyede kurtar.")
                            .font(.footnote.weight(.medium)).multilineTextAlignment(.center)
                    }

                    AudioLevels(music: $musicVolume, effects: $effectsVolume)

                    TiltOptions(enabled: $tiltEnabled, sensitivity: $tiltSensitivity, queued: recenterQueued) {
                        manager.tilt.recenter()
                        recenterQueued = true
                    }

                    VStack(spacing: 8) {
                        MenuAction("Devam Et", symbol: "play.fill") { manuallyPaused = false }
                        MenuAction("Yeniden Başlat", symbol: "arrow.clockwise", primary: false) { restart() }
                        MenuAction("Ana Menü", symbol: "house", primary: false) { returnToMainMenu() }
                    }
                }
                .padding(20)
                .frame(maxWidth: 340)
                .arcadeCard()
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(TiltFuseColors.spectrum(elapsed: reduceMotion ? 0 : (scene?.elapsed ?? 0)))
        .disabled(phase != .active)
    }

    private var gameOverOverlay: some View {
        ZStack {
            TiltFuseColors.spectrum(elapsed: reduceMotion ? 0 : (scene?.elapsed ?? 0))
            ScrollView {
                resultCard
            }
            .scrollBounceBehavior(.basedOnSize)
            .defaultScrollAnchor(.center)
        }
        .disabled(phase != .active)
    }

    private var resultCard: some View {
        VStack(spacing: 12) {
            if manager.mode == .blitz {
                Label(manager.mode.title, systemImage: "bolt.fill")
                    .font(.headline.bold()).foregroundStyle(.pink)
                Text(manager.dangerSeconds == 0 ? "Tahta taştı" : "Süre doldu")
                    .font(.title.bold())
            } else {
                Image(systemName: "heart.slash.fill")
                    .font(.system(size: 30, weight: .bold)).foregroundStyle(danger)
                Text("Oyun Bitti").font(.title.bold())
            }
            VStack(spacing: 4) {
                Text("FINAL SKOR").font(.caption2.bold()).tracking(1.5).foregroundStyle(.secondary)
                Text(manager.score.formatted())
                    .font(.system(size: 42, weight: .heavy, design: .rounded))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
            }
            if manager.mode == .blitz {
                Text("En iyi kombo ×\(manager.bestCombo)  •  Fever +\(BlitzRound.bonusText(manager.blitz.bonusSeconds)) sn")
                    .font(.subheadline.bold()).minimumScaleFactor(0.8).lineLimit(1)
            }
            Label("Süre  \(GameManager.timeText(manager.seconds))", systemImage: "stopwatch.fill")
                .font(.title3.bold()).monospacedDigit().foregroundStyle(.indigo)
            HStack {
                Image(systemName: "trophy.fill").foregroundStyle(.yellow)
                Text("En Yüksek Skor").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                Text(manager.highScore.formatted()).font(.subheadline.bold()).monospacedDigit()
            }
            .padding(12)
            .background(TiltFuseColors.sky, in: RoundedRectangle(cornerRadius: 12))
            MenuAction("Yeniden Oyna", symbol: "arrow.clockwise") { restart() }
            Button("Ana Menü") {
                ArcadeFeedback.click()
                returnToMainMenu()
            }
                .buttonStyle(ArcadePressStyle(cornerRadius: 10))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(minHeight: 44)
        }
        .padding(24)
        .frame(maxWidth: 300)
        .arcadeCard()
        .frame(maxWidth: .infinity)
    }

    private func startGame(_ mode: GameMode) {
        restart(mode: mode)
        showingGame = true
    }

    private func returnToMainMenu() {
        scene?.suspend()
        manager.haptics.suspend()
        manager.tilt.suspend()
        showingGame = false
        scene = nil
        manuallyPaused = false
        flashOpacity = 0
    }

    private func restart(mode: GameMode? = nil) {
        scene?.suspend()
        manager.reset(mode: mode ?? manager.mode)
        let replacement = GameScene.makeDemo(manager: manager)
        replacement.reduceMotion = reduceMotion
        scene = replacement
        flashOpacity = 0
        manuallyPaused = false
    }

    private func resumeServices() {
        manager.haptics.resume()
        manager.tilt.sensitivity = [0.7, 1.0, 1.35][min(2, max(0, tiltSensitivity))]
        if tiltEnabled { manager.tilt.resume() }
        recenterQueued = false
    }

    private func suspendServices() {
        manager.haptics.suspend()
        manager.audio.suspend()
        manager.tilt.suspend()
    }
}

private extension View {
    func hudCard(_ fill: Color) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(fill, in: Capsule())
            .overlay(Capsule().strokeBorder(.white, lineWidth: 2).allowsHitTesting(false))
    }
}

@MainActor
private struct RoundFooter: View {
    @ObservedObject var manager: GameManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            let gap: CGFloat = 6
            let side = min(74, geometry.size.height - 4)
            let wing = max(0, (geometry.size.width - side) / 2 - gap)
            HStack(spacing: gap) {
                VStack(spacing: 4) {
                    if manager.mode == .blitz {
                        fever
                        targetCard("Kazanılan süre", value: "+\(BlitzRound.bonusText(manager.blitz.bonusSeconds)) sn", fill: TiltFuseColors.sky)
                    } else {
                        lives
                        levelGoal
                    }
                }
                .frame(width: wing)
                preview
                    .frame(width: side, height: side)
                VStack(spacing: 4) {
                    combo
                    if manager.mode == .blitz {
                        targetCard("En iyi kombo", value: "×\(manager.bestCombo)",
                                   fill: Color(red: 0.94, green: 0.91, blue: 1))
                    } else {
                        factorGoal
                    }
                }
                .frame(width: wing)
            }
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.76)
        }
    }

    private var fever: some View {
        VStack(spacing: 3) {
            Text("FEVER  +\(BlitzRound.rewardSeconds) sn")
            HStack(spacing: 4) {
                ForEach(0..<BlitzRound.feverTarget, id: \.self) { index in
                    Capsule()
                        .fill(index < manager.blitz.fever ? Color.pink : Color.white)
                        .frame(maxWidth: 13, maxHeight: 9)
                }
            }
            .padding(.horizontal, 10)
        }
        .hudCard(Color(red: 1, green: 0.86, blue: 0.90))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Fever \(manager.blitz.fever) / \(BlitzRound.feverTarget)")
    }

    private var levelGoal: some View {
        Group {
            if let goal = manager.difficulty.nextGoal {
                targetCard("SV \(goal.level) için kalan", value: GameManager.timeText(goal.remaining(at: manager.seconds)),
                           fill: TiltFuseColors.sky)
            } else {
                targetCard("En yüksek seviye", value: "SV \(manager.difficulty.level)", fill: TiltFuseColors.sky)
            }
        }
    }

    private var factorGoal: some View {
        let fill = Color(red: 0.94, green: 0.91, blue: 1)
        return Group {
            if let goal = manager.difficulty.nextGoal {
                targetCard("Sonraki çarpan", value: goal.factor.caption, fill: fill)
            } else {
                let base = ScoreFactor(level: manager.difficulty.level, chain: 1)
                targetCard("Maksimum taban", value: base.caption, fill: fill)
            }
        }
    }

    private func targetCard(_ title: String, value: String, fill: Color) -> some View {
        VStack(spacing: 0) {
            Text(title).font(.system(size: 10, weight: .semibold, design: .rounded))
            Text(value).font(.system(size: 14, weight: .heavy, design: .rounded)).monospacedDigit()
        }
        .padding(.horizontal, 8)
        .hudCard(fill)
        .frame(height: 37)
        .accessibilityElement(children: .combine)
    }

    private var lives: some View {
        VStack(spacing: 4) {
            Text("CAN")
            HStack(spacing: 2) {
                ForEach(0..<RoundLives.maximum, id: \.self) { index in
                    Image(systemName: index < manager.lives ? "heart.fill" : "heart")
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(index < manager.lives ? Color(red: 0.96, green: 0.19, blue: 0.33) : .pink.opacity(0.36))
                        .frame(maxWidth: 17, maxHeight: 16)
                }
            }
            .padding(.horizontal, 9)
        }
        .hudCard(Color(red: 1, green: 0.91, blue: 0.94))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(manager.lives) can, en fazla \(RoundLives.maximum)")
    }

    private var preview: some View {
        let tint = Color(uiColor: BlockNode.tint(manager.preview.color))
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return VStack(spacing: 4) {
            Text("SIRADA")
            RoundedRectangle(cornerRadius: 9)
                .fill(tint.gradient)
                .overlay(alignment: .top) {
                    Capsule().fill(.white.opacity(0.72)).frame(width: 20, height: 3).padding(.top, 4)
                }
                .frame(width: 32, height: 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.86, green: 1, blue: 0.98), in: shape)
        .overlay(shape.strokeBorder(tint, lineWidth: 2))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sıradaki blok, \(manager.preview.color.title)")
    }

    private var combo: some View {
        let animate = !reduceMotion && manager.score > 0
        return VStack(spacing: 2) {
            Text("KOMBO").font(.system(size: 10, weight: .bold, design: .rounded))
            Text(manager.factor.caption)
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundStyle(manager.multiplier > 1 ? Color(red: 0.83, green: 0.26, blue: 0.03) : TiltFuseColors.ink)
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 8)
                .keyframeAnimator(initialValue: CGFloat(1), trigger: manager.score) { content, scale in
                    let factor = animate ? scale : 1
                    content.scaleEffect(factor).offset(y: -14 * (factor - 1))
                } keyframes: { _ in
                    CubicKeyframe(CGFloat(1.24), duration: 0.10)
                    CubicKeyframe(CGFloat(0.96), duration: 0.12)
                    CubicKeyframe(CGFloat(1), duration: 0.09)
                }
        }
        .hudCard(Color(red: 1, green: 0.94, blue: 0.83))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Kombo çarpanı \(manager.factor.caption)")
    }
}
