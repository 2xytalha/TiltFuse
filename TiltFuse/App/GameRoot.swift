import SpriteKit
import SwiftUI

@MainActor
struct GameRoot: View {
    @Environment(\.scenePhase) private var phase
    @State private var scene: GameScene?
    @State private var manuallyPaused = false

    private var paused: Bool { phase != .active || manuallyPaused }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("TiltFuse").font(.title.bold())
                Spacer()
                Text("Fizik denemesi").font(.subheadline).foregroundStyle(.secondary)
            }
            if let scene {
                SpriteView(
                    scene: scene,
                    isPaused: paused,
                    preferredFramesPerSecond: paused ? 30 : 120
                )
                .id(ObjectIdentifier(scene))
                .aspectRatio(GameScene.boardSize.width / GameScene.boardSize.height, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    if paused {
                        Text("Duraklatıldı").bold().padding().background(.regularMaterial, in: Capsule())
                    }
                }
            }
            HStack(spacing: 16) {
                Button(manuallyPaused ? "Devam et" : "Duraklat") {
                    manuallyPaused.toggle()
                }
                Button("Yeniden bırak") {
                    scene = GameScene.makeDemo()
                    manuallyPaused = false
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(red: 0.18, green: 0.38, blue: 0.68))
            .disabled(phase != .active)
        }
        .padding()
        .onAppear {
            if scene == nil { scene = GameScene.makeDemo() }
        }
        .onChange(of: phase) { _, next in
            if next != .active { manuallyPaused = true }
        }
    }
}
