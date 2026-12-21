import SwiftUI

enum CollectionPage: Hashable {
    case missions, themes
}

/// Render the very same cached raster used by SpriteKit. No glyph layers.
@MainActor
struct ThemedBlockFace: View {
    let color: BlockColor
    let theme: BlockTheme

    var body: some View {
        Image(uiImage: ArcadeTextures.tileImage(color, theme: theme))
            .resizable()
            .scaledToFit()
            .accessibilityHidden(true)
    }
}

@MainActor
struct CollectionView: View {
    @Environment(\.gameLanguage) private var language
    @ObservedObject var store: CollectionStore
    let close: () -> Void
    @State private var page: CollectionPage

    init(store: CollectionStore, initialPage: CollectionPage, close: @escaping () -> Void) {
        self.store = store
        self.close = close
        _page = State(initialValue: initialPage)
    }

    var body: some View {
        RushPage {
            VStack(spacing: 12) {
                RushHeader(title: language(page == .missions ? .dailyMissions : .blockThemes),
                           symbol: page == .missions ? "checklist" : "square.grid.2x2.fill",
                           accent: TiltFuseColors.rushBlue)
                HStack(spacing: 8) {
                    MenuAction(language(.dailyMissions), symbol: "checklist", primary: page == .missions) {
                        page = .missions
                    }
                    MenuAction(language(.blockThemes), symbol: "square.grid.2x2.fill", primary: page == .themes) {
                        page = .themes
                    }
                }
                if page == .missions { streakCard }
                starCard
                if page == .missions {
                    missions
                } else {
                    themes
                }
                MenuAction(language(.home), symbol: "house.fill", primary: false, action: close)
            }
        }
        .task {
            store.refresh()
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(15)) } catch { return }
                store.refresh()
            }
        }
    }

    private var streakCard: some View {
        let count = store.progress.streak
        let earned = store.progress.isUnlocked(.aurora)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(language(.loginStreak))
                    .font(.system(.headline, design: .rounded, weight: .heavy))
                Spacer(minLength: 2)
                Text(language(.streakDays, language.number(Int64(count))))
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .foregroundStyle(TiltFuseColors.rushBlue)
                    .monospacedDigit()
            }
            HStack(spacing: 4) {
                ForEach(1...CollectionProgress.goal, id: \.self) { day in
                    let checked = day <= count
                    VStack(spacing: 5) {
                        ZStack {
                            if day == CollectionProgress.goal {
                                ThemedBlockFace(color: .violet, theme: .aurora)
                                    .frame(width: 31, height: 31)
                            } else if checked {
                                Image(systemName: "star.fill")
                                    .foregroundStyle(TiltFuseColors.gold)
                            } else {
                                Text(language.number(Int64(day)))
                                    .font(.system(.caption, design: .rounded, weight: .bold))
                                    .foregroundStyle(TiltFuseColors.mutedInk)
                            }
                        }
                        .frame(height: 32)
                        Capsule().fill(checked ? TiltFuseColors.rushBlue : TiltFuseColors.sky)
                            .frame(height: 6)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
            Text(earned ? language(.themeWon, language(.themeAurora)) : language(.streakHint))
                .font(.system(.caption, design: .rounded, weight: .semibold))
                .foregroundStyle(earned ? TiltFuseColors.mint : TiltFuseColors.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(15)
        .arcadeCard(22, accent: TiltFuseColors.rim)
        .accessibilityElement(children: .combine)
    }

    private var starCard: some View {
        HStack(spacing: 10) {
            Image(systemName: "star.fill")
                .font(.system(size: 25, weight: .black))
                .foregroundStyle(TiltFuseColors.rushOrange)
                .frame(width: 42, height: 42)
                .background(.white, in: RoundedRectangle(cornerRadius: 15))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(language(.missionStars))
                    .font(.system(.subheadline, design: .rounded, weight: .heavy))
                Text(language(.starsHint))
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                    .foregroundStyle(TiltFuseColors.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Text(language.number(Int64(store.progress.stars)))
                .font(.system(.title, design: .rounded, weight: .black))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.55)
        }
        .padding(14)
        .arcadeCard(22, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
        .accessibilityElement(children: .combine)
    }

    private var missions: some View {
        VStack(spacing: 9) {
            Text(language(.gcDailyUTC))
                .font(.system(.caption, design: .rounded, weight: .bold))
                .foregroundStyle(TiltFuseColors.mutedInk)
            ForEach(store.progress.missions) { mission in
                missionRow(mission)
            }
            if store.progress.missions.allSatisfy({ store.progress.progress(for: $0) == $0.target }) {
                Label(language(.allMissionsDone), systemImage: "checkmark.circle.fill")
                    .font(.system(.subheadline, design: .rounded, weight: .heavy))
                    .foregroundStyle(TiltFuseColors.mint)
                    .multilineTextAlignment(.center)
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .arcadeCard(18, fill: TiltFuseColors.mintWash, accent: TiltFuseColors.mint)
            }
        }
    }

    private func missionRow(_ mission: DailyMission) -> some View {
        let value = store.progress.progress(for: mission)
        let done = value == mission.target
        let accent = done ? TiltFuseColors.mint : TiltFuseColors.rushBlue
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: done ? "checkmark.circle.fill" : missionIcon(mission.metric))
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(accent)
                    .frame(width: 35, height: 35)
                    .background(.white, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                Text(language(mission.metric.title))
                    .font(.system(.subheadline, design: .rounded, weight: .heavy))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 5)
                Label(done ? language(.missionDone) : "+1", systemImage: done ? "checkmark" : "star.fill")
                    .font(.system(.caption, design: .rounded, weight: .black))
                    .foregroundStyle(done ? TiltFuseColors.mint : TiltFuseColors.rushOrange)
                    .lineLimit(1).minimumScaleFactor(0.65)
            }
            HStack(spacing: 10) {
                ProgressView(value: Double(value), total: Double(mission.target))
                    .tint(accent)
                    .accessibilityHidden(true)
                Text("\(language.number(Int64(value))) / \(language.number(Int64(mission.target)))")
                    .font(.system(.caption, design: .rounded, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(accent)
            }
        }
        .padding(13)
        .arcadeCard(20, fill: done ? TiltFuseColors.mintWash : .white, accent: accent)
        .accessibilityElement(children: .combine)
    }

    private func missionIcon(_ metric: MissionMetric) -> String {
        switch metric {
        case .matches: "square.grid.3x3.fill"
        case .blocks: "cube.fill"
        case .specials: "sparkles"
        case .combos: "bolt.fill"
        case .rounds: "flag.checkered"
        }
    }

    private var themes: some View {
        VStack(spacing: 9) {
            ForEach(BlockTheme.allCases, id: \.self) { theme in
                themeRow(theme)
            }
        }
    }

    private func themeRow(_ theme: BlockTheme) -> some View {
        let unlocked = store.progress.isUnlocked(theme)
        let selected = store.theme == theme
        let accent = selected ? TiltFuseColors.mint : TiltFuseColors.rushBlue
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(language(theme.title))
                    .font(.system(.headline, design: .rounded, weight: .black))
                Spacer(minLength: 4)
                if theme == .aurora {
                    Label(language(.streakLock), systemImage: unlocked ? "checkmark.seal.fill" : "lock.fill")
                        .font(.system(.caption, design: .rounded, weight: .heavy))
                        .foregroundStyle(TiltFuseColors.dailyInk)
                        .multilineTextAlignment(.trailing)
                } else if !unlocked, let threshold = theme.starsRequired {
                    Label(language(.unlockAtStars, language.number(Int64(threshold))),
                          systemImage: "lock.fill")
                        .font(.system(.caption, design: .rounded, weight: .heavy))
                        .foregroundStyle(TiltFuseColors.mutedInk)
                        .lineLimit(2)
                        .multilineTextAlignment(.trailing)
                }
            }
            HStack(spacing: 1) {
                ForEach([BlockColor.coral, .honey, .mint, .blue, .violet], id: \.self) { color in
                    ThemedBlockFace(color: color, theme: theme)
                        .frame(maxWidth: .infinity)
                        .aspectRatio(1, contentMode: .fit)
                }
            }
            if unlocked {
                Button {
                    ArcadeFeedback.click()
                    store.select(theme)
                } label: {
                    Label(language(selected ? .themeSelected : .themeEquip),
                          systemImage: selected ? "checkmark.circle.fill" : "checkmark.circle")
                        .font(.system(.subheadline, design: .rounded, weight: .heavy))
                        .foregroundStyle(selected ? TiltFuseColors.mint : .white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(selected ? TiltFuseColors.mintWash : TiltFuseColors.rushBlue,
                                    in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(ArcadePressStyle(cornerRadius: 14))
                .disabled(selected)
            }
        }
        .padding(12)
        .arcadeCard(21, fill: .white, accent: accent)
    }
}
