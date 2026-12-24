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
        GeometryReader { geometry in
            let wide = geometry.size.width >= 760 && geometry.size.width > geometry.size.height
            let narrow = geometry.size.width < 370
            RushPage(animated: true, tapBackground: true, introFinished: introFinished, dashboard: true) {
                if introFinished {
                    TimelineView(.everyMinute) { context in
                        let badges = menuUX.badges(collection: collection.progress, career: career.summary, now: context.date)
                        let layout = wide && !typeSize.isAccessibilitySize
                            ? AnyLayout(HStackLayout(alignment: .top, spacing: 20))
                            : AnyLayout(VStackLayout(alignment: .leading, spacing: 16))

                        VStack(alignment: .leading, spacing: 14) {
                            header(wide: wide, badges: badges)
                            if !menuUX.pendingAnnouncements.isEmpty {
                                unlockAnnouncement(menuUX.pendingAnnouncements, narrow: narrow)
                            }
                            layout {
                                modes(now: context.date, narrow: narrow)
                                    .frame(maxWidth: .infinity, alignment: .topLeading)
                                destinations(badges: badges, narrow: narrow)
                                    .frame(maxWidth: .infinity, alignment: .topLeading)
                            }
                        }
                        .transition(.opacity)
                    }
                } else {
                    // Keep the original launch illustration and wordmark, independently
                    // of the dashboard's size and whichever systems are unlocked.
                    VStack(spacing: 26) {
                        wordmark
                            .frame(maxWidth: 290, maxHeight: 180)
                        IntroBlocks()
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
                }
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

    private func header(wide: Bool, badges: MenuBadges) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                wordmark.frame(width: wide ? 194 : 144, height: wide ? 82 : 72)
                Spacer(minLength: 0)
                headerActions(badges: badges)
                    .fixedSize(horizontal: true, vertical: false)
            }
            VStack(alignment: .leading, spacing: 8) {
                wordmark.frame(maxWidth: 190, maxHeight: 82)
                headerActions(badges: badges)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding(.bottom, 2)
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
                            .foregroundStyle(TiltFuseColors.rushOrange)
                            .accessibilityHidden(true)
                        Text(language.number(Int64(collection.progress.balance)))
                            .monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.65)
                    }
                    .font(.system(.subheadline, design: .rounded, weight: .black))
                    .foregroundStyle(TiltFuseColors.ink)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 48)
                    .arcadeCard(16, fill: .white, accent: TiltFuseColors.gold)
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
                    .foregroundStyle(TiltFuseColors.ink)
                    .frame(width: 48, height: 48)
                    .arcadeCard(16, fill: .white, accent: TiltFuseColors.rushBlue)
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 16))
            .accessibilityLabel(language(.settings))
            .accessibilityIdentifier("home.settings")
        }
    }

    private func heading(_ title: String) -> some View {
        Text(title)
            .font(.system(.title3, design: .rounded, weight: .black))
            .foregroundStyle(TiltFuseColors.ink)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 3)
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

    private func modes(now: Date, narrow: Bool) -> some View {
        let hasSave = savedEndless != nil
        let today = DailyChallenge(date: now)
        return VStack(alignment: .leading, spacing: 9) {
            heading(language(.play))
            DashboardModeCard(mode: .endless, day: nil, featured: true, hasSave: hasSave, expanded: endlessExpanded) { selected in
                if hasSave {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) { endlessExpanded.toggle() }
                } else {
                    start(selected)
                }
            }
            if hasSave && endlessExpanded {
                let layout = typeSize.isAccessibilitySize || narrow
                    ? AnyLayout(VStackLayout(spacing: 8))
                    : AnyLayout(HStackLayout(spacing: 8))
                layout {
                    DashboardAction(title: language(.resume), symbol: "play.fill", action: resumeEndless)
                        .accessibilityIdentifier("home.endless.resume")
                    DashboardAction(title: language(.newGame), symbol: "plus", action: { start(.endless) })
                        .accessibilityIdentifier("home.endless.new")
                }
            }

            if typeSize.isAccessibilitySize || narrow {
                DashboardModeCard(mode: .blitz, day: nil, featured: true, start: start)
                DashboardModeCard(mode: .daily, day: today, featured: true, start: start).id(today.dayUTC)
            } else {
                Grid(horizontalSpacing: 9, verticalSpacing: 9) {
                    GridRow {
                        DashboardModeCard(mode: .blitz, day: nil, featured: false, start: start)
                        DashboardModeCard(mode: .daily, day: today, featured: false, start: start).id(today.dayUTC)
                    }
                }
            }
        }
    }

    private var availableDestinations: [Destination] {
        var items: [Destination] = [.missions]
        if menuUX.isUnlocked(.collection) { items.append(.collection) }
        if menuUX.isUnlocked(.career) { items.append(.career) }
        if menuUX.isUnlocked(.weekly) { items.append(.weekly) }
        items.append(.rankings)
        return items
    }

    private func destinations(badges: MenuBadges, narrow: Bool) -> some View {
        let items = availableDestinations
        return VStack(alignment: .leading, spacing: 9) {
            heading(language(.menuProgress))
            if typeSize.isAccessibilitySize || narrow {
                ForEach(items, id: \.self) { item in destination(item, badges: badges) }
            } else {
                // Pair only unlocked destinations. The last odd item spans the
                // whole row instead of leaving a dead tile or hiding a route.
                Grid(horizontalSpacing: 9, verticalSpacing: 9) {
                    ForEach(Array(stride(from: 0, to: items.count, by: 2)), id: \.self) { index in
                        GridRow {
                            destination(items[index], badges: badges)
                                .gridCellColumns(index + 1 == items.count ? 2 : 1)
                            if index + 1 < items.count {
                                destination(items[index + 1], badges: badges)
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func destination(_ item: Destination, badges: MenuBadges) -> some View {
        switch item {
        case .missions:
            DashboardShortcut(title: language(.dailyMissions), symbol: "checklist",
                              ramp: TiltFuseColors.springGreenRamp, badge: badges.missions) {
                openCollection(.missions)
            }
            .accessibilityIdentifier("home.missions")
        case .collection:
            DashboardShortcut(title: language(.blockThemes), symbol: "square.grid.2x2.fill",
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
            DashboardShortcut(title: language(.leaderboards), symbol: "trophy.fill",
                              ramp: TiltFuseColors.turquoiseRamp, action: openLeaderboards)
                .accessibilityIdentifier("home.rankings")
        }
    }
}

/// Every dashboard label is dark ink on an opaque, light surface. The original
/// vivid ramps are reserved for artwork, never used as text backgrounds.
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

    var body: some View {
        Button {
            ArcadeFeedback.click()
            action()
        } label: {
            HStack(spacing: 8) {
                DashboardGlyph(symbol: symbol, ramp: ramp, size: 38)
                    .menuBadgeDot(badge && !isNew, label: language(.newBadge))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(.subheadline, design: .rounded, weight: .heavy))
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(.caption, design: .rounded, weight: .semibold))
                            .foregroundStyle(TiltFuseColors.mutedInk)
                    }
                    if isNew {
                        Text(language(.newBadge))
                            .font(.system(.caption2, design: .rounded, weight: .black))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(TiltFuseColors.rose, in: Capsule())
                            .accessibilityHidden(true)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)
            }
            .foregroundStyle(TiltFuseColors.ink)
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 66, maxHeight: .infinity, alignment: .leading)
            .arcadeCard(19, fill: .white, accent: TiltFuseColors.rim)
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 19))
        .accessibilityElement(children: .combine)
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

private struct DashboardModeCard: View {
    @Environment(\.gameLanguage) private var language
    @Environment(\.dynamicTypeSize) private var typeSize
    let mode: GameMode
    let featured: Bool
    let hasSave: Bool
    let expanded: Bool
    let start: (GameMode) -> Void
    @AppStorage private var record: Int

    init(mode: GameMode, day: DailyChallenge?, featured: Bool,
         hasSave: Bool = false, expanded: Bool = false, start: @escaping (GameMode) -> Void) {
        self.mode = mode
        self.featured = featured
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
        let horizontal = featured && !typeSize.isAccessibilitySize
        let shape = RoundedRectangle(cornerRadius: 23, style: .continuous)
        return Button {
            ArcadeFeedback.click()
            start(mode)
        } label: {
            if horizontal {
                copy
                    .padding(12)
                    .padding(.leading, 82)
                    .frame(minHeight: 104, alignment: .center)
                    .background(alignment: .leading) {
                        artwork(horizontal: true).frame(width: 82)
                    }
                    .background(.white, in: shape)
                .clipShape(shape)
                .overlay(shape.strokeBorder(TiltFuseColors.rim.opacity(0.42), lineWidth: 1.5).allowsHitTesting(false))
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    artwork(horizontal: false)
                        .frame(height: 50)
                    copy
                        .padding(11)
                        .frame(maxHeight: .infinity, alignment: .topLeading)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(.white, in: shape)
                .clipShape(shape)
                .overlay(shape.strokeBorder(TiltFuseColors.rim.opacity(0.42), lineWidth: 1.5).allowsHitTesting(false))
            }
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 23))
        .accessibilityElement(children: .combine)
        .accessibilityHint(language(hasSave ? (expanded ? .hideOptions : .showOptions) : .startHint))
        .accessibilityIdentifier("home.mode." + String(describing: mode))
    }

    private func artwork(horizontal: Bool) -> some View {
        ZStack {
            ramp
            // The original block vocabulary keeps the cards tied to the game.
            // The tiles are lightweight SwiftUI faces rather than live scenes.
            RushBlockFace(tint: TiltFuseColors.gold)
                .frame(width: 30, height: 30)
                .rotationEffect(.degrees(18))
                .offset(x: horizontal ? 23 : -36, y: horizontal ? -35 : -19)
                .opacity(0.52)
            RushBlockFace(tint: TiltFuseColors.electric)
                .frame(width: 25, height: 25)
                .rotationEffect(.degrees(-20))
                .offset(x: horizontal ? -24 : 45, y: horizontal ? 35 : 18)
                .opacity(0.68)
            Image(systemName: symbol)
                .font(.system(size: horizontal ? 26 : 20, weight: .black, design: .rounded))
                .foregroundStyle(TiltFuseColors.ink)
                .frame(width: horizontal ? 48 : 36, height: horizontal ? 48 : 36)
                .background(.white, in: RoundedRectangle(cornerRadius: horizontal ? 16 : 12))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .trailing) {
            if !horizontal {
                playGlyph
                    .padding(.trailing, 8)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private var playGlyph: some View {
        Image(systemName: hasSave ? (expanded ? "chevron.up" : "chevron.down") : "play.fill")
            .font(.system(size: 11, weight: .black))
            .foregroundStyle(TiltFuseColors.ink)
            .frame(width: 26, height: 26)
            .background(.white, in: Circle())
            .accessibilityHidden(true)
    }

    private var copy: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center, spacing: 5) {
                Text(language(mode.title))
                    .font(.system(featured ? .title3 : .headline, design: .rounded, weight: .black))
                    .fixedSize(horizontal: false, vertical: true)
                if featured && !typeSize.isAccessibilitySize {
                    Spacer(minLength: 0)
                    Image(systemName: hasSave ? (expanded ? "chevron.up" : "chevron.down") : "play.fill")
                        .font(.system(size: 11, weight: .black))
                        .frame(width: 26, height: 26)
                        .background(TiltFuseColors.sky, in: Circle())
                        .accessibilityHidden(true)
                }
            }
            Text(hasSave ? language(.resume) : detail)
                .font(.system(.caption, design: .rounded, weight: .semibold))
                .foregroundStyle(TiltFuseColors.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 2) {
                Text(language(mode.recordLabel))
                    .font(.system(.caption2, design: .rounded, weight: .semibold))
                    .foregroundStyle(TiltFuseColors.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
                Label(language.number(Int64(record)), systemImage: "trophy.fill")
                    .font(.system(.subheadline, design: .rounded, weight: .black))
                    .monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.65)
            }
        }
        .foregroundStyle(TiltFuseColors.ink)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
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
