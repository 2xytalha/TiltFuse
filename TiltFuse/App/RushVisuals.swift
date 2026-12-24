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

    static let endlessMenu = menuRamp(0x1370E0, 0x0C52BA)
    // Restore the original Blitz orange independently of the weekly gold.
    static let blitzMenu = menuRamp(0xC54A06, 0xAB3606)
    static let goldRamp = menuRamp(0xFFE05C, 0xFFB524)
    static let dailyMenu = menuRamp(0x7946E0, 0x5A2AC2)
    static let springGreenRamp = menuRamp(0x76F5A2, 0x32DA7F)
    static let roseRamp = menuRamp(0xFFA5CA, 0xFF6DA8)
    static let turquoiseRamp = menuRamp(0x6AF7F0, 0x24D8DF)
    static let settingsMenu = menuRamp(0x1D74DC, 0x1254B8)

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

    /// Crisp rim-only specular bevel that keeps menu buttons bright and tactile
    /// without tinting or reducing contrast over label text.
    func arcadeGloss(cornerRadius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return overlay {
            shape.inset(by: 2)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.62), .clear, .black.opacity(0.14)],
                        startPoint: .top, endPoint: .bottom
                    ),
                    lineWidth: 1.5
                )
                .allowsHitTesting(false)
        }
        .overlay(shape.strokeBorder(.white.opacity(0.92), lineWidth: 2).allowsHitTesting(false))
    }

    /// Small notification dot shown on menu buttons when unseen rewards or
    /// events are waiting.
    func menuBadgeDot(_ visible: Bool, label: String) -> some View {
        overlay(alignment: .topTrailing) {
            if visible {
                Circle()
                    .fill(TiltFuseColors.pink)
                    .frame(width: 12, height: 12)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                    .shadow(color: TiltFuseColors.ink.opacity(0.24), radius: 2, y: 1)
                    .offset(x: -4, y: 4)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityHint(visible ? label : "")
    }

    /// Compact one-time "New!" pill for a freshly unlocked menu section.
    func menuNewPill(_ visible: Bool, label: String) -> some View {
        overlay(alignment: .topTrailing) {
            if visible {
                Text(label)
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(TiltFuseColors.pink, in: Capsule())
                    .overlay(Capsule().strokeBorder(.white, lineWidth: 1.5))
                    .offset(x: -4, y: -7)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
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
    private let dashboard: Bool
    private let introFinished: Bool
    private let backTitle: String?
    private let backSymbol: String
    private let onBack: (() -> Void)?

    init(animated: Bool = false, tapBackground: Bool = false, introFinished: Bool = true,
         dashboard: Bool = false,
         backTitle: String? = nil, backSymbol: String = "chevron.backward",
         onBack: (() -> Void)? = nil, @ViewBuilder content: () -> Content) {
        self.tapBackground = tapBackground
        self.dashboard = dashboard
        self.introFinished = introFinished
        self.animated = animated
        self.backTitle = backTitle
        self.backSymbol = backSymbol
        self.onBack = onBack
        self.content = content()
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let wide = animated && width >= 760 && width > geometry.size.height
            let maxWidth: CGFloat = dashboard ? (wide ? 960 : (width >= 600 ? 680 : 420))
                : (wide ? 900 : (width >= 600 ? 530 : 390))
            let horizontalPadding: CGFloat = width < 360 ? 12 : 22
            ScrollView {
                content
                    .environment(\.wideMenu, wide)
                    .dynamicTypeSize(width >= 600 && typeSize == .large ? .xLarge : typeSize)
                    .frame(maxWidth: maxWidth)
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, dashboard && introFinished ? 10 : (onBack == nil ? 18 : 8))
                    .padding(.bottom, 18)
                    .frame(maxWidth: .infinity, minHeight: onBack == nil ? geometry.size.height : 0,
                           alignment: dashboard && introFinished ? .top : .center)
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
            .safeAreaInset(edge: .top, spacing: 0) {
                if let onBack, let backTitle {
                    HStack {
                        Button {
                            ArcadeFeedback.click()
                            onBack()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: backSymbol)
                                    .font(.system(.subheadline, design: .rounded, weight: .black))
                                Text(backTitle)
                                    .font(.system(.subheadline, design: .rounded, weight: .heavy))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                            .foregroundStyle(TiltFuseColors.rushBlue)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .arcadeCard(16, fill: .white, accent: TiltFuseColors.rushBlue)
                        }
                        .buttonStyle(ArcadePressStyle(cornerRadius: 16))
                        .accessibilityLabel(backTitle)
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: maxWidth)
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, 8)
                    .padding(.bottom, 6)
                    .frame(maxWidth: .infinity)
                    .background {
                        LinearGradient(
                            colors: [TiltFuseColors.sky.opacity(0.92), TiltFuseColors.sky.opacity(0)],
                            startPoint: .top, endPoint: .bottom
                        )
                        .ignoresSafeArea(edges: .top)
                        .allowsHitTesting(false)
                    }
                }
            }
            .accessibilityAction(.escape) { onBack?() }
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
