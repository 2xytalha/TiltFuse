import SwiftUI

enum TiltFuseColors {
    static let ink = Color(red: 0.045, green: 0.055, blue: 0.10)
    static let panel = Color(red: 0.10, green: 0.13, blue: 0.22)
    static let mint = Color(red: 0.15, green: 0.88, blue: 0.84)
}

struct MainMenu: View {
    let highScore: Int64
    let start: () -> Void
    let openSettings: () -> Void

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 0) {
                    HStack {
                        Spacer()
                        Button(action: openSettings) {
                            Image(systemName: "gearshape")
                                .font(.system(size: 20, weight: .semibold))
                                .frame(width: 48, height: 48)
                                .background(TiltFuseColors.panel, in: RoundedRectangle(cornerRadius: 15))
                        }
                        .buttonStyle(ArcadePressStyle(cornerRadius: 15))
                        .accessibilityLabel("Ayarlar")
                    }
                    Spacer(minLength: 28)
                    VStack(spacing: 24) {
                        VStack(spacing: 18) {
                            Image(systemName: "square.stack.3d.up.fill")
                                .font(.system(size: 48, weight: .medium))
                                .foregroundStyle(TiltFuseColors.mint.gradient)
                                .frame(width: 106, height: 106)
                                .background(TiltFuseColors.panel, in: RoundedRectangle(cornerRadius: 32))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 32)
                                        .strokeBorder(TiltFuseColors.mint.opacity(0.27), lineWidth: 1)
                                }
                                .accessibilityHidden(true)
                            Text("TiltFuse")
                                .font(.largeTitle.weight(.heavy))
                                .accessibilityAddTraits(.isHeader)
                        }
                        VStack(spacing: 7) {
                            Label("En Yüksek Skor", systemImage: "trophy.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(TiltFuseColors.mint)
                            Text(highScore.formatted())
                                .font(.system(.title, design: .rounded, weight: .bold))
                                .monospacedDigit()
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(TiltFuseColors.panel.opacity(0.86), in: RoundedRectangle(cornerRadius: 19))
                        .accessibilityElement(children: .combine)

                        MenuAction("Başla", symbol: "play.fill", action: start)
                    }
                    .frame(maxWidth: 340)
                    .frame(maxWidth: .infinity)
                    Spacer(minLength: 36)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
                .frame(minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background {
            RadialGradient(colors: [TiltFuseColors.panel, TiltFuseColors.ink],
                           center: .init(x: 0.5, y: 0.38), startRadius: 25, endRadius: 450)
                .ignoresSafeArea()
        }
    }
}

struct AudioPreferenceToggles: View {
    @Binding var musicEnabled: Bool
    @Binding var soundEffectsEnabled: Bool

    var body: some View {
        VStack(spacing: 0) {
            Toggle(isOn: $musicEnabled) {
                Label("Müzik", systemImage: "music.note")
            }
            .padding(.vertical, 8)
            Divider()
            Toggle(isOn: $soundEffectsEnabled) {
                Label("Ses Efektleri", systemImage: "speaker.wave.2")
            }
            .padding(.vertical, 8)
        }
        .tint(TiltFuseColors.mint)
    }
}

struct AudioSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var musicEnabled: Bool
    @Binding var soundEffectsEnabled: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                AudioPreferenceToggles(musicEnabled: $musicEnabled, soundEffectsEnabled: $soundEffectsEnabled)
                    .padding(16)
                    .background(TiltFuseColors.panel, in: RoundedRectangle(cornerRadius: 20))
                    .frame(maxWidth: 460)
                    .padding(20)
                    .frame(maxWidth: .infinity)
            }
            .background(TiltFuseColors.ink.ignoresSafeArea())
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bitti") { dismiss() }
                        .buttonStyle(ArcadePressStyle(cornerRadius: 10))
                        .tint(TiltFuseColors.mint)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct MenuAction: View {
    private let title: LocalizedStringKey
    private let symbol: String
    private let primary: Bool
    private let action: () -> Void

    init(_ title: LocalizedStringKey, symbol: String, primary: Bool = true, action: @escaping () -> Void) {
        self.title = title
        self.symbol = symbol
        self.primary = primary
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(primary ? TiltFuseColors.ink : Color.white)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(primary ? TiltFuseColors.mint : TiltFuseColors.ink.opacity(0.72),
                            in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 14))
    }
}

struct ArcadePressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let cornerRadius: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return configuration.label
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(.white.opacity(pressed ? 0.8 : 0), lineWidth: 1.5)
                    .shadow(color: TiltFuseColors.mint.opacity(0.95), radius: 5)
                    .allowsHitTesting(false)
            }
            .scaleEffect(pressed && !reduceMotion ? 1.025 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.10), value: pressed)
    }
}
