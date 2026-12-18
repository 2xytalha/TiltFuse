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

enum TiltFuseColors {
    static let ink = Color(red: 0.10, green: 0.16, blue: 0.36)
    static let panel = Color.white
    static let mint = Color(red: 0, green: 0.48, blue: 0.44)
    static let lime = Color(red: 0.57, green: 1, blue: 0.71)
    static let sky = Color(red: 0.87, green: 0.96, blue: 1)
    static let rim = Color(red: 0.27, green: 0.50, blue: 0.96)
    static let rushBlue = Color(red: 0.05, green: 0.37, blue: 0.78)
    static let rushOrange = Color(red: 0.76, green: 0.30, blue: 0.05)
    static func spectrum(elapsed: Double) -> LinearGradient {
        let phase = 0.52 + elapsed / 96
        func tone(_ offset: Double, _ saturation: Double) -> Color {
            Color(hue: (phase + offset).truncatingRemainder(dividingBy: 1),
                  saturation: saturation, brightness: 1)
        }
        return LinearGradient(colors: [tone(0, 0.27), tone(0.07, 0.09), tone(0.21, 0.22)],
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static let canvas = LinearGradient(colors: [.init(red: 0.74, green: 0.92, blue: 1),
                                                sky, .init(red: 1, green: 0.92, blue: 0.82)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
}

extension View {
    func arcadeCard(_ radius: CGFloat = 25) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        return background(Color.white, in: shape)
            .overlay(shape.strokeBorder(TiltFuseColors.rim, lineWidth: 3))
    }
}

private struct FloatingTiles: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var drifting = false
    private let colors: [Color] = [.cyan, .orange, .pink, .blue, .mint, .yellow]

    var body: some View {
        GeometryReader { geo in
            ForEach(0..<12, id: \.self) { i in
                let side = CGFloat(31 + i % 4 * 9)
                let x = geo.size.width * CGFloat((i * 37 + 7) % 100) / 100
                let y = geo.size.height * (CGFloat(i) + 0.5) / 12
                let duration = 2.4 + Double(i % 5) * 0.45
                let moving = drifting && !reduced
                RoundedRectangle(cornerRadius: 11)
                    .fill(colors[i % colors.count].gradient)
                    .overlay(alignment: .top) {
                        Capsule().fill(.white.opacity(0.7))
                            .frame(width: side * 0.48, height: 3)
                            .padding(.top, 6)
                    }
                    .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(.white.opacity(0.8), lineWidth: 2))
                    .opacity(0.58)
                    .frame(width: side, height: side)
                    .rotationEffect(.degrees(Double(i * 29) + (moving ? 25 : 0)))
                    .position(x: x, y: y)
                    .offset(y: moving ? (i.isMultiple(of: 2) ? 24 : -24) : 0)
                    .animation(reduced ? nil : .easeInOut(duration: duration)
                        .repeatForever(autoreverses: true), value: drifting)
            }
        }
        .onAppear { drifting = true }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct MainMenu: View {
    let start: (GameMode) -> Void
    let openSettings: () -> Void

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 18) {
                    Image("DropRushWordmark")
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 310)
                        .frame(height: geo.size.height < 660 ? 150 : 200)
                        .accessibilityLabel("Drop Rush")
                        .accessibilityAddTraits(.isHeader)

                    VStack(spacing: 12) {
                        Text("OYUN MODU SEÇ")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .tracking(1.25)
                            .foregroundStyle(TiltFuseColors.ink)

                        ForEach(GameMode.allCases, id: \.self) { mode in
                            modeButton(mode)
                        }

                        MenuAction("Ayarlar", symbol: "gearshape.fill", primary: false, action: openSettings)
                    }
                    .padding(18)
                    .arcadeCard(26)
                }
                .frame(maxWidth: 354)
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity, minHeight: geo.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(FloatingTiles().ignoresSafeArea())
    }

    private func modeButton(_ mode: GameMode) -> some View {
        let timed = mode == .blitz
        let accent = timed ? TiltFuseColors.rushOrange : TiltFuseColors.rushBlue
        let bright = timed ? Color(red: 1, green: 0.70, blue: 0.14) : Color(red: 0.03, green: 0.75, blue: 1)
        let fill = timed ? Color(red: 1, green: 0.94, blue: 0.84) : TiltFuseColors.sky
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return Button {
            ArcadeFeedback.click()
            start(mode)
        } label: {
            HStack(spacing: 11) {
                Image(systemName: timed ? "bolt.fill" : "infinity")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(
                        LinearGradient(colors: [bright, accent], startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 13)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(.white.opacity(0.7), lineWidth: 1.5))

                VStack(alignment: .leading, spacing: 5) {
                    Text(mode.title)
                        .font(.system(size: 19, weight: .heavy, design: .rounded))
                        .foregroundStyle(TiltFuseColors.ink)
                    Text(timed ? "2 dakika • Kombolarla süre kazan" : "5 can • Sınırsız süre")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(TiltFuseColors.ink)
                    Label("Rekor  \(GameManager.record(for: mode).formatted())", systemImage: "trophy.fill")
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .monospacedDigit().foregroundStyle(accent)
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill")
                    .font(.caption.bold())
                    .foregroundStyle(accent)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .padding(12)
            .background(fill, in: shape)
            .overlay(shape.strokeBorder(accent.opacity(0.5), lineWidth: 2))
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 18))
        .accessibilityHint("Oyunu başlatır")
    }
}

struct AudioLevels: View {
    @Binding var music: Double
    @Binding var effects: Double

    var body: some View {
        VStack(spacing: 8) {
            VolumeTrack(title: "Müzik", symbol: "music.note", tint: .indigo, value: $music)
            VolumeTrack(title: "Ses Efektleri", symbol: "speaker.wave.2.fill", tint: .pink, value: $effects)
        }
    }
}

private struct VolumeTrack: View {
    let title: String
    let symbol: String
    let tint: Color
    @Binding var value: Double

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label(title, systemImage: symbol)
                Spacer()
                Text(value, format: .percent.precision(.fractionLength(0))).monospacedDigit()
            }.font(.subheadline.bold())
            GeometryReader { geo in
                let width = max(1, geo.size.width - 26)
                let x = width * CGFloat(value)
                ZStack(alignment: .leading) {
                    Capsule().fill(TiltFuseColors.sky).frame(height: 12)
                    Capsule().fill(tint).frame(width: x + 13, height: 12)
                    Circle().fill(.white).overlay(Circle().strokeBorder(tint, lineWidth: 4))
                        .frame(width: 26, height: 26).offset(x: x)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                    value = Double(min(1, max(0, (drag.location.x - 13) / width)))
                })
            }.frame(height: 44)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(value, format: .percent.precision(.fractionLength(0))))
        .accessibilityAdjustableAction { direction in
            value = max(0, min(1, value + (direction == .increment ? 0.01 : -0.01)))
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
        Button {
            ArcadeFeedback.click()
            action()
        } label: {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(TiltFuseColors.ink)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(primary ? TiltFuseColors.lime : TiltFuseColors.sky,
                            in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(primary ? TiltFuseColors.mint : TiltFuseColors.rim, lineWidth: 2.5))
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
                    .allowsHitTesting(false)
            }
            .scaleEffect(pressed && !reduceMotion ? 1.025 : 1)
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
        VStack(spacing: 10) {
            Button {
                ArcadeFeedback.click()
                expanded.toggle()
            } label: {
                HStack {
                    Label("Eğim Ayarları", systemImage: "gyroscope")
                    Spacer()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                }.frame(minHeight: 44)
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 12))
            if expanded {
                Button {
                    ArcadeFeedback.click()
                    enabled.toggle()
                } label: {
                    HStack {
                        Text("Eğim kontrolü")
                        Spacer()
                        chip(enabled ? "Açık" : "Kapalı", selected: enabled)
                    }
                }
                .buttonStyle(ArcadePressStyle(cornerRadius: 12))
                if enabled {
                    HStack(spacing: 5) {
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
        .font(.subheadline.bold())
        .padding(12)
        .arcadeCard(18)
    }

    private func chip(_ title: String, selected: Bool) -> some View {
        Text(title).font(.footnote.bold()).lineLimit(1).minimumScaleFactor(0.7)
            .frame(minWidth: 56, maxWidth: .infinity, minHeight: 44)
            .background(selected ? TiltFuseColors.lime : TiltFuseColors.sky, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(selected ? TiltFuseColors.mint : TiltFuseColors.rim, lineWidth: 2))
    }
}
