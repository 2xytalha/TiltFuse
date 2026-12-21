import SwiftUI

/// Shared visual language. Keep the game field and all menu chrome in one palette.
enum TiltFuseColors {
    static let ink = Color(red: 0.10, green: 0.16, blue: 0.36)
    static let mutedInk = Color(red: 0.30, green: 0.39, blue: 0.54)
    static let rushBlue = Color(red: 0.05, green: 0.34, blue: 0.77)
    static let electric = Color(red: 0.02, green: 0.65, blue: 0.96)
    static let rushOrange = Color(red: 0.76, green: 0.30, blue: 0.05)
    static let gold = Color(red: 1, green: 0.71, blue: 0.20)
    static let pink = Color(red: 0.85, green: 0.15, blue: 0.38)
    static let mint = Color(red: 0, green: 0.48, blue: 0.44)
    static let sky = Color(red: 0.89, green: 0.96, blue: 1)
    static let cream = Color(red: 1, green: 0.95, blue: 0.84)
    static let iris = Color(red: 0.94, green: 0.93, blue: 1)
    static let mintWash = Color(red: 0.88, green: 0.99, blue: 0.96)
    static let rose = Color(red: 1, green: 0.91, blue: 0.94)
    static let rim = Color(red: 0.42, green: 0.64, blue: 0.91)

    static let dailyInk = Color(red: 0.32, green: 0.16, blue: 0.68)
    static let dailyRamp = LinearGradient(
        colors: [Color(red: 0.46, green: 0.29, blue: 0.85), dailyInk],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let blueRamp = LinearGradient(
        colors: [Color(red: 0.02, green: 0.48, blue: 0.88), rushBlue],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    private static func menuRamp(_ from: UInt32, _ to: UInt32) -> LinearGradient {
        func color(_ rgb: UInt32) -> Color {
            Color(red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
        }
        return LinearGradient(colors: [color(from), color(to)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static let endlessMenu = menuRamp(0x1764D0, 0x124BB2)
    static let goldRamp = menuRamp(0xC54A06, 0xAB3606)
    static let dailyMenu = menuRamp(0x8042DA, 0x612BBF)
    static let springGreenRamp = menuRamp(0x087B60, 0x056650)
    static let roseRamp = menuRamp(0xCA3069, 0xAB2058)
    static let turquoiseRamp = menuRamp(0x08758D, 0x085D80)
    static let settingsMenu = menuRamp(0x215BB8, 0x164596)

    static let canvas = LinearGradient(
        colors: [Color(red: 0.73, green: 0.93, blue: 1), sky, cream],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static func spectrum(elapsed: Double) -> LinearGradient {
        let phase = 0.52 + elapsed / 96
        func tone(_ offset: Double, _ saturation: Double) -> Color {
            Color(hue: (phase + offset).truncatingRemainder(dividingBy: 1),
                  saturation: saturation, brightness: 1)
        }
        return LinearGradient(colors: [tone(0, 0.24), tone(0.07, 0.08), tone(0.21, 0.19)],
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

extension View {
    func arcadeCard(_ radius: CGFloat = 24, fill: Color = .white,
                    accent: Color = TiltFuseColors.rim) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background(fill, in: shape)
            .overlay(shape.strokeBorder(accent.opacity(0.48), lineWidth: 1.5).allowsHitTesting(false))
            .overlay(shape.inset(by: 2).strokeBorder(.white.opacity(0.9), lineWidth: 1).allowsHitTesting(false))
    }
}

/// One scroll container per menu. It centers short pages and gives compact
/// screens and large accessibility fonts enough scrollable room.
extension EnvironmentValues {
    @Entry var wideMenu: Bool = false
}

struct RushPage<Content: View>: View {
    let animated: Bool
    private let content: Content

    @Environment(\.dynamicTypeSize) private var typeSize
    private let tapBackground: Bool
    private let introFinished: Bool

    init(animated: Bool = false, tapBackground: Bool = false, introFinished: Bool = true,
         @ViewBuilder content: () -> Content) {
        self.tapBackground = tapBackground
        self.introFinished = introFinished
        self.animated = animated
        self.content = content()
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let wide = animated && width >= 760 && width > geometry.size.height
            ScrollView {
                content
                    .environment(\.wideMenu, wide)
                    .dynamicTypeSize(width >= 600 && typeSize == .large ? .xLarge : typeSize)
                    .frame(maxWidth: wide ? 900 : (width >= 600 ? 530 : 390))
                    .padding(.horizontal, width < 360 ? 12 : 22)
                    .padding(.vertical, 18)
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                    .background {
                        if tapBackground {
                            Color.clear.contentShape(Rectangle())
                                .onTapGesture { ArcadeFeedback.click() }
                                .accessibilityHidden(true)
                        }
                    }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        .background {
            RushBackdrop(animated: animated && introFinished).ignoresSafeArea()
            if !introFinished { Color("LaunchSky").ignoresSafeArea().transition(.opacity) }
        }
    }
}

/// A quiet, light stage for the original Drop Rush wordmark and colorful tiles.
private struct RushBackdrop: View {
    let animated: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drifting = false
    private let tints: [Color] = [TiltFuseColors.electric, TiltFuseColors.gold,
                                  TiltFuseColors.pink, TiltFuseColors.rushBlue,
                                  TiltFuseColors.mint, TiltFuseColors.gold]

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                TiltFuseColors.canvas
                RadialGradient(colors: [.white.opacity(0.80), .white.opacity(0)],
                               center: .top, startRadius: 20, endRadius: 460)
                ForEach(tints.indices, id: \.self) { i in
                    let side = CGFloat(38 + i % 3 * 13)
                    let x = geometry.size.width * (i.isMultiple(of: 2) ? 0.04 : 0.96)
                    let y = geometry.size.height * (CGFloat(i) + 0.5) / CGFloat(tints.count)
                    let moving = animated && drifting && !reduceMotion
                    RushBlockFace(tint: tints[i])
                        .frame(width: side, height: side)
                        .rotationEffect(.degrees(Double(i * 21 - 35) + (moving ? 14 : 0)))
                        .position(x: x, y: y)
                        .offset(y: moving ? (i.isMultiple(of: 2) ? 18 : -18) : 0)
                        .opacity(animated ? 0.42 : 0.22)
                        .animation(animated && !reduceMotion
                                   ? .easeInOut(duration: 3.1 + Double(i) * 0.35).repeatForever(autoreverses: true)
                                   : nil, value: drifting)
                }
            }
            .clipped()
        }
        .onAppear { drifting = animated && !reduceMotion }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// Lightweight toy-like block face for decorative menu tiles.
struct RushBlockFace: View {
    let tint: Color
    var body: some View {
        GeometryReader { geometry in
            let side = max(1, min(geometry.size.width, geometry.size.height))
            let shape = RoundedRectangle(cornerRadius: side * 0.24, style: .continuous)
            ZStack {
                shape.fill(tint)
                shape.fill(LinearGradient(colors: [.white.opacity(0.5), .clear, .black.opacity(0.30)],
                                          startPoint: .topLeading, endPoint: .bottomTrailing))
                RoundedRectangle(cornerRadius: side * 0.18)
                    .fill(tint.gradient)
                    .overlay {
                        RoundedRectangle(cornerRadius: side * 0.18)
                            .strokeBorder(.white.opacity(0.50), lineWidth: 1)
                    }
                    .padding(side * 0.10)
                    .offset(y: -side * 0.025)
                Capsule().fill(.white.opacity(0.85))
                    .frame(width: side * 0.43, height: max(1, side * 0.065))
                    .offset(y: -side * 0.27)
            }
            .overlay(shape.strokeBorder(.white.opacity(0.75), lineWidth: 1))
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityHidden(true)
    }
}

struct RushHeader: View {
    let title: String
    let symbol: String
    let accent: Color
    var subtitle: String? = nil

    var body: some View {
        VStack(spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(accent.gradient, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.75), lineWidth: 2))
                .accessibilityHidden(true)
            Text(title)
                .font(.system(.largeTitle, design: .rounded, weight: .black))
                .foregroundStyle(TiltFuseColors.ink)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .foregroundStyle(TiltFuseColors.mutedInk)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
    }
}
