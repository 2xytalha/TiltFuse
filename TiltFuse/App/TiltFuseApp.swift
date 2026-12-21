import SwiftUI

@main
struct TiltFuseApp: App {
    var body: some Scene {
        WindowGroup { LaunchRoot() }
    }
}

private struct LaunchRoot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingIntro = true

    var body: some View {
        GameRoot(introFinished: !showingIntro)
            .allowsHitTesting(!showingIntro)
            .accessibilityHidden(showingIntro)
            .task {
                do {
                    try await Task.sleep(for: .milliseconds(reduceMotion ? 240 : 1370))
                } catch { return }
                withAnimation(.easeOut(duration: reduceMotion ? 0.16 : 0.25)) { showingIntro = false }
            }
    }
}

struct IntroBlocks: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var assembled = false

    var body: some View {
        ZStack {
            tile(.honey, x: -32, y: 26, delay: 0)
            tile(.coral, x: 32, y: 26, delay: 0.12)
            tile(.blue, x: 0, y: -38, delay: 0.26)
        }
        .frame(height: 148)
        .onAppear { assembled = true }
    }

    private func tile(_ color: BlockColor, x: CGFloat, y: CGFloat, delay: Double) -> some View {
        let ready = assembled || reduceMotion
        return ThemedBlockFace(color: color, theme: .classic)
            .frame(width: 72, height: 72)
            .rotationEffect(.degrees(ready ? 0 : (x < 0 ? -35 : 35)))
            .offset(x: ready ? x : x * 4, y: ready ? y : y * 4)
            .opacity(ready ? 1 : 0)
            .animation(reduceMotion ? nil : .spring(duration: 0.82, bounce: 0.25).delay(delay),
                       value: assembled)
    }
}
