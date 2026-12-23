import SwiftUI
import UIKit

@MainActor
enum ArcadeFeedback {
    private static let impact = UIImpactFeedbackGenerator(style: .light)

    static func click() {
        let defaults = UserDefaults.standard
        let legacy = (defaults.object(forKey: "tiltfuse.soundEffectsEnabled") as? Bool) ?? true
        let volume = defaults.object(forKey: "tiltfuse.effectsVolume") as? Double
        MenuTap.play(volume: volume ?? (legacy ? 1 : 0))
        if (defaults.object(forKey: "tiltfuse.hapticsEnabled") as? Bool) ?? true {
            impact.impactOccurred()
        }
    }
}

private struct GameLanguageKey: EnvironmentKey {
    static let defaultValue = GameLanguage.en
}

extension EnvironmentValues {
    var gameLanguage: GameLanguage {
        get { self[GameLanguageKey.self] }
        set { self[GameLanguageKey.self] = newValue }
    }
}

struct SettingsRow: View {
    enum Item { case language, about }
    @Environment(\.gameLanguage) private var language
    let item: Item
    private var title: String { language(item == .language ? .language : .about) }
    private var value: String { item == .language ? language.nativeName : "Drop Rush" }
    let open: () -> Void

    var body: some View {
        Button {
            ArcadeFeedback.click()
            open()
        } label: {
            HStack(spacing: 10) {
                Group {
                    if item == .language { Text("🌍") }
                    else { Image(systemName: "info.circle.fill") }
                }
                    .font(.title2)
                    .foregroundStyle(TiltFuseColors.dailyInk)
                    .frame(width: 36, height: 36)
                    .background(TiltFuseColors.iris, in: RoundedRectangle(cornerRadius: 12))
                Text(title)
                    .font(.system(.headline, design: .rounded, weight: .heavy))
                Spacer(minLength: 2)
                HStack(spacing: 6) {
                    Text(value)
                    Image(systemName: "chevron.right").font(.caption.bold())
                }
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .lineLimit(1).minimumScaleFactor(0.75)
                .foregroundStyle(TiltFuseColors.rushBlue)
                .padding(.horizontal, 12).padding(.vertical, 9)
                .background(TiltFuseColors.sky, in: Capsule())
            }
            .foregroundStyle(TiltFuseColors.ink)
            .padding(15)
            .arcadeCard()
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 24))
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}

struct MainMenu: View {
    @Environment(\.gameLanguage) private var language
    @Environment(\.wideMenu) private var wide
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let introFinished: Bool
    let savedEndless: EndlessSave?
    let start: (GameMode) -> Void
    let resumeEndless: () -> Void
    let openSettings: () -> Void
    let openLeaderboards: () -> Void
    let openCollection: (CollectionPage) -> Void
    @ObservedObject var collection: CollectionStore
    @ObservedObject var career: CareerStore
    @ObservedObject var menuUX: MenuUXStore
    let openCareer: () -> Void
    let openEvent: () -> Void
    @State private var endlessExpanded = false

    var body: some View {
        let layout = wide ? AnyLayout(HStackLayout(alignment: .top, spacing: 24)) : AnyLayout(VStackLayout(spacing: 14))
        let large = sizeClass == .regular
        return RushPage(animated: true, tapBackground: true, introFinished: introFinished) {
            TimelineView(.everyMinute) { context in
                let badges = menuUX.badges(collection: collection.progress, career: career.summary, now: context.date)
                VStack(spacing: 14) {
                    topBar(large: large, badges: badges)

                    if introFinished, !menuUX.pendingAnnouncements.isEmpty {
                        unlockAnnouncement(menuUX.pendingAnnouncements)
                    }

                    layout {
                        modes.frame(maxWidth: .infinity)
                        shortcuts(badges: badges).frame(maxWidth: .infinity)
                    }
                    .opacity(introFinished ? 1 : 0)
                    .offset(y: introFinished || reduceMotion ? 0 : 8)
                    .overlay {
                        if !introFinished {
                            IntroBlocks().transition(.opacity).allowsHitTesting(false)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func unlockAnnouncement(_ pending: [MenuFeature]) -> some View {
        let showingCollection = pending.contains(.collection)
        let features: [MenuFeature] = showingCollection ? [.collection] : pending
        let title = showingCollection
            ? language(.newBadge) + " · " + language(.blockThemes)
            : language(.newBadge) + " · " + CareerCopy.career.text(language) + " & " + WeeklyCopy.short.text(language)
        let detail = language(showingCollection ? .unlockCollectionIntro : .unlockCareerWeeklyIntro)
        let symbol = showingCollection ? "sparkles" : "star.circle.fill"
        let accent = showingCollection ? TiltFuseColors.pink : TiltFuseColors.dailyInk
        let fill = showingCollection ? TiltFuseColors.rose : TiltFuseColors.iris

        HStack(alignment: .center, spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded, weight: .black))
                    .foregroundStyle(accent)
                Text(detail)
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                    .foregroundStyle(TiltFuseColors.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                ArcadeFeedback.click()
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) {
                    menuUX.markAnnounced(features)
                }
            } label: {
                Text(language(.done))
                    .font(.system(.caption, design: .rounded, weight: .black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 36)
                    .background(accent, in: Capsule())
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 18))
        }
        .padding(12)
        .arcadeCard(20, fill: fill, accent: accent)
        .accessibilityElement(children: .contain)
    }

    private func topBar(large: Bool, badges: MenuBadges) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                if menuUX.isUnlocked(.collection) {
                    Button {
                        ArcadeFeedback.click()
                        openCollection(.themes)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "star.fill")
                                .foregroundStyle(TiltFuseColors.rushOrange)
                            Text(language.number(Int64(collection.progress.balance)))
                                .monospacedDigit()
                                .foregroundStyle(TiltFuseColors.ink)
                        }
                        .font(.system(.subheadline, design: .rounded, weight: .black))
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .arcadeCard(16, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
                    }
                    .buttonStyle(ArcadePressStyle(cornerRadius: 16))
                    .menuBadgeDot(badges.collection, label: language(.newBadge))
                    .accessibilityLabel(language(.blockThemes))
                    .accessibilityValue(language.number(Int64(collection.progress.balance)))
                }
                Spacer(minLength: 8)
                Button {
                    ArcadeFeedback.click()
                    openSettings()
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 19, weight: .heavy))
                        .foregroundStyle(TiltFuseColors.rushBlue)
                        .frame(width: 46, height: 46)
                        .arcadeCard(16, fill: .white, accent: TiltFuseColors.rushBlue)
                }
                .buttonStyle(ArcadePressStyle(cornerRadius: 16))
                .accessibilityLabel(language(.settings))
            }
            .opacity(introFinished ? 1 : 0)

            Image("DropRushWordmark")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: wide ? 240 : (large ? 320 : 254),
                       maxHeight: wide ? 132 : (large ? 196 : 156))
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity)
                .accessibilityLabel("Drop Rush")
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var modes: some View {
        VStack(spacing: 10) {
            ForEach(GameMode.primary, id: \.self) { mode in
                if mode == .daily {
                    // Re-read the record after midnight even when the menu stays open.
                    TimelineView(.everyMinute) { context in
                        let today = DailyChallenge(date: context.date)
                        ModeCard(mode: mode, day: today, start: start).id(today.dayUTC)
                    }
                } else {
                    ModeCard(mode: mode, day: nil, hasSave: mode == .endless && savedEndless != nil,
                             expanded: endlessExpanded && mode == .endless) { selected in
                        if selected == .endless, savedEndless != nil {
                            withAnimation(.easeInOut(duration: 0.18)) { endlessExpanded.toggle() }
                        } else { start(selected) }
                    }
                    if mode == .endless, endlessExpanded, savedEndless != nil {
                        HStack(spacing: 8) {
                            MenuAction(language(.newGame), symbol: "plus") { start(.endless) }
                            MenuAction(language(.resume), symbol: "play.fill", action: resumeEndless)
                        }
                        .padding(.horizontal, 4)
                    }
                }
            }
        }
    }

    private func shortcuts(badges: MenuBadges) -> some View {
        let collectionOpen = menuUX.isUnlocked(.collection)
        let careerOpen = menuUX.isUnlocked(.career)
        let weeklyOpen = menuUX.isUnlocked(.weekly)
        return VStack(spacing: 9) {
            if careerOpen || weeklyOpen {
                HStack(spacing: 8) {
                    if careerOpen {
                        CareerButton(store: career, badge: badges.career,
                                     isNew: menuUX.hasNewPill(.career), open: openCareer)
                    }
                    if weeklyOpen {
                        WeeklyEntryButton(badge: badges.weekly,
                                          isNew: menuUX.hasNewPill(.weekly), open: openEvent)
                    }
                }
            }
            if collectionOpen {
                HStack(spacing: 8) {
                    shortcut(.dailyMissions, symbol: "checklist", ramp: TiltFuseColors.springGreenRamp,
                             ink: TiltFuseColors.ink, badge: badges.missions) {
                        openCollection(.missions)
                    }
                    shortcut(.blockThemes, symbol: "square.grid.2x2.fill", ramp: TiltFuseColors.roseRamp,
                             ink: TiltFuseColors.ink, badge: badges.collection,
                             isNew: menuUX.hasNewPill(.collection)) {
                        openCollection(.themes)
                    }
                }
                shortcut(.leaderboards, symbol: "trophy.fill", ramp: TiltFuseColors.turquoiseRamp,
                         ink: TiltFuseColors.ink, badge: false, action: openLeaderboards)
            } else {
                HStack(spacing: 8) {
                    shortcut(.dailyMissions, symbol: "checklist", ramp: TiltFuseColors.springGreenRamp,
                             ink: TiltFuseColors.ink, badge: badges.missions) {
                        openCollection(.missions)
                    }
                    shortcut(.leaderboards, symbol: "trophy.fill", ramp: TiltFuseColors.turquoiseRamp,
                             ink: TiltFuseColors.ink, badge: false, action: openLeaderboards)
                }
            }
        }
    }

    private func shortcut(_ title: GameText, symbol: String, ramp: LinearGradient,
                          ink: Color, badge: Bool, isNew: Bool = false,
                          action: @escaping () -> Void) -> some View {
        let radius: CGFloat = 19
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return Button {
            ArcadeFeedback.click()
            action()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .black))
                    .frame(width: 26, height: 26)
                    .accessibilityHidden(true)
                Text(language(title))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.78)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.system(.subheadline, design: .rounded, weight: .heavy))
            .foregroundStyle(ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(ramp, in: shape)
            .arcadeGloss(cornerRadius: radius)
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: radius))
        .menuBadgeDot(badge && !isNew, label: language(.newBadge))
        .menuNewPill(isNew, label: language(.newBadge))
    }
}

private struct ModeCard: View {
    @Environment(\.gameLanguage) private var language
    let mode: GameMode
    let hasSave: Bool
    let expanded: Bool
    let start: (GameMode) -> Void
    // A private-cloud merge may improve this score while the menu stays open.
    @AppStorage private var record: Int

    init(mode: GameMode, day: DailyChallenge?, hasSave: Bool = false, expanded: Bool = false,
         start: @escaping (GameMode) -> Void) {
        self.mode = mode
        self.hasSave = hasSave
        self.expanded = expanded
        self.start = start
        _record = AppStorage(wrappedValue: 0, mode.recordKey(on: day))
    }

    private var ramp: LinearGradient {
        switch mode {
        case .endless: TiltFuseColors.endlessMenu
        case .blitz: TiltFuseColors.goldRamp
        case .daily, .weekly: TiltFuseColors.dailyMenu
        }
    }

    private var foreground: Color {
        mode == .blitz ? TiltFuseColors.ink : .white
    }

    private var badgeFill: Color {
        mode == .blitz ? TiltFuseColors.ink.opacity(0.12) : TiltFuseColors.ink.opacity(0.24)
    }

    private var symbol: String {
        switch mode {
        case .endless: "infinity"
        case .blitz: "bolt.fill"
        case .daily, .weekly: "calendar"
        }
    }

    private var detail: String {
        switch mode {
        case .endless: language(.endlessInfo)
        case .blitz: language(.blitzInfo)
        case .daily: language(.dailyInfo)
        case .weekly: language(.weekly)
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        Button {
            ArcadeFeedback.click()
            start(mode)
        } label: {
            HStack(spacing: 11) {
                Image(systemName: symbol)
                    .font(.system(size: 21, weight: .black, design: .rounded))
                    .frame(width: 42, height: 42)
                    .background(badgeFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(language(mode.title))
                        .font(.system(.title3, design: .rounded, weight: .black))
                        .lineLimit(mode == .daily ? 2 : 1).minimumScaleFactor(0.80)
                    Text(hasSave ? language(.resume) : detail)
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .opacity(mode == .blitz ? 0.86 : 0.92)
                        .lineLimit(2).minimumScaleFactor(0.86)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 5) {
                        Image(systemName: "trophy.fill").accessibilityHidden(true)
                        Text(language(mode.recordLabel))
                        Text(language.number(Int64(record))).monospacedDigit()
                    }
                    .lineLimit(1).minimumScaleFactor(0.67)
                    .font(.system(.caption, design: .rounded, weight: .heavy))
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(badgeFill, in: Capsule())
                    .padding(.top, 1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: hasSave ? (expanded ? "chevron.up" : "chevron.down") : "play.fill")
                    .font(.system(size: 14, weight: .black))
                    .frame(width: 32, height: 32)
                    .background(badgeFill, in: Circle())
                    .accessibilityHidden(true)
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, minHeight: 92)
            .background(ramp, in: shape)
            .arcadeGloss(cornerRadius: 24)
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 24))
        .accessibilityElement(children: .combine)
        .accessibilityHint(language(hasSave ? (expanded ? .hideOptions : .showOptions) : .startHint))
    }
}

struct PlayOptions: View {
    @Environment(\.gameLanguage) private var language
    @Binding var haptics: Bool

    var body: some View {
        VStack(spacing: 9) {
            option(.hapticsSetting, icon: "iphone.radiowaves.left.and.right", value: $haptics)
        }
        .padding(15)
        .arcadeCard()
    }

    private func option(_ title: GameText, icon: String, value: Binding<Bool>) -> some View {
        Button {
            value.wrappedValue.toggle()
            ArcadeFeedback.click()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .foregroundStyle(TiltFuseColors.rushBlue)
                    .frame(width: 32, height: 32)
                    .background(TiltFuseColors.sky, in: RoundedRectangle(cornerRadius: 10))
                Text(language(title))
                    .foregroundStyle(TiltFuseColors.ink)
                Spacer(minLength: 6)
                Text(language(value.wrappedValue ? .enabled : .disabled))
                    .font(.system(.caption, design: .rounded, weight: .heavy))
                    .foregroundStyle(value.wrappedValue ? Color.white : TiltFuseColors.rushBlue)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(value.wrappedValue ? TiltFuseColors.rushBlue : TiltFuseColors.sky, in: Capsule())
            }
            .font(.system(.subheadline, design: .rounded, weight: .heavy))
            .frame(minHeight: 44)
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 12))
        .accessibilityLabel(language(title))
        .accessibilityValue(language(value.wrappedValue ? .enabled : .disabled))
    }
}

struct AudioLevels: View {
    @Environment(\.gameLanguage) private var language
    @Binding var music: Double
    @Binding var effects: Double

    @State private var expanded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 12) {
            Button {
                ArcadeFeedback.click()
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
                    expanded.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "waveform")
                        .foregroundStyle(TiltFuseColors.rushBlue)
                        .frame(width: 36, height: 36)
                        .background(TiltFuseColors.sky, in: RoundedRectangle(cornerRadius: 12))
                    Text(language(.audio))
                        .font(.system(.headline, design: .rounded, weight: .heavy))
                        .foregroundStyle(TiltFuseColors.ink)
                    Spacer()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption.bold())
                        .foregroundStyle(TiltFuseColors.rushBlue)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 12))
            .accessibilityHint(language(expanded ? .hideOptions : .showOptions))
            if expanded {
                VolumeTrack(title: language(.music), symbol: "music.note", tint: TiltFuseColors.rushBlue, value: $music)
                Rectangle().fill(TiltFuseColors.sky).frame(height: 1).accessibilityHidden(true)
                VolumeTrack(title: language(.effects), symbol: "speaker.wave.2.fill", tint: TiltFuseColors.pink, value: $effects)
            }
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 10)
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
    private let title: String
    private let symbol: String
    private let primary: Bool
    private let action: () -> Void

    init(_ title: String, symbol: String, primary: Bool = true, action: @escaping () -> Void) {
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
    @Environment(\.gameLanguage) private var language
    @Binding var enabled: Bool
    @Binding var sensitivity: Int
    let queued: Bool
    let recenter: () -> Void
    @State private var expanded = false
    private let names: [GameText] = [.low, .normal, .high]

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
                    Text(language(.tilt))
                        .font(.system(.headline, design: .rounded, weight: .heavy))
                    Spacer()
                    Text(language(enabled ? .enabled : .disabled))
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .foregroundStyle(TiltFuseColors.mutedInk)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption.bold())
                        .foregroundStyle(TiltFuseColors.rushBlue)
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 12))
            .accessibilityHint(language(expanded ? .hideOptions : .showOptions))
            if expanded {
                Rectangle().fill(TiltFuseColors.sky).frame(height: 1).accessibilityHidden(true)
                Button {
                    ArcadeFeedback.click()
                    enabled.toggle()
                } label: {
                    HStack {
                        Text(language(.tiltControl))
                        Spacer(minLength: 8)
                        chip(language(enabled ? .enabled : .disabled), selected: enabled)
                            .frame(maxWidth: 84)
                    }
                }
                .buttonStyle(ArcadePressStyle(cornerRadius: 12))
                if enabled {
                    Text(language(.sensitivity))
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .foregroundStyle(TiltFuseColors.mutedInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 6) {
                        ForEach(names.indices, id: \.self) { index in
                            Button {
                                ArcadeFeedback.click()
                                sensitivity = index
                            } label: {
                                chip(language(names[index]), selected: sensitivity == index)
                            }
                            .buttonStyle(ArcadePressStyle(cornerRadius: 12))
                            .accessibilityAddTraits(sensitivity == index ? .isSelected : [])
                        }
                    }
                    MenuAction(language(queued ? .pending : .recenter),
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
