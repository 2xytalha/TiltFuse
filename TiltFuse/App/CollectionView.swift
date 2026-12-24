import SwiftUI

enum CollectionPage: Hashable {
    case missions, themes
}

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
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var store: CollectionStore
    @ObservedObject var menuUX: MenuUXStore
    let close: () -> Void
    @State private var page: CollectionPage
    @State private var focused: Cosmetic
    @State private var confirm = false
    @State private var failed = false

    init(store: CollectionStore, menuUX: MenuUXStore, initialPage: CollectionPage, close: @escaping () -> Void) {
        self.store = store
        self.menuUX = menuUX
        self.close = close
        _page = State(initialValue: initialPage)
        _focused = State(initialValue: .block(store.theme))
    }

    var body: some View {
        let badges = menuUX.badges(collection: store.progress, career: CareerProgress().summary)
        return RushPage(backTitle: language(.home), onBack: close) {
            VStack(spacing: 12) {
                RushHeader(title: language(page == .missions ? .dailyMissions : .blockThemes),
                           symbol: page == .missions ? "checklist" : "square.grid.2x2.fill",
                           accent: TiltFuseColors.rushBlue)
                if menuUX.isUnlocked(.collection) || page == .themes {
                    let tabs = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
                    tabs {
                        MenuAction(CollectionCopy.missionsTab.text(language), symbol: "checklist", primary: page == .missions) {
                            page = .missions
                        }
                        .menuBadgeDot(page != .missions && badges.missions, label: language(.newBadge))
                        MenuAction(language(.blockThemes), symbol: "square.grid.2x2.fill", primary: page == .themes) {
                            page = .themes
                        }
                        .menuBadgeDot(page != .themes && badges.collection, label: language(.newBadge))
                    }
                }
                wallet
                if page == .missions {
                    missions
                    streak
                } else {
                    catalog
                }
            }
        }
        .onAppear {
            store.refresh()
            markViewed(page)
        }
        .onChange(of: page) { _, next in markViewed(next) }
        .onChange(of: store.progress) { _, _ in markViewed(page) }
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

    private var wallet: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            starCount(.balance, amount: store.progress.balance, color: TiltFuseColors.rushOrange)
            starCount(.lifetime, amount: store.progress.stars, color: TiltFuseColors.ink)
        }
        .padding(12)
        .arcadeCard(21, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
    }

    private func starCount(_ title: CollectionCopy, amount: Int, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(title.text(language))
                .font(.system(.caption, design: .rounded, weight: .semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Label(language.number(Int64(amount)), systemImage: "star.fill")
                .font(.system(.title3, design: .rounded, weight: .black))
                .monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.65)
                .foregroundStyle(color)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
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
                Label(completed ? language(.allMissionsDone) : CollectionCopy.setBonus.text(language),
                      systemImage: completed ? "checkmark.seal.fill" : "gift.fill")
                Spacer(minLength: 2)
                Label("+1", systemImage: "star.fill").fixedSize()
            }
            .font(.system(.subheadline, design: .rounded, weight: .heavy))
            .foregroundStyle(completed ? TiltFuseColors.mint : TiltFuseColors.rushOrange)
            .accessibilityElement(children: .combine)
        }
        .padding(15)
        .arcadeCard(23)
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
                Label("+\(mission.reward)", systemImage: "star.fill")
                    .foregroundStyle(TiltFuseColors.rushOrange)
                if done { Image(systemName: "checkmark.circle.fill").foregroundStyle(TiltFuseColors.mint) }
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
            Label((progress.hasShield ? CollectionCopy.shield : .spentShield).text(language),
                  systemImage: progress.hasShield ? "shield.fill" : "shield")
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
            Image(systemName: earned ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(earned ? TiltFuseColors.mint : TiltFuseColors.mutedInk)
                .accessibilityLabel(earned ? language(.missionDone) : language(.pending))
            Text(language(.streakDays, language.number(Int64(days)))).monospacedDigit()
            Spacer(minLength: 2)
            Text(reward).multilineTextAlignment(.trailing)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var catalog: some View {
        VStack(spacing: 10) {
            categories
            VStack(spacing: 10) {
                CosmeticPreview(item: focused, theme: store.theme)
                    .id(focused)
                    .frame(height: 112)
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
                    focused = store.progress.wearing(category)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: category.symbol)
                            .font(.system(.footnote, design: .rounded, weight: .bold))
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
        let selected = item == store.progress.wearing(item.category)
        if store.progress.owns(item) {
            Button {
                ArcadeFeedback.click()
                store.equip(item)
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
            .disabled(selected || store.purchasing != nil)
        } else {
            switch item.gate {
            case .price(let cost):
                let enough = store.progress.balance >= cost
                let price = language.number(Int64(cost)) + " ★"
                if store.purchasing == item {
                    ProgressView().frame(minHeight: 44)
                } else if enough {
                    Button {
                        ArcadeFeedback.click()
                        confirm = true
                    } label: {
                        Text(CollectionCopy.spend.text(language) + " · " + price)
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
                    requirement(language(.toTheme, String(cost - store.progress.balance), item.name(language)))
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
        Label(text, systemImage: "lock.fill")
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .foregroundStyle(TiltFuseColors.mutedInk)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minHeight: 44)
    }

    private func swatch(_ item: Cosmetic) -> some View {
        let active = item == focused
        let worn = item == store.progress.wearing(item.category)
        let owned = store.progress.owns(item)
        return Button {
            ArcadeFeedback.click()
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.14)) { focused = item }
        } label: {
            HStack(spacing: 5) {
                thumbnail(item)
                    .frame(width: 31, height: 31)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name(language))
                        .font(.system(.caption, design: .rounded, weight: .heavy))
                        .fixedSize(horizontal: false, vertical: true)
                    if !owned {
                        Label(lockText(item), systemImage: "lock.fill")
                            .font(.system(.caption2, design: .rounded, weight: .bold))
                            .fixedSize(horizontal: false, vertical: true)
                    } else if worn {
                        Image(systemName: "checkmark.circle.fill").accessibilityLabel(language(.themeSelected))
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
            Image(uiImage: CosmeticArt.ribbon(style).image).resizable().frame(width: 11, height: 34).rotationEffect(.degrees(36))
        case .burst(let style):
            Image(uiImage: CosmeticArt.particle(style).image).resizable().frame(width: 21, height: 21)
        case .field(let style):
            Image(uiImage: CosmeticArt.fieldPreview(style)).resizable()
                .background(TiltFuseColors.sky).clipShape(RoundedRectangle(cornerRadius: 7))
        }
    }

    private func lockText(_ item: Cosmetic) -> String {
        switch item.gate {
        case .price(let cost), .earned(let cost): language.number(Int64(cost)) + " ★"
        case .streak(let days): language(.streakDays, language.number(Int64(days)))
        case .event: CollectionCopy.event.text(language)
        }
    }
}
