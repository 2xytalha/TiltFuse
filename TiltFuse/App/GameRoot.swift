import SpriteKit
import SwiftUI

@MainActor
struct GameRoot: View {
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var manager = GameManager()
    @State private var scene: GameScene?
    @State private var manuallyPaused = false

    private var paused: Bool { phase != .active || manuallyPaused }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("PUAN").font(.caption.bold()).foregroundStyle(.secondary)
                    Text(manager.score.formatted()).font(.largeTitle.bold()).monospacedDigit()
                }
                Spacer()
                VStack(spacing: 3) {
                    Text("SEVİYE").font(.caption.bold()).foregroundStyle(.secondary)
                    Text("\(manager.difficulty.level)").font(.title2.bold()).monospacedDigit()
                    HStack(spacing: 3) {
                        ForEach(manager.difficulty.palette, id: \.self) { color in
                            Circle().fill(Color(uiColor: BlockNode.tint(color))).frame(width: 7, height: 7)
                        }
                    }
                    .accessibilityLabel("\(manager.difficulty.colorCount) renk")
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("KOMBO").font(.caption.bold()).foregroundStyle(.secondary)
                    Text("×\(manager.multiplier)").font(.title2.bold()).monospacedDigit()
                        .foregroundStyle(manager.multiplier > 1 ? .orange : .primary)
                }
            }
            if let scene {
                SpriteView(scene: scene, isPaused: paused, preferredFramesPerSecond: paused ? 30 : 120)
                    .id(ObjectIdentifier(scene))
                    .aspectRatio(GameScene.boardSize.width / GameScene.boardSize.height, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        if paused {
                            Text("Duraklatıldı").bold().padding().background(.regularMaterial, in: Capsule())
                        }
                    }
            }
            Text("Telefonu eğ, blokları fırlat ve aynı renkten en az üçünü birleştir.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            HStack(spacing: 16) {
                Button(manuallyPaused ? "Devam et" : "Duraklat") {
                    if !manuallyPaused { scene?.suspend() }
                    manuallyPaused.toggle()
                }
                Button("Yeniden başla") {
                    scene?.suspend()
                    manager.reset()
                    scene = GameScene.makeDemo(manager: manager)
                    scene?.reduceMotion = reduceMotion
                    manuallyPaused = false
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(red: 0.18, green: 0.38, blue: 0.68))
            .disabled(phase != .active)
        }
        .padding()
        .onAppear {
            if scene == nil { scene = GameScene.makeDemo(manager: manager) }
            scene?.reduceMotion = reduceMotion
            if !paused { manager.haptics.resume(); manager.audio.resume(); manager.tilt.resume() }
        }
        .onDisappear { manager.haptics.suspend(); manager.audio.suspend(); manager.tilt.suspend(); scene?.suspend() }
        .onChange(of: reduceMotion) { _, value in scene?.reduceMotion = value }
        .onChange(of: paused) { _, value in
            if value { manager.haptics.suspend(); manager.audio.suspend(); manager.tilt.suspend() }
            else { manager.haptics.resume(); manager.audio.resume(); manager.tilt.resume() }
        }
        .onChange(of: phase) { _, next in
            if next != .active {
                scene?.suspend()
                manuallyPaused = true
            }
        }
    }
}
