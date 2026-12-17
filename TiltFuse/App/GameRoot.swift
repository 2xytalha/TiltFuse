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
    @AppStorage("tiltfuse.musicEnabled") private var musicEnabled = true
    @AppStorage("tiltfuse.soundEffectsEnabled") private var soundEffectsEnabled = true
    @AppStorage("tiltfuse.tiltEnabled") private var tiltEnabled = true
    @AppStorage("tiltfuse.tiltSensitivity") private var tiltSensitivity = 1
    @State private var recenterQueued = false

    private let ink = TiltFuseColors.ink
    private let panel = TiltFuseColors.panel
    private let mint = TiltFuseColors.mint
    private let danger = Color(red: 1, green: 0.27, blue: 0.32)
    private var isPlaying: Bool {
        showingGame && scene != nil && phase == .active && !manuallyPaused && !manager.isGameOver
    }

    private var playback: AudioPlayback {
        AudioPlayback(active: phase == .active, inGame: showingGame, paused: manuallyPaused,
                      gameOver: manager.isGameOver, musicEnabled: musicEnabled,
                      effectsEnabled: soundEffectsEnabled)
    }

    var body: some View {
        Group {
            if showingGame {
                gameplay
            } else {
                MainMenu(highScore: manager.highScore, start: startGame) { showingSettings = true }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ink.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingSettings) {
            AudioSettingsSheet(musicEnabled: $musicEnabled, soundEffectsEnabled: $soundEffectsEnabled)
        }
        .onAppear {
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
                    panel
                    if let scene {
                        SpriteView(scene: scene, isPaused: !isPlaying, preferredFramesPerSecond: isPlaying ? 120 : 30)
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
                        .strokeBorder(
                            LinearGradient(colors: [mint.opacity(0.70), .white.opacity(0.17),
                                                    .indigo.opacity(0.66), mint.opacity(0.41)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1.6
                        )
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
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("SKOR").font(.caption2.weight(.semibold)).tracking(1.4).foregroundStyle(.secondary)
                    Text(manager.score.formatted())
                        .font(.system(size: 35, weight: .bold, design: .rounded))
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
                }
                Spacer(minLength: 5)
                VStack(alignment: .trailing, spacing: 3) {
                    Text("KOMBO").font(.caption2.weight(.semibold)).tracking(1.4).foregroundStyle(.secondary)
                    Text("×\(manager.multiplier)")
                        .font(.system(size: 25, weight: .heavy, design: .rounded))
                        .monospacedDigit().foregroundStyle(manager.multiplier > 1 ? mint : .white)
                        .lineLimit(1).minimumScaleFactor(0.65)
                }
                Button {
                    scene?.suspend()
                    manuallyPaused = true
                } label: {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(panel, in: RoundedRectangle(cornerRadius: 15))
                }
                .buttonStyle(ArcadePressStyle(cornerRadius: 15))
                .accessibilityLabel("Duraklat")
                .disabled(!isPlaying)
            }
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    ForEach(0..<RoundLives.maximum, id: \.self) { index in
                        Image(systemName: index < manager.lives ? "heart.fill" : "heart")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(index < manager.lives ? danger : .white.opacity(0.20))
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
        .background(panel.opacity(0.78), in: RoundedRectangle(cornerRadius: 20))
    }

    private var pauseOverlay: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 14) {
                    Label("Duraklatıldı", systemImage: "pause.circle.fill")
                        .font(.title2.bold())
                        .foregroundStyle(mint)
                        .accessibilityAddTraits(.isHeader)

                    AudioPreferenceToggles(musicEnabled: $musicEnabled, soundEffectsEnabled: $soundEffectsEnabled)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(ink, in: RoundedRectangle(cornerRadius: 14))

                    DisclosureGroup("Eğim Ayarları") {
                        VStack(spacing: 10) {
                            Toggle("Eğim kontrolü", isOn: $tiltEnabled)
                            if tiltEnabled {
                                Picker("Eğim hassasiyeti", selection: $tiltSensitivity) {
                                    Text("Düşük").tag(0)
                                    Text("Normal").tag(1)
                                    Text("Yüksek").tag(2)
                                }
                                .pickerStyle(.segmented)
                                Button(recenterQueued ? "Devam edince merkezlenecek" : "Eğimi yeniden merkezle") {
                                    manager.tilt.recenter()
                                    recenterQueued = true
                                }
                                .buttonStyle(ArcadePressStyle(cornerRadius: 10))
                                .disabled(recenterQueued)
                                .font(.subheadline)
                            }
                        }
                        .padding(.top, 8)
                    }
                    .tint(mint)

                    VStack(spacing: 8) {
                        MenuAction("Devam Et", symbol: "play.fill") { manuallyPaused = false }
                        MenuAction("Yeniden Başlat", symbol: "arrow.clockwise", primary: false) { restart() }
                        MenuAction("Ana Menü", symbol: "house", primary: false) { returnToMainMenu() }
                    }
                }
                .padding(20)
                .frame(maxWidth: 340)
                .background(panel, in: RoundedRectangle(cornerRadius: 25))
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(.black.opacity(0.76))
        .disabled(phase != .active)
    }

    private var gameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.78)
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
                HStack {
                    Image(systemName: "trophy.fill").foregroundStyle(.yellow)
                    Text("En Yüksek Skor").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Text(manager.highScore.formatted()).font(.subheadline.bold()).monospacedDigit()
                }
                .padding(12)
                .background(ink, in: RoundedRectangle(cornerRadius: 12))
                MenuAction("Yeniden Oyna", symbol: "arrow.clockwise") { restart() }
                Button("Ana Menü") { returnToMainMenu() }
                    .buttonStyle(ArcadePressStyle(cornerRadius: 10))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 44)
            }
            .padding(24)
            .frame(maxWidth: 300)
            .background(panel, in: RoundedRectangle(cornerRadius: 25))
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
