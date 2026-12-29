import SwiftUI

enum CollectionPage: Hashable {
    case missions, themes
}

@MainActor
struct ThemedBlockFace: View {
    let color: BlockColor
    let theme: BlockTheme
    @AppStorage("droprush.colorSymbols") private var symbolPreference = -1
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiate

    var body: some View {
        Image(uiImage: ArcadeTextures.tileImage(color, theme: theme, symbols: symbolPreference == -1 ? differentiate : symbolPreference == 1))
            .resizable()
            .scaledToFit()
            .accessibilityHidden(true)
    }
}

@MainActor
struct CollectionView: View {
    @Environment(\.gameLanguage) private var language
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lobbyPageActive) private var pageActive
    @ObservedObject var store: CollectionStore
    @ObservedObject var menuUX: MenuUXStore
    let close: () -> Void
    @Binding var page: CollectionPage
    @State private var focused: Cosmetic
    @State private var confirm = false
    @State private var failed = false

    init(store: CollectionStore, menuUX: MenuUXStore, page: Binding<CollectionPage>, close: @escaping () -> Void) {
        self.store = store
        self.menuUX = menuUX
        self.close = close
        _page = page
        _focused = State(initialValue: .block(store.theme))
    }

    var body: some View {
        return RushPage(backTitle: language(.home), onBack: close) {
            VStack(spacing: 12) {
                RushHeader(title: language.rewardsTitle, symbol: "gift.fill", accent: TiltFuseColors.dailyInk, asset: "DockRewards")
                ProgressHubTabs(statistics: page == .missions,
                                careerBadge: menuUX.hasNewPill(.collection) || !MenuBadgeRecord.affordableCosmeticKeys(in: store.progress).isSubset(of: menuUX.badgeRecord.seenAffordable),
                                selectCareer: { page = .themes }, selectStats: { page = .missions },
                                rewards: true, available: menuUX.isUnlocked(.collection),
                                taskBadge: store.progress.dailyCompletions > menuUX.badgeRecord.seenCompletedMissions)
                if !menuUX.isUnlocked(.collection) {
                    Text(language(.unlockCollectionIntro)).font(.footnote.bold())
                }
                wallet
                FirstVisitGuide(lesson: page == .missions ? .missions : .collection)
                if page == .missions {
                    missions
                    VStack(spacing: 12) {
                        ForEach(ArcadeMission.allCases) { mission in
                            if mission != .chain { Divider() }
                            arcadeRow(mission)
                        }
                    }.padding(15).arcadeCard(23)
                    streak
                } else {
                    catalog
                }
            }
        }
        .onChange(of: pageActive, initial: true) { _, active in
            guard active else { return }
            store.refresh()
            markViewed(page)
        }
        .onChange(of: page) { _, next in if pageActive { markViewed(next) } }
        .onChange(of: store.progress) { _, _ in if pageActive { markViewed(page) } }
        .alert(CollectionCopy.error.text(language), isPresented: $failed) {
            Button(language(.close), role: .cancel) {}
        }
    }

    private func markViewed(_ current: CollectionPage) {
        switch current {
        case .missions: menuUX.markMissionsSeen(collection: store.progress)
        case .themes: menuUX.markCollectionSeen(collection: store.progress)
        }
    }

    private var walletCount: Int {
        #if UNSIGNED_PREVIEW
        if let amount = store.previewStars { return amount }
        #endif
        return page == .missions ? store.progress.stars : store.progress.balance
    }

    private var wallet: some View {
        let missions = page == .missions
        return HStack(spacing: 8) {
            GlossyArtImage(missions ? .star : .coin, size: 24)
                .accessibilityHidden(true)
            Text((missions ? CollectionCopy.lifetime : .balance).text(language))
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 6)
            Text(language.number(Int64(walletCount)))
                .font(.system(.headline, design: .rounded, weight: .black))
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1).minimumScaleFactor(0.65)
        }
        .foregroundStyle(TiltFuseColors.ink)
        .padding(.horizontal, 14).padding(.vertical, 9)
        .arcadeCard(17, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(missions ? "missions.lifetimeStars" : "collection.balance")
    }

    private var missions: some View {
        let completed = store.progress.completedMissions == 3
        return VStack(spacing: 12) {
            Text(language(.gcDailyUTC))
                .font(.system(.caption, design: .rounded, weight: .bold))
                .foregroundStyle(TiltFuseColors.mutedInk)
                .multilineTextAlignment(.center)
            ForEach(store.progress.missions) { mission in
                missionRow(mission)
                Divider()
            }
            HStack(spacing: 8) {
                GlossyLabel(completed ? language(.allMissionsDone) : CollectionCopy.setBonus.text(language),
                            icon: completed ? .check : .gift, iconSize: 20)
                Spacer(minLength: 2)
                GlossyLabel("+1", icon: .star, iconSize: 16, spacing: 4).fixedSize()
            }
            .font(.system(.subheadline, design: .rounded, weight: .heavy))
            .foregroundStyle(completed ? TiltFuseColors.mint : TiltFuseColors.rushOrange)
            .accessibilityElement(children: .combine)
        }
        .padding(15)
        .arcadeCard(23)
    }

    private func arcadeRow(_ mission: ArcadeMission) -> some View {
        let progress = store.progress
        let value = progress.arcadeCount(mission)
        let target = mission.target(progress.day)
        let done = value >= target
        let title = mission == .chain ? language.puzzleTitle : (mission == .beat ? language.fitTitle : "2048")
        let asset = mission == .chain ? "PuzzlePieces" : (mission == .beat ? "FitTiles" : "GlossyBadgeMergeRank")
        return VStack(alignment: .leading, spacing: 7) {
            HStack {
                GlossyLabel(title, asset: asset, iconSize: 23)
                    .foregroundStyle(done ? TiltFuseColors.mint : TiltFuseColors.rushBlue)
                Spacer(minLength: 2)
                GlossyLabel("+1 DC", icon: .coin, iconSize: 20, spacing: 3)
                if done { GlossyArtImage(.check, size: 16).accessibilityLabel(language(.missionDone)) }
            }
            Text(mission.label(language))
            HStack {
                ProgressView(value: Double(value), total: Double(target))
                    .tint(done ? TiltFuseColors.mint : TiltFuseColors.rushBlue).accessibilityHidden(true)
                Text("\(value) / \(target)").monospacedDigit().font(.caption.bold())
            }
        }
        .font(.system(.subheadline, design: .rounded, weight: .heavy))
        .accessibilityElement(children: .combine)
    }

    private func missionRow(_ mission: DailyMission) -> some View {
        let value = store.progress.progress(for: mission)
        let done = value == mission.target
        let tier: CollectionCopy = mission.reward == 1 ? .easy : (mission.reward == 2 ? .medium : .hard)
        let accent = done ? TiltFuseColors.mint : TiltFuseColors.rushBlue
        return VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(tier.text(language)).foregroundStyle(accent)
                Spacer(minLength: 3)
                GlossyLabel("+\(mission.reward)", icon: .star, iconSize: 15, spacing: 3)
                    .foregroundStyle(TiltFuseColors.rushOrange)
                if done { GlossyArtImage(.check, size: 16).accessibilityHidden(true) }
            }
            .font(.system(.caption, design: .rounded, weight: .heavy))
            Text(mission.title(language))
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                ProgressView(value: Double(value), total: Double(mission.target))
                    .tint(accent).accessibilityHidden(true)
                Text("\(language.number(Int64(value))) / \(language.number(Int64(mission.target)))")
                    .font(.system(.caption, design: .rounded, weight: .heavy))
                    .monospacedDigit().foregroundStyle(accent)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var streak: some View {
        let progress = store.progress
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(language(.loginStreak))
                Spacer(minLength: 4)
                Text(language(.streakDays, language.number(Int64(progress.streak))))
                    .foregroundStyle(TiltFuseColors.rushBlue)
            }
            .font(.system(.headline, design: .rounded, weight: .heavy))
            GlossyLabel((progress.hasShield ? CollectionCopy.shield : .spentShield).text(language),
                        icon: .shield, iconSize: 18)
                .opacity(progress.hasShield ? 1 : 0.72)
                .foregroundStyle(TiltFuseColors.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
            ForEach([3, 7, 14, 30, 60, 100], id: \.self) { days in
                milestone(days)
            }
        }
        .font(.system(.subheadline, design: .rounded, weight: .semibold))
        .padding(15)
        .arcadeCard(23, fill: TiltFuseColors.mintWash, accent: TiltFuseColors.mint)
    }

    private func milestone(_ days: Int) -> some View {
        let earned = store.progress.bestStreak >= days
        let item = Cosmetic.all.first { $0.gate == .streak(days) }
        let reward = days == 100 ? CollectionCopy.legend.text(language) : (item?.name(language) ?? "+5 ★")
        return HStack(spacing: 8) {
            if earned {
                GlossyArtImage(.check, size: 18)
                    .accessibilityLabel(language(.missionDone))
            } else {
                Image(systemName: "circle")
                    .foregroundStyle(TiltFuseColors.mutedInk)
                    .accessibilityLabel(language(.pending))
            }
            Text(language(.streakDays, language.number(Int64(days)))).monospacedDigit()
            Spacer(minLength: 2)
            Text(reward).multilineTextAlignment(.trailing)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var catalog: some View {
        VStack(spacing: 10) {
            categories.zIndex(1)
            VStack(spacing: 10) {
                CosmeticPreview(item: focused, theme: store.theme)
                    .id(focused)
                    .frame(height: 112)
                    .allowsHitTesting(false)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                Text(focused.name(language))
                    .font(.system(.headline, design: .rounded, weight: .black))
                    .multilineTextAlignment(.center)
                action(for: focused)
            }
            .padding(11)
            .arcadeCard(23, accent: TiltFuseColors.rushBlue)
            let minimum: CGFloat = typeSize.isAccessibilitySize ? 260 : 144
            LazyVGrid(columns: [GridItem(.adaptive(minimum: minimum), spacing: 8)], spacing: 8) {
                ForEach(focused.category.items, id: \.self) { item in swatch(item) }
            }
        }
    }

    private var categories: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 260 : 126), spacing: 7)], spacing: 7) {
            ForEach(CosmeticCategory.allCases, id: \.self) { category in
                let selected = focused.category == category
                Button {
                    ArcadeFeedback.click()
                    focused = store.wearing(category)
                } label: {
                    HStack(spacing: 6) {
                        GlossyArtImage(asset: category.glossyAsset, size: 20, fallbackSymbol: category.symbol)
                            .accessibilityHidden(true)
                        Text(category.name(language))
                            .font(.system(.subheadline, design: .rounded, weight: .heavy))
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                            .minimumScaleFactor(0.75)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 6)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(selected ? Color.white : TiltFuseColors.rushBlue)
                    .background(selected ? TiltFuseColors.rushBlue : .white, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(ArcadePressStyle(cornerRadius: 14))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private func action(for item: Cosmetic) -> some View {
        let selected = item == store.wearing(item.category)
        if store.available(item) {
            Button {
                ArcadeFeedback.click()
                store.equip(item)
            } label: {
                GlossyLabel(language(selected ? .themeSelected : .themeEquip), icon: .check, iconSize: 18)
                    .font(.system(.subheadline, design: .rounded, weight: .heavy))
                    .foregroundStyle(selected ? TiltFuseColors.mint : .white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(selected ? TiltFuseColors.mintWash : TiltFuseColors.rushBlue,
                                in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 14))
            .disabled(selected || store.purchasing != nil)
        } else {
            switch item.gate {
            case .price(let cost):
                let enough = store.progress.balance >= cost
                let price = language.number(Int64(cost)) + " DC"
                if store.purchasing == item {
                    ProgressView().frame(minHeight: 44)
                } else if enough {
                    Button {
                        ArcadeFeedback.click()
                        confirm = true
                    } label: {
                        GlossyLabel(CollectionCopy.spend.text(language) + " · " + price, icon: .coin, iconSize: 21)
                            .font(.system(.subheadline, design: .rounded, weight: .heavy))
                            .foregroundStyle(TiltFuseColors.ink).frame(maxWidth: .infinity, minHeight: 44)
                            .background(TiltFuseColors.springGreenRamp, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .arcadeGloss(cornerRadius: 14)
                    }
                    .buttonStyle(ArcadePressStyle(cornerRadius: 14))
                    .disabled(store.purchasing != nil)
                    .confirmationDialog(item.name(language) + " · " + price, isPresented: $confirm, titleVisibility: .visible) {
                        Button(CollectionCopy.spend.text(language)) {
                            Task {
                                let success = await store.buy(item)
                                if !success { failed = true }
                            }
                        }
                        Button(language(.close), role: .cancel) {}
                    } message: { Text(CollectionCopy.confirmation.text(language)) }
                } else {
                    requirement(language(.toTheme, String(cost - store.progress.balance), item.name(language)).replacingOccurrences(of: "★", with: "DC"))
                }
            case .earned(let stars):
                requirement(language(.unlockAtStars, language.number(Int64(stars))))
            case .streak(let days):
                requirement(language(.loginStreak) + " · " + language(.streakDays, language.number(Int64(days))))
            case .event(let index):
                requirement(CollectionCopy.event.text(language) + " · " + (WeeklyEvent(rawValue: index)?.title(in: language) ?? ""))
            }
        }
    }

    private func requirement(_ text: String) -> some View {
        GlossyLabel(text, icon: .lock, iconSize: 16)
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .foregroundStyle(TiltFuseColors.mutedInk)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minHeight: 44)
    }

    private func swatch(_ item: Cosmetic) -> some View {
        let active = item == focused
        let worn = item == store.wearing(item.category)
        let owned = store.available(item)
        return Button {
            ArcadeFeedback.click()
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.14)) { focused = item }
        } label: {
            HStack(spacing: 5) {
                thumbnail(item)
                    .frame(width: 31, height: 31).allowsHitTesting(false)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name(language))
                        .font(.system(.caption, design: .rounded, weight: .heavy))
                        .fixedSize(horizontal: false, vertical: true)
                    if !owned {
                        GlossyLabel(lockText(item), icon: priceIcon(item), iconSize: 13, spacing: 4)
                            .font(.system(.caption2, design: .rounded, weight: .bold))
                            .fixedSize(horizontal: false, vertical: true)
                    } else if worn {
                        GlossyArtImage(.check, size: 16).accessibilityLabel(language(.themeSelected))
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(7).frame(minHeight: 54)
            .foregroundStyle(active ? Color.white : TiltFuseColors.ink)
            .background(active ? TiltFuseColors.rushBlue : .white, in: RoundedRectangle(cornerRadius: 15))
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 15))
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    @ViewBuilder
    private func thumbnail(_ item: Cosmetic) -> some View {
        switch item {
        case .block(let theme):
            ThemedBlockFace(color: .violet, theme: theme)
        case .trail(let style):
            Image(uiImage: CosmeticArt.ribbon(style).image).resizable().scaledToFit()
                .frame(width: 14, height: 32).rotationEffect(.degrees(36))
        case .burst(let style):
            Image(uiImage: CosmeticArt.particle(style).image).resizable().scaledToFit()
                .frame(width: 28, height: 28)
        case .music, .sound: EmptyView()
        case .field(let style):
            Image(uiImage: CosmeticArt.fieldPreview(style)).resizable().scaledToFill()
                .frame(width: 31, height: 31).allowsHitTesting(false)
                .background(TiltFuseColors.sky).clipShape(RoundedRectangle(cornerRadius: 7))
        }
    }

    private func priceIcon(_ item: Cosmetic) -> GlossyIcon {
        if case .price = item.gate { return .coin }
        return .lock
    }

    private func lockText(_ item: Cosmetic) -> String {
        switch item.gate {
        case .price(let cost): language.number(Int64(cost)) + " DC"
        case .earned(let cost): language.number(Int64(cost)) + " ★"
        case .streak(let days): language(.streakDays, language.number(Int64(days)))
        case .event: CollectionCopy.event.text(language)
        }
    }
}
