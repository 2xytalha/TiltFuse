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
    @State private var assembled = false

    var body: some View {
        ZStack {
            // Initialize the menu and its services once, underneath the intro.
            GameRoot(introFinished: !showingIntro)
                .allowsHitTesting(!showingIntro)
                .accessibilityHidden(showingIntro)
            if showingIntro {
                ZStack {
                    Color("LaunchSky").ignoresSafeArea()
                    VStack(spacing: 8) {
                        ZStack {
                            tile(.honey, x: -32, y: 26, delay: 0)
                            tile(.coral, x: 32, y: 26, delay: 0.12)
                            tile(.blue, x: 0, y: -38, delay: 0.26)
                        }
                        .frame(height: 148)
                        Image("DropRushWordmark")
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 224)
                            .accessibilityLabel("DropRush!")
                    }
                }
                .transition(.opacity)
                .zIndex(1)
                .task {
                    assembled = true
                    do {
                        try await Task.sleep(for: .milliseconds(reduceMotion ? 240 : 1370))
                    } catch { return }
                    withAnimation(.easeOut(duration: reduceMotion ? 0.16 : 0.23)) { showingIntro = false }
                }
            }
        }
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
