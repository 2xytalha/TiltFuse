import SwiftUI
import UIKit

@MainActor
enum ArcadeFeedback {
    private static let impact = UIImpactFeedbackGenerator(style: .light)

    private static var lastTap = -Double.infinity

    static func click() {
        // Button actions and the menu-wide tap gesture can share one touch.
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastTap > 0.055 else { return }
        lastTap = now
        let defaults = UserDefaults.standard
        let legacy = (defaults.object(forKey: "tiltfuse.soundEffectsEnabled") as? Bool) ?? true
        let volume = defaults.object(forKey: "tiltfuse.effectsVolume") as? Double
        MenuTap.play(volume: volume ?? (legacy ? 1 : 0))
        impact.impactOccurred()
    }
}

struct MainMenu: View {
    let start: (GameMode) -> Void
    let openSettings: () -> Void

    var body: some View {
        RushPage(animated: true) {
            VStack(spacing: 16) {
                HStack {
                    Spacer()
                    Button {
                        ArcadeFeedback.click()
                        openSettings()
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 21, weight: .bold))
                            .foregroundStyle(TiltFuseColors.rushBlue)
                            .frame(width: 48, height: 48)
                            .arcadeCard(18)
                    }
                    .buttonStyle(ArcadePressStyle(cornerRadius: 18))
                    .accessibilityLabel("Ayarlar")
                }

                Image("DropRushWordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 320, maxHeight: 218)
                    .accessibilityLabel("Drop Rush")
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, 6)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Oyun modunu seç")
                        .font(.system(.subheadline, design: .rounded, weight: .heavy))
                        .foregroundStyle(TiltFuseColors.ink)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.leading, 5)
                    ForEach(GameMode.allCases, id: \.self) { mode in
                        modeButton(mode)
                    }
                }
            }
        }
    }

    private func modeButton(_ mode: GameMode) -> some View {
        let timed = mode == .blitz
        let foreground = timed ? TiltFuseColors.ink : Color.white
        let accent = timed ? TiltFuseColors.rushOrange : TiltFuseColors.rushBlue
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        return Button {
            ArcadeFeedback.click()
            start(mode)
        } label: {
            VStack(alignment: .leading, spacing: 13) {
                HStack(spacing: 12) {
                    Image(systemName: timed ? "bolt.fill" : "infinity")
                        .font(.system(size: 29, weight: .black))
                        .foregroundStyle(timed ? TiltFuseColors.rushOrange : TiltFuseColors.rushBlue)
                        .frame(width: 55, height: 55)
                        .background(.white, in: RoundedRectangle(cornerRadius: 18))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(mode.title)
                            .font(.system(.title2, design: .rounded, weight: .black))
                            .lineLimit(1)
                            .minimumScaleFactor(0.70)
                        Text(timed ? "2 dakika · Kombolarla süre kazan" : "5 can · Sınırsız süre")
                            .font(.system(.caption, design: .rounded, weight: .semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }

                HStack(spacing: 9) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label("Rekor", systemImage: "trophy.fill")
                            .font(.system(.caption2, design: .rounded, weight: .bold))
                        Text(GameManager.record(for: mode).formatted())
                            .font(.system(.title3, design: .rounded, weight: .heavy))
                            .monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Spacer(minLength: 0)
                    Label("Başla", systemImage: "play.fill")
                        .font(.system(.subheadline, design: .rounded, weight: .heavy))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 40)
                        .background(.white, in: Capsule())
                }
                .padding(5)
                .background(.white.opacity(timed ? 0.32 : 0.16), in: RoundedRectangle(cornerRadius: 18))
            }
            .foregroundStyle(foreground)
            .padding(15)
            .background(timed ? TiltFuseColors.goldRamp : TiltFuseColors.blueRamp, in: shape)
            .overlay(shape.strokeBorder(.white, lineWidth: 2))
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 26))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Oyunu başlatır")
    }
}

struct AudioLevels: View {
    @Binding var music: Double
    @Binding var effects: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Ses", systemImage: "waveform")
                .font(.system(.headline, design: .rounded, weight: .heavy))
                .foregroundStyle(TiltFuseColors.ink)
                .accessibilityAddTraits(.isHeader)
            VolumeTrack(title: "Müzik", symbol: "music.note", tint: TiltFuseColors.rushBlue, value: $music)
            Rectangle().fill(TiltFuseColors.sky).frame(height: 1).accessibilityHidden(true)
            VolumeTrack(title: "Ses Efektleri", symbol: "speaker.wave.2.fill", tint: TiltFuseColors.pink, value: $effects)
        }
        .padding(17)
        .arcadeCard()
    }
}

private struct VolumeTrack: View {
    let title: String
    let symbol: String
    let tint: Color
    @Binding var value: Double

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 9) {
                Image(systemName: symbol)
                    .foregroundStyle(tint)
                    .frame(width: 32, height: 32)
                    .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
                Text(title)
                    .foregroundStyle(TiltFuseColors.ink)
                Spacer()
                Text(value, format: .percent.precision(.fractionLength(0)))
                    .monospacedDigit()
                    .foregroundStyle(tint)
            }
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            GeometryReader { geometry in
                let width = max(1, geometry.size.width - 28)
                let x = width * CGFloat(min(1, max(0, value)))
                ZStack(alignment: .leading) {
                    Capsule().fill(TiltFuseColors.sky).frame(height: 10)
                    Capsule().fill(LinearGradient(colors: [tint.opacity(0.58), tint],
                                                   startPoint: .leading, endPoint: .trailing))
                        .frame(width: x + 14, height: 10)
                    Circle().fill(.white)
                        .overlay(Circle().strokeBorder(tint, lineWidth: 3))
                        .overlay(Circle().fill(tint).padding(9))
                        .frame(width: 28, height: 28).offset(x: x)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                    value = Double(min(1, max(0, (drag.location.x - 14) / width)))
                })
            }
            .frame(height: 44)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(value, format: .percent.precision(.fractionLength(0))))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(1, value + 0.05)
            case .decrement: value = max(0, value - 0.05)
            @unknown default: break
            }
        }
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
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        Button {
            ArcadeFeedback.click()
            action()
        } label: {
            Label(title, systemImage: symbol)
                .font(.system(.headline, design: .rounded, weight: .heavy))
                .foregroundStyle(primary ? Color.white : TiltFuseColors.rushBlue)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background {
                    if primary { shape.fill(TiltFuseColors.blueRamp) }
                    else { shape.fill(Color.white) }
                }
                .overlay(shape.strokeBorder(primary ? Color.white : TiltFuseColors.rim.opacity(0.68), lineWidth: 1.8))
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 18))
    }
}

struct ArcadePressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled
    let cornerRadius: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return configuration.label
            .contentShape(shape)
            .overlay {
                shape.strokeBorder(.white.opacity(pressed ? 0.96 : 0), lineWidth: 3)
                    .shadow(color: pressed ? TiltFuseColors.electric.opacity(0.65) : .clear, radius: 5)
                    .allowsHitTesting(false)
            }
            .opacity(enabled ? 1 : 0.54)
            .scaleEffect(pressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.10), value: pressed)
    }
}

struct TiltOptions: View {
    @Binding var enabled: Bool
    @Binding var sensitivity: Int
    let queued: Bool
    let recenter: () -> Void
    @State private var expanded = false
    private let names = ["Düşük", "Normal", "Yüksek"]

    var body: some View {
        VStack(spacing: 9) {
            Button {
                ArcadeFeedback.click()
                expanded.toggle()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "gyroscope")
                        .foregroundStyle(TiltFuseColors.mint)
                        .frame(width: 36, height: 36)
                        .background(TiltFuseColors.mintWash, in: RoundedRectangle(cornerRadius: 12))
                    Text("Eğim Ayarları")
                        .font(.system(.headline, design: .rounded, weight: .heavy))
                    Spacer()
                    Text(enabled ? "Açık" : "Kapalı")
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .foregroundStyle(TiltFuseColors.mutedInk)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption.bold())
                        .foregroundStyle(TiltFuseColors.rushBlue)
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 12))
            .accessibilityHint(expanded ? "Seçenekleri gizler" : "Seçenekleri gösterir")
            if expanded {
                Rectangle().fill(TiltFuseColors.sky).frame(height: 1).accessibilityHidden(true)
                Button {
                    ArcadeFeedback.click()
                    enabled.toggle()
                } label: {
                    HStack {
                        Text("Eğim kontrolü")
                        Spacer(minLength: 8)
                        chip(enabled ? "Açık" : "Kapalı", selected: enabled)
                            .frame(maxWidth: 84)
                    }
                }
                .buttonStyle(ArcadePressStyle(cornerRadius: 12))
                if enabled {
                    Text("Hassasiyet")
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .foregroundStyle(TiltFuseColors.mutedInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 6) {
                        ForEach(names.indices, id: \.self) { index in
                            Button {
                                ArcadeFeedback.click()
                                sensitivity = index
                            } label: {
                                chip(names[index], selected: sensitivity == index)
                            }
                            .buttonStyle(ArcadePressStyle(cornerRadius: 12))
                            .accessibilityAddTraits(sensitivity == index ? .isSelected : [])
                        }
                    }
                    MenuAction(queued ? "Merkezleme bekliyor" : "Eğimi merkezle",
                               symbol: "scope", primary: false, action: recenter)
                        .disabled(queued)
                }
            }
        }
        .font(.system(.subheadline, design: .rounded, weight: .bold))
        .foregroundStyle(TiltFuseColors.ink)
        .padding(15)
        .arcadeCard()
    }

    private func chip(_ title: String, selected: Bool) -> some View {
        Text(title)
            .font(.system(.footnote, design: .rounded, weight: .heavy))
            .foregroundStyle(selected ? Color.white : TiltFuseColors.rushBlue)
            .lineLimit(1).minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(selected ? TiltFuseColors.rushBlue : TiltFuseColors.sky, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(selected ? Color.white.opacity(0.7) : TiltFuseColors.rim.opacity(0.45), lineWidth: 1.5))
    }
}
