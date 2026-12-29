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
    private var value: String { item == .language ? language.nativeName : "DropRush!" }
    let open: () -> Void

    var body: some View {
        Button {
            ArcadeFeedback.click()
            open()
        } label: {
            HStack(spacing: 10) {
                GlossyArtImage(item == .language ? .globe : .info, size: 28)
                    .frame(width: 36, height: 36)
                    .background(TiltFuseColors.iris, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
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
    let openWeekly: () -> Void
    let openPuzzle: () -> Void
    let openSettings: () -> Void
    @ObservedObject var menuUX: MenuUXStore
    @State private var endlessExpanded = false

    var body: some View {
        if introFinished {
            TimelineView(.everyMinute) { context in
                VStack(spacing: 0) {
                    GeometryReader { geo in
                        let optionsVisible = savedEndless != nil && endlessExpanded && !typeSize.isAccessibilitySize
                        let placement = HomeMenuPlacement.compute(
                            width: Double(geo.size.width),
                            height: Double(geo.size.height),
                            accessibility: typeSize.isAccessibilitySize,
                            optionsVisible: optionsVisible,
                            hasAnnouncement: false
                        )
                        let wide = placement.wide
                        let originalSide = CGFloat(placement.originalSide)
                        let expandedFit = CGFloat(placement.expandedFit)
                        let side = optionsVisible ? min(originalSide, expandedFit) : originalSide
                        let layout = wide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                        ScrollViewReader { proxy in
                            ScrollView {
                                VStack(spacing: 0) {
                                    layout {
                                        wordmark
                                            .scaleEffect(1.10)
                                            .frame(width: side * 0.96, height: side * 0.47)
                                        modes(now: context.date, side: side,
                                              expandedBottomGap: CGFloat(placement.expandedBottomGap))
                                            .frame(width: side)
                                    }
                                    .padding(.top, CGFloat(placement.topShift))
                                    .frame(maxWidth: .infinity, minHeight: geo.size.height,
                                           alignment: optionsVisible && !wide ? .bottom : .center)
                                }
                                .frame(maxWidth: 1040)
                                .frame(maxWidth: .infinity)
                            }
                            .scrollIndicators(.hidden)
                            .scrollBounceBehavior(.basedOnSize)
                            .overlay(alignment: .top) {
                                if !menuUX.pendingAnnouncements.isEmpty {
                                    unlockAnnouncement(menuUX.pendingAnnouncements, narrow: geo.size.width < 370)
                                        .frame(maxWidth: 510)
                                        .padding(12)
                                        .shadow(color: TiltFuseColors.ink.opacity(0.22), radius: 8, y: 5)
                                        .transition(.opacity)
                                }
                            }
                            .onChange(of: endlessExpanded) { _, expanded in
                                if expanded {
                                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                                        proxy.scrollTo("saveOptions", anchor: .bottom)
                                    }
                                }
                            }
                        }
                    }
                }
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
        // Display just the lettering in the original 1080×720 artwork.
        // Follow the transparent gap between the top bevel and the falling tile.
        GeometryReader { geo in
            let w = min(geo.size.width, geo.size.height * 1.5)
            let h = w / 1.5
            Image("DropRushWordmark")
                .resizable()
                .frame(width: w, height: h)
                .mask {
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: 218))
                        path.addLine(to: CGPoint(x: 548, y: 218))
                        path.addLine(to: CGPoint(x: 600, y: 233))
                        path.addLine(to: CGPoint(x: 650, y: 216))
                        path.addLine(to: CGPoint(x: 1080, y: 216))
                        path.addLine(to: CGPoint(x: 1080, y: 720))
                        path.addLine(to: CGPoint(x: 0, y: 720))
                        path.closeSubpath()
                    }.applying(CGAffineTransform(scaleX: w / 1080, y: h / 720))
                }
                .position(x: geo.size.width / 2, y: geo.size.height / 2 - h * 0.12)
        }
        .aspectRatio(1.5, contentMode: .fit)
        .accessibilityElement(children: .ignore)
            .accessibilityLabel("DropRush!")
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func unlockAnnouncement(_ pending: [MenuFeature], narrow: Bool) -> some View {
        let showingCollection = pending.contains(.collection)
        let features: [MenuFeature] = showingCollection ? [.collection] : pending
        let title = showingCollection
            ? language(.newBadge) + " · " + language(.blockThemes)
            : language(.newBadge) + " · " + WeeklyCopy.short.text(language)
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

    private func modes(now: Date, side: CGFloat, expandedBottomGap: CGFloat) -> some View {
        let today = DailyChallenge(date: now)
        let large = typeSize.isAccessibilitySize
        let layout = large ? AnyLayout(VStackLayout(spacing: 18)) : AnyLayout(ZStackLayout())
        return VStack(spacing: 4) {
            if large { homeUtilities(now: now) }
            layout {
                if !large {
                    Image("ModeStack")
                        .resizable()
                        .frame(width: side, height: side)
                        .shadow(color: TiltFuseColors.rushOrange.opacity(0.2), radius: 6, y: 6)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                ArcadeMode(mode: .blitz, day: nil, side: side, start: start)
                    .offset(x: large ? 0 : -side * 0.196, y: large ? 0 : -side * 0.09)
                ArcadeMode(mode: .daily, day: today, side: side, start: start)
                    .offset(x: large ? 0 : side * 0.19, y: large ? 0 : -side * 0.09)
                    .id(today.dayUTC)
                ArcadeMode(mode: .endless, day: nil, side: side,
                           hasSave: savedEndless != nil, expanded: endlessExpanded) { mode in
                    if savedEndless != nil {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) { endlessExpanded.toggle() }
                    } else { start(mode) }
                }
                .offset(y: large ? 0 : side * 0.208)
            }
            .overlay(alignment: .top) {
                if !large { homeUtilities(now: now) }
            }
            .padding(.horizontal, large ? 14 : 0)
            if savedEndless != nil && endlessExpanded {
                let options = large ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
                options {
                    DashboardAction(title: language(.resume), symbol: "play.fill", action: resumeEndless)
                        .accessibilityIdentifier("home.endless.resume")
                    DashboardAction(title: language(.newGame), symbol: "plus", action: { start(.endless) })
                        .accessibilityIdentifier("home.endless.new")
                }
                .padding(.horizontal, 16)
                .padding(.top, large ? 0 : -10)
                .padding(.bottom, max(4, expandedBottomGap))
                .id("saveOptions")
            }
        }
    }

    private func homeUtilities(now: Date) -> some View {
        let unlocked = menuUX.isUnlocked(.weekly)
        let challenge = WeeklyChallenge(date: now)
        let large = typeSize.isAccessibilitySize
        return HStack(alignment: .top) {
            Button {
                ArcadeFeedback.click()
                openSettings()
            } label: {
                GlossyArtImage(.gear, size: 30, fallbackSymbol: "gearshape.fill")
                    .frame(width: 44, height: 44)
                    .arcadeCard(15, fill: TiltFuseColors.sky, accent: TiltFuseColors.electric)
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 15))
            .accessibilityLabel(language(.settings))
            .accessibilityIdentifier("home.settings")
            Button(action: openPuzzle) {
                Image(systemName: "puzzlepiece.fill").font(.title2.bold())
                    .foregroundStyle(TiltFuseColors.dailyInk).frame(width: 44, height: 44)
                    .arcadeCard(15, fill: .white, accent: TiltFuseColors.iris)
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 15))
            .accessibilityLabel(language.puzzleTitle)
            .accessibilityIdentifier("home.puzzle")
            Spacer(minLength: 8)
            if unlocked {
                Button {
                    ArcadeFeedback.click()
                    openWeekly()
                } label: {
                    ZStack(alignment: .bottom) {
                        GlossyArtImage(.weeklyButton, size: large ? 74 : 62, fallbackSymbol: "trophy.fill")
                        Text(WeeklyCopy.short.text(language))
                            .font(large ? .caption.weight(.black) : .system(size: 11, weight: .black, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.62)
                            .foregroundStyle(TiltFuseColors.ink)
                            .padding(.horizontal, 6)
                            .frame(maxWidth: large ? 72 : 62)
                            .padding(.bottom, large ? 10 : 8)
                    }
                    .frame(width: large ? 74 : 62, height: large ? 74 : 62)
                    .shadow(color: TiltFuseColors.rushOrange.opacity(0.28), radius: 4, y: 3)
                }
                .buttonStyle(ArcadePressStyle(cornerRadius: 15))
                .menuBadgeDot(challenge.weekUTC > menuUX.badgeRecord.seenWeeklyUTC ||
                              menuUX.hasNewPill(.weekly), label: language(.newBadge))
                .accessibilityLabel(WeeklyCopy.title.text(language))
                .accessibilityValue(challenge.event.title(in: language))
                .accessibilityIdentifier("home.weekly.reminder")
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }

}

struct LobbyDock: View {
    /// Stable order: the center action always leads to the game mode picker.
    enum Destination: CaseIterable, Hashable {
        case collection, missions, play, rankings, career

        var asset: String {
            switch self {
            case .collection: "DockCollection"
            case .missions: "DockMissions"
            case .play: "DockPlay"
            case .rankings: "DockRankings"
            case .career: "DockCareer"
            }
        }

        var identifier: String {
            switch self {
            case .collection: "home.collection"
            case .missions: "home.missions"
            case .play: "home.play"
            case .rankings: "home.rankings"
            case .career: "home.career"
            }
        }
    }

    @Environment(\.gameLanguage) private var language
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var collection: CollectionStore
    @ObservedObject var career: CareerStore
    @ObservedObject var menuUX: MenuUXStore
    let selected: Destination
    let select: (Destination) -> Void

    private var barHeight: CGFloat { typeSize.isAccessibilitySize ? 112 : 86 }

    var body: some View {
        TimelineView(.everyMinute) { context in
            let badges = menuUX.badges(collection: collection.progress, career: career.summary, now: context.date)
            GeometryReader { geo in
                let inner = max(1, geo.size.width - 10)
                let playWidth = inner * 0.242
                let tabWidth = (inner - playWidth) / 4
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(Destination.allCases, id: \.self) { item in
                        destination(item, badges: badges, width: item == .play ? playWidth : tabWidth)
                    }
                }
                .background { selectionPlate(tab: tabWidth, play: playWidth) }
                .padding(5)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .background(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: 27)
                        .fill(LinearGradient(colors: [.white, TiltFuseColors.cream],
                                             startPoint: .top, endPoint: .bottom))
                        .overlay {
                            RoundedRectangle(cornerRadius: 27)
                                .strokeBorder(TiltFuseColors.electric.opacity(0.78), lineWidth: 4)
                        }
                        .arcadeGloss(cornerRadius: 27)
                        .frame(height: barHeight - 13)
                        .shadow(color: TiltFuseColors.rushBlue.opacity(0.22), radius: 4, y: 4)
                }
                .animation(reduceMotion ? nil : .spring(duration: 0.30, bounce: 0.12), value: selected)
            }
            .frame(height: barHeight)
            .frame(maxWidth: 640)
            .padding(.horizontal, 8)
            .padding(.bottom, 4)
        }
    }

    private func title(_ item: Destination) -> String {
        switch item {
        case .collection: language(.blockThemes)
        case .play: language(.play)
        case .rankings: language(.leaderboards)
        case .career: CareerCopy.career.text(language)
        case .missions:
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
    }

    private func unlocked(_ item: Destination) -> Bool {
        switch item {
        case .collection: menuUX.isUnlocked(.collection)
        case .career: menuUX.isUnlocked(.career)
        case .missions, .play, .rankings: true
        }
    }

    private func hasBadge(_ item: Destination, _ badges: MenuBadges) -> Bool {
        switch item {
        case .collection: badges.collection || menuUX.hasNewPill(.collection)
        case .missions: badges.missions
        case .career: badges.career || menuUX.hasNewPill(.career)
        case .play, .rankings: false
        }
    }

    // The cup and chart keep their actual asset colors, independent of tab titles.
    private func tint(_ item: Destination) -> Color {
        switch item {
        case .collection: Color(red: 0.69, green: 0.16, blue: 0.96)
        case .missions, .play: Color(red: 1, green: 0.67, blue: 0.04)
        case .rankings: Color(red: 0.91, green: 0.42, blue: 0.08)
        case .career: Color(red: 0.01, green: 0.73, blue: 0.68)
        }
    }

    // One persistent plate moves with the pager. The center slot is wider.
    private func selectionPlate(tab: CGFloat, play: CGFloat) -> some View {
        let accent = tint(selected)
        let center = (tab + play) / 2
        let x: CGFloat = switch selected {
        case .collection: -center - tab
        case .missions: -center
        case .play: 0
        case .rankings: center
        case .career: center + tab
        }
        let height = barHeight - (selected == .play ? 12 : 20)
        let width = min(height + 5, (selected == .play ? play : tab) - 4)
        let shape = RoundedRectangle(cornerRadius: 19, style: .continuous)
        return shape
            .fill(LinearGradient(colors: [.white, .white, Color(white: 0.95)],
                                 startPoint: .top, endPoint: .bottom))
            .overlay(shape.strokeBorder(.white, lineWidth: 5))
            .overlay(shape.strokeBorder(accent, lineWidth: 2))
            .shadow(color: accent.opacity(0.55), radius: 5, y: 1)
            .frame(width: max(1, width), height: height)
            .overlay(alignment: .bottom) {
                Capsule().fill(accent)
                    .overlay(Capsule().strokeBorder(.white.opacity(0.85), lineWidth: 1))
                    .overlay(Capsule().fill(.white.opacity(0.55)).padding(.horizontal, 4).frame(height: 1.5).offset(y: -1))
                    .frame(width: max(1, width * 0.46), height: 8)
                    .shadow(color: accent.opacity(0.6), radius: 3)
                    .offset(y: 3)
            }
            .offset(x: x)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func destination(_ item: Destination, badges: MenuBadges, width: CGFloat) -> some View {
        let active = item == selected
        let play = item == .play
        let enabled = unlocked(item)
        let iconSize = min(play ? 49 : 43, width * (play ? 0.61 : 0.74))
        let badge = hasBadge(item, badges)
        let radius: CGFloat = play ? 21 : 16
        return Button {
            ArcadeFeedback.click()
            select(item)
        } label: {
            Image(item.asset)
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .offset(x: play ? 2 : 0)
                .shadow(color: TiltFuseColors.ink.opacity(0.19), radius: 1, y: 2)
                .overlay(alignment: .topTrailing) {
                    if !enabled {
                        GlossyArtImage(.lock, size: 15, fallbackSymbol: "lock.fill")
                            .padding(3)
                            .background(TiltFuseColors.ink.opacity(0.85), in: Circle())
                    }
                }
                .menuBadgeDot(badge && enabled, label: language(.newBadge))
                .scaleEffect(active ? 1.06 : 1)
                .offset(y: active ? -2 : 0)
                .frame(width: max(1, min(width - 6, barHeight - 10)), height: barHeight - 16)
                .background {
                    if play && !active {
                        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
                        shape.fill(TiltFuseColors.rushOrange).offset(y: 3)
                        shape.fill(TiltFuseColors.goldRamp)
                        shape.strokeBorder(TiltFuseColors.rushOrange.opacity(0.56), lineWidth: 2)
                            .arcadeGloss(cornerRadius: radius)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if play || (active && !badge) {
                        DockGlint(accent: tint(item), animate: play && !reduceMotion)
                            .frame(width: 15, height: 15)
                            .offset(x: -1, y: play ? -3 : 1)
                            .allowsHitTesting(false)
                    }
                }
                .frame(width: width)
                .contentShape(Rectangle())
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: radius))
        .disabled(!enabled)
        .accessibilityLabel(title(item))
        .accessibilityAddTraits(active ? .isSelected : [])
        .accessibilityHint(!enabled ? language(item == .collection ? .unlockCollectionIntro : .unlockCareerWeeklyIntro)
                           : (badge ? language(.newBadge) : ""))
        .accessibilityIdentifier(item.identifier)
    }
}

private struct DockGlint: View {
    let accent: Color
    let animate: Bool

    var body: some View {
        if animate {
            glint.phaseAnimator([false, true]) { view, bright in
                view.scaleEffect(bright ? 1.16 : 0.92)
            } animation: { _ in .easeInOut(duration: 1.3) }
        } else {
            glint
        }
    }

    private var glint: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            let star = Path { p in
                p.move(to: CGPoint(x: w / 2, y: 0))
                p.addQuadCurve(to: CGPoint(x: w, y: h / 2), control: CGPoint(x: w * 0.59, y: h * 0.41))
                p.addQuadCurve(to: CGPoint(x: w / 2, y: h), control: CGPoint(x: w * 0.59, y: h * 0.59))
                p.addQuadCurve(to: CGPoint(x: 0, y: h / 2), control: CGPoint(x: w * 0.41, y: h * 0.59))
                p.addQuadCurve(to: CGPoint(x: w / 2, y: 0), control: CGPoint(x: w * 0.41, y: h * 0.41))
                p.closeSubpath()
            }
            star.fill(.white)
                .overlay(star.stroke(accent, lineWidth: 0.8))
                .shadow(color: .white, radius: 2)
        }
        .accessibilityHidden(true)
    }
}

/// Career and statistics share the fifth permanent bottom slot.
struct ProgressHubTabs: View {
    @Environment(\.gameLanguage) private var language
    @Environment(\.dynamicTypeSize) private var typeSize
    let statistics: Bool
    let careerBadge: Bool
    let selectCareer: () -> Void
    let selectStats: () -> Void

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 5))
        layout {
            choice(CareerCopy.career.text(language), active: !statistics, badge: careerBadge,
                   enabled: true, action: selectCareer)
                .accessibilityIdentifier("hub.career")
            choice(LocalStatsCopy.title.text(language), active: statistics, badge: false,
                   enabled: true, action: selectStats)
                .accessibilityIdentifier("hub.stats")
        }
        .padding(5)
        .arcadeCard(24, fill: TiltFuseColors.cream, accent: TiltFuseColors.electric)
    }

    private func choice(_ title: String, active: Bool, badge: Bool, enabled: Bool,
                        action: @escaping () -> Void) -> some View {
        Button {
            ArcadeFeedback.click()
            action()
        } label: {
            Text(title)
                .font(.system(.subheadline, design: .rounded, weight: .black))
                .foregroundStyle(active ? Color.white : TiltFuseColors.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 5)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background {
                    if active {
                        RoundedRectangle(cornerRadius: 18)
                            .fill(TiltFuseColors.endlessMenu)
                            .arcadeGloss(cornerRadius: 18)
                    }
                }
                .menuBadgeDot(badge && enabled && !active, label: language(.newBadge))
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 18))
        .disabled(!enabled)
        .accessibilityAddTraits(active ? .isSelected : [])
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
                GlossyArtImage(symbol: symbol, size: size - 14)
                    .frame(width: size - 10, height: size - 10)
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
                GlossyArtImage(symbol: symbol, size: 30)
                    .shadow(color: .black.opacity(0.32), radius: 1, y: 2)
                    .frame(width: 40, height: 32)
                    .menuBadgeDot(badge && !isNew, label: language(.newBadge))
                    .menuNewPill(isNew, label: language(.newBadge))
                    .accessibilityHidden(true)
                Text(title.uppercased(with: language.locale))
                    .font(typeSize.isAccessibilitySize ? .headline : .system(size: 11, weight: .black, design: .rounded).width(.compressed))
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
            GlossyLabel(title, symbol: symbol, iconSize: 18)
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

// Hit areas are fractions of the square ModeStack artwork. Keep the labels
// live for all locales and use flexible, stacked faces at accessibility sizes.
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
            VStack(spacing: large ? 6 : side * 0.006) {
                GlossyArtImage(mode.glossyIcon,
                               size: large ? 40 : min(52, side * (endless ? 0.095 : 0.112)),
                               fallbackSymbol: symbol)
                    .shadow(color: .black.opacity(0.38), radius: 2, y: 2)
                    .accessibilityHidden(true)
                Text(title.uppercased(with: language.locale))
                    .font(large ? .title.bold() : .system(size: side * (endless ? 0.083 : 0.072), weight: .black, design: .rounded))
                    .lineLimit(large ? nil : 1)
                    .minimumScaleFactor(0.58)
                if mode == .blitz {
                    Text(language(.seconds, String(BlitzRound.duration)))
                        .font(large ? .headline : .system(size: side * 0.042, weight: .black, design: .rounded))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 1)
                        .background(TiltFuseColors.blitzMenu, in: Capsule())
                }
                if record > 0 || hasSave {
                    HStack(spacing: 6) {
                        if hasSave {
                            Label(language(.resume), systemImage: expanded ? "chevron.up" : "chevron.down")
                        }
                        if record > 0 {
                            GlossyLabel(language.number(Int64(record)), icon: .trophy,
                                        iconSize: large ? 16 : min(16, side * 0.038), spacing: 4)
                        }
                    }
                    .font(large ? .footnote.bold() : .system(size: min(16, side * 0.034), weight: .heavy, design: .rounded))
                    .lineLimit(large ? nil : 1).minimumScaleFactor(0.68)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(ramp, in: Capsule())
                }
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.white)
            .shadow(color: .black.opacity(0.85), radius: 1.6, y: 2)
            .shadow(color: TiltFuseColors.ink.opacity(0.66), radius: 2)
            .padding(large ? 12 : 3)
            .frame(maxWidth: large ? .infinity : side * (endless ? 0.63 : 0.307))
            .rotationEffect(.degrees(large || endless ? 0 : (mode == .blitz ? 5 : -5)))
            .frame(width: large ? nil : side * (endless ? 0.695 : 0.373),
                   height: large ? nil : side * (endless ? 0.222 : 0.317))
            .background {
                if large {
                    shape.fill(ramp)
                        .arcadeGloss(cornerRadius: radius)
                }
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
                    GlossyArtImage(.speaker, size: 26, fallbackSymbol: "waveform")
                        .frame(width: 36, height: 36)
                        .background(TiltFuseColors.sky, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityHidden(true)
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
                GlossyArtImage(symbol: symbol, size: 24)
                    .frame(width: 32, height: 32)
                    .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityHidden(true)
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
    @Environment(\.lobbyAccent) private var accent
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
            GlossyLabel(title, symbol: symbol, iconSize: 20)
                .font(.system(.headline, design: .rounded, weight: .heavy))
                .foregroundStyle(primary ? Color.white : TiltFuseColors.ink)
                .shadow(color: primary ? .black.opacity(0.22) : .clear, radius: 1, y: 2)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background {
                    shape.fill(accent.opacity(0.42)).offset(y: 4)
                    if primary { shape.fill(TiltFuseColors.endlessMenu) }
                    else {
                        shape.fill(.white)
                        shape.fill(accent.opacity(0.16))
                    }
                    shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.55), .clear, .black.opacity(0.18)],
                                                     startPoint: .top, endPoint: .bottom), lineWidth: 4)
                }
                .overlay(shape.strokeBorder(primary ? Color.white : accent.opacity(0.60), lineWidth: 1.8))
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
                    GlossyArtImage(.gyroscope, size: 26, fallbackSymbol: "gyroscope")
                        .frame(width: 36, height: 36)
                        .background(TiltFuseColors.mintWash, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityHidden(true)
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

/// One lightweight, full-height lobby backdrop. Only the small drifting
/// decorations refresh; they never intercept touches or enter the game scene.
struct ArcadeSky: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    var active = true
    var interval = 1.0 / 24.0
    private let tints: [Color] = [TiltFuseColors.pink, TiltFuseColors.dailyInk, TiltFuseColors.gold,
                                  TiltFuseColors.electric, Color(red: 0.20, green: 0.85, blue: 0.47),
                                  TiltFuseColors.pink]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let moving = active && !reduceMotion && phase == .active
            ZStack {
                LinearGradient(colors: [TiltFuseColors.electric.opacity(0.74), TiltFuseColors.sky,
                                        TiltFuseColors.cream], startPoint: .top, endPoint: .bottom)
                    .background(Color.white)
                ForEach(0..<6, id: \.self) { index in
                    let left = index.isMultiple(of: 2)
                    let side = min(w, h) * (0.22 + CGFloat(index % 3) * 0.045)
                    cloud(side: side)
                        .opacity(0.66)
                        .position(x: w * (left ? 0.07 : 0.93),
                                  y: h * (0.13 + CGFloat(index / 2) * 0.36))
                }
                TimelineView(.animation(minimumInterval: interval, paused: !moving)) { context in
                    let time = moving ? context.date.timeIntervalSinceReferenceDate : 0
                    ForEach(tints.indices, id: \.self) { index in
                        let left = index.isMultiple(of: 2)
                        let angle = time * (0.60 + Double(index) * 0.035) + Double(index) * 1.6
                        let side = min(44, max(24, w * (0.069 + CGFloat(index % 3) * 0.014)))
                        let x = w * (left ? 0.08 : 0.92) + CGFloat(sin(angle * 0.8)) * 10
                        let y = h * (0.15 + CGFloat(index / 2) * 0.31) + CGFloat(cos(angle)) * 17
                        driftingBlock(index: index, side: side, angle: angle)
                            .position(x: x, y: y)
                    }
                }
            }
            .clipped()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func cloud(side: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            Capsule().fill(.white)
                .frame(width: side, height: side * 0.25)
            Circle().fill(.white)
                .frame(width: side * 0.42, height: side * 0.42)
                .offset(x: -side * 0.22)
            Circle().fill(.white)
                .frame(width: side * 0.53, height: side * 0.53)
                .offset(x: side * 0.08)
        }
        .blur(radius: 1.5)
    }

    private func driftingBlock(index: Int, side: CGFloat, angle: Double) -> some View {
        ZStack(alignment: .bottom) {
            HStack(spacing: side * 0.15) {
                ForEach(0..<2, id: \.self) { _ in
                    Capsule().fill(LinearGradient(colors: [.clear, .white.opacity(0.8)],
                                                  startPoint: .top, endPoint: .bottom))
                        .frame(width: side * 0.055, height: side * 0.9)
                }
            }
            .offset(y: -side * 0.72)
            RushBlockFace(tint: tints[index])
                .frame(width: side, height: side)
                .shadow(color: TiltFuseColors.ink.opacity(0.17), radius: 2, y: 3)
        }
        .frame(width: side, height: side)
        .rotationEffect(.degrees(Double(index % 2 == 0 ? 18 : -20) + sin(angle) * 8))
        .opacity(0.63)
    }
}
