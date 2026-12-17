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
                MainMenu(highScore: manager.highScore, start: startGame) { showingSettings = true }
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
        VStack(spacing: 10) {
            hud
            GeometryReader { geometry in
                ZStack {
                    if let scene {
                        SpriteView(scene: scene, isPaused: !isPlaying, preferredFramesPerSecond: isPlaying ? 120 : 30,
                                   options: [.allowsTransparency])
                            .id(ObjectIdentifier(scene))
                            .allowsHitTesting(isPlaying)
                    }
                    if manager.isGameOver { gameOverOverlay }
                    else if manuallyPaused || phase != .active { pauseOverlay }
                    RoundedRectangle(cornerRadius: 20)
                        .fill(danger.opacity(flashOpacity))
                        .overlay {
                            RoundedRectangle(cornerRadius: 20)
                                .strokeBorder(danger.opacity(min(1, flashOpacity * 2)), lineWidth: 5)
                        }
                        .allowsHitTesting(false)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(TiltFuseColors.rim, lineWidth: 3)
                        .allowsHitTesting(false)
                }
                .onAppear { createSceneIfNeeded(for: geometry.size) }
                .onChange(of: geometry.size) { _, value in createSceneIfNeeded(for: value) }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, 4)
        .task(id: manager.isGameOver) {
            guard manager.isGameOver else { return }
            // Let the last damage haptic finish before shutting the engine down.
            try? await Task.sleep(for: .milliseconds(180))
            guard !Task.isCancelled, manager.isGameOver else { return }
            manager.haptics.suspend()
        }
    }

    private var hud: some View {
        VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 5) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("SKOR").font(.caption2.weight(.semibold)).tracking(1.4).foregroundStyle(.secondary)
                    Text(manager.score.formatted())
                        .font(.system(size: 25, weight: .bold, design: .rounded))
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(spacing: 3) {
                    Text("SÜRE").font(.caption2.bold()).tracking(1.4)
                    Text(manager.durationText)
                        .font(.system(size: 21, weight: .heavy, design: .rounded)).monospacedDigit()
                    HStack(spacing: 4) {
                        Text("SIRADA").font(.system(size: 9, weight: .heavy, design: .rounded))
                        let tint = Color(uiColor: BlockNode.tint(manager.preview.color))
                        RoundedRectangle(cornerRadius: 5)
                            .fill(tint.gradient)
                            .overlay(alignment: .top) {
                                Capsule().fill(.white.opacity(0.72)).frame(width: 12, height: 2).padding(.top, 3)
                            }
                            .frame(width: 21, height: 21)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Sıradaki blok, \(manager.preview.color.title)")
                }
                .foregroundStyle(Color.indigo)
                .layoutPriority(1)
                HStack(spacing: 4) {
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("KOMBO").font(.caption2.weight(.semibold)).tracking(1.4).foregroundStyle(.secondary)
                        Text("×\(manager.multiplier)")
                            .font(.system(size: 21, weight: .heavy, design: .rounded))
                            .monospacedDigit().foregroundStyle(manager.multiplier > 1 ? mint : ink)
                            .lineLimit(1).minimumScaleFactor(0.65)
                    }
                    Button {
                        ArcadeFeedback.click()
                        scene?.suspend()
                        manuallyPaused = true
                    } label: {
                        Image(systemName: "pause.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .frame(width: 44, height: 44)
                            .background(TiltFuseColors.sky, in: RoundedRectangle(cornerRadius: 15))
                    }
                    .buttonStyle(ArcadePressStyle(cornerRadius: 15))
                    .accessibilityLabel("Duraklat")
                    .disabled(!isPlaying)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    ForEach(0..<RoundLives.maximum, id: \.self) { index in
                        Image(systemName: index < manager.lives ? "heart.fill" : "heart")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(index < manager.lives ? danger : TiltFuseColors.rim)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(manager.lives) can, en fazla 5")
                Spacer(minLength: 4)
                Text("SV \(manager.difficulty.level)")
                    .font(.caption2.weight(.bold)).foregroundStyle(.secondary).monospacedDigit()
                    .accessibilityLabel("Seviye \(manager.difficulty.level)")
                HStack(spacing: 3) {
                    ForEach(manager.difficulty.palette, id: \.self) { color in
                        Circle().fill(Color(uiColor: BlockNode.tint(color))).frame(width: 7, height: 7)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(manager.difficulty.colorCount) renk")
            }
        }
        .padding(12)
        .arcadeCard(20)
    }

    private var pauseOverlay: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 14) {
                    Label("Duraklatıldı", systemImage: "pause.circle.fill")
                        .font(.title2.bold())
                        .foregroundStyle(mint)
                        .accessibilityAddTraits(.isHeader)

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
            VStack(spacing: 18) {
                Image(systemName: "heart.slash.fill")
                    .font(.system(size: 30, weight: .bold)).foregroundStyle(danger)
                Text("Oyun Bitti").font(.title.bold())
                VStack(spacing: 4) {
                    Text("FINAL SKOR").font(.caption2.bold()).tracking(1.5).foregroundStyle(.secondary)
                    Text(manager.score.formatted())
                        .font(.system(size: 42, weight: .heavy, design: .rounded))
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                }
                Label("Süre  \(manager.durationText)", systemImage: "stopwatch.fill")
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
        }
        .disabled(phase != .active)
    }

    private func startGame() {
        manager.reset()
        manuallyPaused = false
        flashOpacity = 0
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

    private func createSceneIfNeeded(for available: CGSize) {
        guard showingGame, scene == nil, available.width > 0, available.height > 0 else { return }
        let board = CGSize(width: GameScene.boardSize.width,
                           height: max(440, GameScene.boardSize.width * available.height / available.width))
        let newScene = GameScene.makeDemo(manager: manager, size: board)
        newScene.reduceMotion = reduceMotion
        scene = newScene
    }

    private func restart() {
        let board = scene?.size ?? GameScene.boardSize
        scene?.suspend()
        manager.reset()
        let replacement = GameScene.makeDemo(manager: manager, size: board)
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
