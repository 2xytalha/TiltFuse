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
    @Environment(\.dynamicTypeSize) private var typeSize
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

    private enum Destination: Hashable {
        case missions, collection, career, weekly, rankings
    }

    var body: some View {
        if introFinished {
            TimelineView(.everyMinute) { context in
                let badges = menuUX.badges(collection: collection.progress, career: career.summary, now: context.date)
                VStack(spacing: 0) {
                    GeometryReader { geo in
                        let wide = geo.size.width > geo.size.height * 1.25 && geo.size.width > 610 && !typeSize.isAccessibilitySize
                        let side = min(geo.size.width * (wide ? 0.52 : 1), max(316, geo.size.height * (wide ? 1.06 : 0.65)), 570)
                        let layout = wide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                        ScrollViewReader { proxy in
                            ScrollView {
                                VStack(spacing: 0) {
                                    headerActions(badges: badges)
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                        .padding(.horizontal, 16)
                                    if !menuUX.pendingAnnouncements.isEmpty {
                                        unlockAnnouncement(menuUX.pendingAnnouncements, narrow: geo.size.width < 370)
                                            .padding(12)
                                    }
                                    layout {
                                        wordmark
                                            .frame(width: side * 0.78, height: side * 0.38)
                                        modes(now: context.date, side: side)
                                            .frame(width: side)
                                    }
                                    .frame(maxWidth: .infinity, minHeight: max(0, geo.size.height - 56))
                                    if typeSize.isAccessibilitySize {
                                        destinations(badges: badges)
                                    }
                                }
                                .frame(maxWidth: 1040)
                                .frame(maxWidth: .infinity)
                            }
                            .scrollIndicators(.hidden)
                            .scrollBounceBehavior(.basedOnSize)
                            .onChange(of: endlessExpanded) { _, expanded in
                                if expanded {
                                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                                        proxy.scrollTo("saveOptions", anchor: .bottom)
                                    }
                                }
                            }
                        }
                    }
                    if !typeSize.isAccessibilitySize {
                        destinations(badges: badges)
                    }
                }
                .background { ArcadeSky().ignoresSafeArea() }
            }
        } else {
            RushPage(animated: true, tapBackground: true, introFinished: false, dashboard: true) {
                VStack(spacing: 26) {
                    wordmark.frame(maxWidth: 290, maxHeight: 180)
                    IntroBlocks()
                }
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
            }
        }
    }

    private var wordmark: some View {
        Image("DropRushWordmark")
            .resizable()
            .scaledToFit()
            .accessibilityLabel("Drop Rush")
            .accessibilityAddTraits(.isHeader)
    }

    private func headerActions(badges: MenuBadges) -> some View {
        HStack(spacing: 8) {
            if menuUX.isUnlocked(.collection) {
                Button {
                    ArcadeFeedback.click()
                    openCollection(.themes)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "star.fill")
                            .foregroundStyle(TiltFuseColors.gold)
                            .accessibilityHidden(true)
                        Text(language.number(Int64(collection.progress.balance)))
                            .monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.65)
                    }
                    .font(.system(.subheadline, design: .rounded, weight: .black))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 48)
                    .arcadeCard(16, fill: TiltFuseColors.ink, accent: TiltFuseColors.gold)
                }
                .buttonStyle(ArcadePressStyle(cornerRadius: 16))
                .menuBadgeDot(badges.collection, label: language(.newBadge))
                .accessibilityLabel(language(.blockThemes))
                .accessibilityValue(language.number(Int64(collection.progress.balance)))
                .accessibilityIdentifier("home.wallet")
            }
            Button {
                ArcadeFeedback.click()
                openSettings()
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(Color.white)
                    .frame(width: 48, height: 48)
                    .arcadeCard(16, fill: TiltFuseColors.ink, accent: TiltFuseColors.rushBlue)
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 16))
            .accessibilityLabel(language(.settings))
            .accessibilityIdentifier("home.settings")
        }
    }

    @ViewBuilder
    private func unlockAnnouncement(_ pending: [MenuFeature], narrow: Bool) -> some View {
        let showingCollection = pending.contains(.collection)
        let features: [MenuFeature] = showingCollection ? [.collection] : pending
        let title = showingCollection
            ? language(.newBadge) + " · " + language(.blockThemes)
            : language(.newBadge) + " · " + CareerCopy.career.text(language) + " & " + WeeklyCopy.short.text(language)
        let detail = language(showingCollection ? .unlockCollectionIntro : .unlockCareerWeeklyIntro)
        let ramp = showingCollection ? TiltFuseColors.roseRamp : TiltFuseColors.dailyMenu
        let layout = typeSize.isAccessibilitySize || narrow
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 10))

        layout {
            HStack(alignment: .top, spacing: 9) {
                DashboardGlyph(symbol: showingCollection ? "sparkles" : "star.circle.fill", ramp: ramp)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(.subheadline, design: .rounded, weight: .black))
                    Text(detail)
                        .font(.system(.caption, design: .rounded, weight: .semibold))
                        .foregroundStyle(TiltFuseColors.mutedInk)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button {
                ArcadeFeedback.click()
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) {
                    menuUX.markAnnounced(features)
                }
            } label: {
                Text(language(.done))
                    .font(.system(.subheadline, design: .rounded, weight: .black))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(TiltFuseColors.sky, in: Capsule())
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 22))
        }
        .foregroundStyle(TiltFuseColors.ink)
        .padding(12)
        .arcadeCard(20, fill: .white, accent: showingCollection ? TiltFuseColors.pink : TiltFuseColors.dailyInk)
        .accessibilityElement(children: .contain)
    }

    private func modes(now: Date, side: CGFloat) -> some View {
        let today = DailyChallenge(date: now)
        let large = typeSize.isAccessibilitySize
        let layout = large ? AnyLayout(VStackLayout(spacing: 18)) : AnyLayout(HStackLayout(spacing: side * 0.035))
        return VStack(spacing: 16) {
            VStack(spacing: max(15, side * 0.042)) {
                layout {
                    ArcadeMode(mode: .blitz, day: nil, side: side, start: start)
                        .rotationEffect(.degrees(large || reduceMotion ? 0 : 4))
                    ArcadeMode(mode: .daily, day: today, side: side, start: start)
                        .rotationEffect(.degrees(large || reduceMotion ? 0 : -4))
                        .id(today.dayUTC)
                }
                .fixedSize(horizontal: false, vertical: true)
                ArcadeMode(mode: .endless, day: nil, side: side,
                           hasSave: savedEndless != nil, expanded: endlessExpanded) { mode in
                    if savedEndless != nil {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) { endlessExpanded.toggle() }
                    } else { start(mode) }
                }
                .padding(.horizontal, large ? 0 : side * 0.045)
            }
            .padding(.horizontal, side * 0.115)
            .padding(.top, side * 0.28)
            .padding(.bottom, side * 0.17)
            .background { BlockStage(side: side) }
            if savedEndless != nil && endlessExpanded {
                let options = large ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
                options {
                    DashboardAction(title: language(.resume), symbol: "play.fill", action: resumeEndless)
                        .accessibilityIdentifier("home.endless.resume")
                    DashboardAction(title: language(.newGame), symbol: "plus", action: { start(.endless) })
                        .accessibilityIdentifier("home.endless.new")
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .id("saveOptions")
            }
        }
    }

    private var availableDestinations: [Destination] {
        var items: [Destination] = [.missions]
        if menuUX.isUnlocked(.weekly) { items.append(.weekly) }
        if menuUX.isUnlocked(.career) { items.append(.career) }
        if menuUX.isUnlocked(.collection) { items.append(.collection) }
        items.append(.rankings)
        return items
    }

    private func destinations(badges: MenuBadges) -> some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 0))
        return layout {
            ForEach(availableDestinations, id: \.self) { item in
                destination(item, badges: badges)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 4)
        .frame(maxWidth: 650)
        .background(TiltFuseColors.ink, in: RoundedRectangle(cornerRadius: 22))
        .arcadeGloss(cornerRadius: 22)
        .shadow(color: TiltFuseColors.ink.opacity(0.28), radius: 5, y: 4)
        .padding(8)
    }

    private var missionTitle: String {
        switch language {
        case .en: "Missions"
        case .tr: "Görevler"
        case .es: "Misiones"
        case .de: "Aufgaben"
        case .fr: "Missions"
        case .ja: "ミッション"
        case .pt: "Missões"
        }
    }

    @ViewBuilder
    private func destination(_ item: Destination, badges: MenuBadges) -> some View {
        switch item {
        case .missions:
            DashboardShortcut(title: missionTitle, symbol: "list.clipboard.fill",
                              ramp: TiltFuseColors.springGreenRamp, badge: badges.missions) {
                openCollection(.missions)
            }
            .accessibilityLabel(language(.dailyMissions))
            .accessibilityIdentifier("home.missions")
        case .collection:
            DashboardShortcut(title: language(.blockThemes), symbol: "square.stack.3d.up.fill",
                              ramp: TiltFuseColors.roseRamp, badge: badges.collection,
                              isNew: menuUX.hasNewPill(.collection)) {
                openCollection(.themes)
            }
            .accessibilityIdentifier("home.collection")
        case .career:
            CareerButton(store: career, badge: badges.career,
                         isNew: menuUX.hasNewPill(.career), open: openCareer)
                .accessibilityIdentifier("home.career")
        case .weekly:
            WeeklyEntryButton(badge: badges.weekly, isNew: menuUX.hasNewPill(.weekly), open: openEvent)
                .accessibilityIdentifier("home.weekly")
        case .rankings:
            DashboardShortcut(title: language(.leaderboards), symbol: "crown.fill",
                              ramp: TiltFuseColors.turquoiseRamp, action: openLeaderboards)
                .accessibilityIdentifier("home.rankings")
        }
    }
}

private struct DashboardGlyph: View {
    let symbol: String
    let ramp: LinearGradient
    var size: CGFloat = 44

    var body: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(ramp)
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: size >= 44 ? 17 : 15, weight: .heavy))
                    .foregroundStyle(TiltFuseColors.ink)
                    .frame(width: size - 12, height: size - 12)
                    .background(.white, in: RoundedRectangle(cornerRadius: 10))
            }
            .frame(width: size, height: size)
            .arcadeGloss(cornerRadius: 14)
            .accessibilityHidden(true)
    }
}

struct DashboardShortcut: View {
    @Environment(\.gameLanguage) private var language
    let title: String
    var subtitle: String? = nil
    let symbol: String
    let ramp: LinearGradient
    var badge = false
    var isNew = false
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button {
            ArcadeFeedback.click()
            action()
        } label: {
            VStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 25, weight: .heavy))
                    .foregroundStyle(ramp)
                    .frame(width: 40, height: 30)
                    .menuBadgeDot(badge && !isNew, label: language(.newBadge))
                    .menuNewPill(isNew, label: language(.newBadge))
                    .accessibilityHidden(true)
                Text(title)
                    .font(typeSize.isAccessibilitySize ? .headline : .system(size: 11, weight: .heavy, design: .rounded))
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    .minimumScaleFactor(0.74)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.white)
            }
            .frame(maxWidth: .infinity, minHeight: 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 14))
        .accessibilityLabel(title)
        .accessibilityValue(subtitle ?? "")
        .accessibilityHint(badge || isNew ? language(.newBadge) : "")
    }
}

private struct DashboardAction: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button {
            ArcadeFeedback.click()
            action()
        } label: {
            Label(title, systemImage: symbol)
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .multilineTextAlignment(.center)
                .foregroundStyle(TiltFuseColors.ink)
                .padding(.horizontal, 9)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 48)
                .arcadeCard(15, fill: .white, accent: TiltFuseColors.rushBlue)
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 15))
    }
}

private struct ArcadeMode: View {
    @Environment(\.gameLanguage) private var language
    @Environment(\.dynamicTypeSize) private var typeSize
    let mode: GameMode
    let side: CGFloat
    let hasSave: Bool
    let expanded: Bool
    let start: (GameMode) -> Void
    @AppStorage private var record: Int

    init(mode: GameMode, day: DailyChallenge?, side: CGFloat,
         hasSave: Bool = false, expanded: Bool = false, start: @escaping (GameMode) -> Void) {
        self.mode = mode
        self.side = side
        self.hasSave = hasSave
        self.expanded = expanded
        self.start = start
        _record = AppStorage(wrappedValue: 0, mode.recordKey(on: day))
    }

    private var ramp: LinearGradient {
        switch mode {
        case .endless: TiltFuseColors.endlessMenu
        case .blitz: TiltFuseColors.blitzMenu
        case .daily, .weekly: TiltFuseColors.dailyMenu
        }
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
        let endless = mode == .endless
        let large = typeSize.isAccessibilitySize
        let title = mode == .blitz ? language(.blitzShort) : (endless ? endlessTitle : language(.dailyShort))
        let radius = min(34, side * 0.065)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return Button {
            ArcadeFeedback.click()
            start(mode)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: min(46, side * 0.09), weight: .black))
                    .foregroundStyle(mode == .blitz ? TiltFuseColors.gold : Color.white)
                Text(title.uppercased(with: language.locale))
                    .font(large ? .title.bold() : .system(size: min(38, side * (endless ? 0.08 : 0.062)), weight: .black, design: .rounded))
                    .lineLimit(large ? nil : 1)
                    .minimumScaleFactor(0.6)
                if mode == .blitz {
                    Text(language(.seconds, String(BlitzRound.duration)))
                        .font(.system(.subheadline, design: .rounded, weight: .black))
                        .padding(.horizontal, 10)
                        .background(TiltFuseColors.ink.opacity(0.36), in: Capsule())
                }
                if hasSave {
                    Label(language(.resume), systemImage: expanded ? "chevron.up" : "chevron.down")
                        .font(.footnote.bold())
                }
                if record > 0 {
                    Label(language.number(Int64(record)), systemImage: "trophy.fill")
                        .font(.caption.bold())
                        .lineLimit(1).minimumScaleFactor(0.65)
                }
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.white)
            .shadow(color: TiltFuseColors.ink.opacity(0.7), radius: 1, y: 2)
            .padding(9)
            .frame(maxWidth: .infinity, minHeight: side * (endless ? 0.265 : 0.37), maxHeight: endless || large ? nil : .infinity)
            .background {
                ZStack {
                    shape.fill(ramp).brightness(-0.22).offset(y: 7)
                    shape.fill(ramp)
                    shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.72), .clear, .black.opacity(0.2)],
                                                     startPoint: .top, endPoint: .bottom), lineWidth: 5)
                    shape.strokeBorder(.white.opacity(0.82), lineWidth: 1.5)
                    Capsule().fill(.white.opacity(0.65))
                        .frame(width: side * 0.12, height: 3)
                        .padding(.top, 6)
                        .frame(maxHeight: .infinity, alignment: .top)
                }
                .shadow(color: TiltFuseColors.ink.opacity(0.32), radius: 4, y: 6)
            }
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: radius))
        .accessibilityLabel(language(mode.title))
        .accessibilityValue(detail + ", " + language(mode.recordLabel) + " " + language.number(Int64(record)))
        .accessibilityHint(language(hasSave ? (expanded ? .hideOptions : .showOptions) : .startHint))
        .accessibilityIdentifier("home.mode." + String(describing: mode))
    }

    private var endlessTitle: String {
        switch language {
        case .en: "Endless"
        case .tr: "Sınırsız"
        case .es, .pt: "Infinito"
        case .de: "Endlos"
        case .fr: "Infini"
        case .ja: "エンドレス"
        }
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

private struct ArcadeSky: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                LinearGradient(colors: [TiltFuseColors.electric.opacity(0.66), TiltFuseColors.sky,
                                        TiltFuseColors.cream], startPoint: .top, endPoint: .bottom)
                    .background(Color.white)
                ForEach(0..<10, id: \.self) { index in
                    let edge = index.isMultiple(of: 2)
                    let size = min(w, h) * (0.22 + CGFloat(index % 3) * 0.1)
                    Circle()
                        .fill(LinearGradient(colors: [.white.opacity(0.63), .clear],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: size, height: size)
                        .position(x: edge ? w * 0.04 : w * 0.96,
                                  y: h * (index < 5 ? 0.2 : 0.9) + CGFloat(index % 5) * 24)
                }
                RushBlockFace(tint: TiltFuseColors.pink)
                    .frame(width: 36, height: 36).rotationEffect(.degrees(21))
                    .position(x: w * 0.09, y: h * 0.13)
                RushBlockFace(tint: TiltFuseColors.gold)
                    .frame(width: 33, height: 33).rotationEffect(.degrees(-24))
                    .position(x: w * 0.94, y: h * 0.29)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct BlockStage: View {
    let side: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lower = false
    private let colors: [Color] = [TiltFuseColors.dailyInk, TiltFuseColors.gold, TiltFuseColors.electric,
                                    TiltFuseColors.pink, Color(red: 0.20, green: 0.855, blue: 0.50)]

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let unit = side / 7
            ZStack {
                RadialGradient(colors: [.white, TiltFuseColors.cream, .clear],
                               center: .center, startRadius: 0, endRadius: side * 0.44)
                    .frame(width: side, height: side)
                    .position(x: side / 2, y: side * 0.31)
                Ellipse().fill(TiltFuseColors.rushOrange.opacity(0.19))
                    .frame(width: side, height: unit * 0.55)
                    .blur(radius: 6)
                    .position(x: side / 2, y: h - unit * 0.27)
                ForEach(0..<2, id: \.self) { edge in
                    tower(right: edge == 1, height: h, unit: unit)
                }
                ForEach(0..<5, id: \.self) { index in
                    tile(index, unit: unit)
                        .rotationEffect(.degrees(Double((index - 2) * -2)))
                        .position(x: unit * (1.5 + CGFloat(index)), y: h - unit * 0.72)
                }
                ForEach(0..<7, id: \.self) { index in
                    Capsule().fill(Color.white)
                        .frame(width: 4, height: unit * 0.42)
                        .offset(y: -unit * 0.96)
                        .rotationEffect(.degrees(Double(index - 3) * 23))
                        .position(x: side / 2, y: side * 0.29)
                }
                tile(2, unit: unit)
                    .rotationEffect(.degrees(15))
                    .background(alignment: .bottom) {
                        HStack(spacing: unit * 0.13) {
                            ForEach(0..<3, id: \.self) { n in
                                Capsule().fill(LinearGradient(colors: [.clear, .white],
                                                              startPoint: .top, endPoint: .bottom))
                                    .frame(width: n == 1 ? 7 : 3, height: unit * 1.25)
                            }
                        }
                        .offset(y: -unit * 0.65)
                    }
                    .position(x: side / 2, y: side * (lower && !reduceMotion ? 0.17 : 0.125))
                    .animation(reduceMotion ? nil : .easeInOut(duration: 1.45).repeatForever(autoreverses: true), value: lower)
                    .onAppear { lower = !reduceMotion }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func tower(right: Bool, height: CGFloat, unit: CGFloat) -> some View {
        ZStack {
            ForEach(0..<5, id: \.self) { row in
                tile((row * 3 + (right ? 2 : 1)) % 5, unit: unit)
                    .rotationEffect(.degrees(right ? -3 : 3))
                    .position(x: right ? side - unit * 0.5 : unit * 0.5,
                              y: height - unit * (CGFloat(row) + 0.97))
            }
            tile(right ? 3 : 0, unit: unit)
                .rotationEffect(.degrees(right ? -12 : 12))
                .position(x: right ? side * 0.83 : side * 0.17, y: side * 0.255)
        }
    }

    private func tile(_ index: Int, unit: CGFloat) -> some View {
        RushBlockFace(tint: colors[index])
            .frame(width: unit, height: unit)
            .shadow(color: TiltFuseColors.ink.opacity(0.23), radius: 2, y: 3)
    }
}
