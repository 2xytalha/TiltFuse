import SwiftUI

/// Only the focused item animates. Thumbnails stay still, including while
/// scrolling. Reuse the scene rasters without creating a second SKScene.
struct CosmeticPreview: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    let item: Cosmetic
    let theme: BlockTheme
    @State private var moving = false

    private var animate: Bool {
        phase == .active && !reduceMotion && !ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                TiltFuseColors.sky
                switch item {
                case .block(let material):
                    blocks(material, width: size.width, height: size.height)
                case .trail(let style):
                    falling(style, height: size.height)
                case .burst(let style):
                    explosion(style, side: min(size.width, size.height))
                case .music, .sound:
                    GlossyArtImage(asset: item.category.glossyAsset, size: 82, fallbackSymbol: item.category.symbol)
                case .field(let style):
                    Image(uiImage: CosmeticArt.fieldPreview(style))
                        .resizable()
                        .scaledToFill()
                        .frame(width: size.width, height: size.height)
                        .clipped()
                    blocks(theme, width: size.width, height: size.height * 0.62)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipped()
        }
        .accessibilityHidden(true)
        .onChange(of: animate, initial: true) { _, enabled in moving = enabled }
        .onDisappear { moving = false }
    }

    private func drift(_ duration: Double) -> Animation? {
        animate ? .easeInOut(duration: duration).repeatForever(autoreverses: true) : nil
    }

    private func blocks(_ material: BlockTheme, width: CGFloat, height: CGFloat) -> some View {
        let side = min(height * 0.75, width * 0.33)
        let colors: [BlockColor] = [.coral, .violet, .mint]
        return HStack(spacing: -side * 0.04) {
            ForEach(colors.indices, id: \.self) { index in
                ThemedBlockFace(color: colors[index], theme: material)
                    .frame(width: side, height: side)
                    .rotationEffect(.degrees(Double(index - 1) * (moving ? 10 : 4)))
                    .offset(y: moving == (index == 1) ? -side * 0.10 : side * 0.07)
                    .animation(drift(1.25), value: moving)
            }
        }
    }

    private func falling(_ style: TrailStyle, height: CGFloat) -> some View {
        let side = min(48, height * 0.44)
        return ZStack(alignment: .bottom) {
            Image(uiImage: CosmeticArt.ribbon(style).image).resizable()
                .frame(width: side * 0.44, height: height)
                .offset(y: -side * 0.36)
            ThemedBlockFace(color: .blue, theme: theme).frame(width: side, height: side)
        }
        .offset(y: moving ? 0 : -height * 0.23)
        .animation(drift(0.95), value: moving)
    }

    private func explosion(_ style: BurstStyle, side: CGFloat) -> some View {
        let art = CosmeticArt.particle(style).image
        let radius = side * (moving ? 0.38 : (animate ? 0.14 : 0.34))
        return ZStack {
            Image(uiImage: art)
                .resizable()
                .scaledToFit()
                .frame(width: side * 0.55, height: side * 0.55)
                .scaleEffect(moving ? 1.05 : 0.72)
                .opacity(moving ? 0.48 : 0.23)
            ForEach(0..<8, id: \.self) { index in
                Image(uiImage: art).resizable().scaledToFit()
                    .frame(width: side * 0.18, height: side * 0.18)
                    .rotationEffect(.degrees(moving ? 70 : 0))
                    .offset(y: -radius)
                    .rotationEffect(.degrees(Double(index * 45)))
                    .opacity(moving ? 0.58 : 0.95)
            }
            ThemedBlockFace(color: .coral, theme: theme)
                .frame(width: side * 0.46, height: side * 0.46)
                .scaleEffect(moving ? 0.74 : 1)
        }
        .animation(animate ? .easeOut(duration: 1.05).repeatForever(autoreverses: false) : nil, value: moving)
    }
}
