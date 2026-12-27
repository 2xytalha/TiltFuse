import SwiftUI

struct CareerButton: View {
    @Environment(\.gameLanguage) private var language
    @ObservedObject var store: CareerStore
    var badge = false
    var isNew = false
    let open: () -> Void

    var body: some View {
        DashboardShortcut(title: CareerCopy.career.text(language),
                          subtitle: language(.level, String(store.displayedSummary.level)),
                          symbol: "chart.bar.fill", ramp: TiltFuseColors.goldRamp,
                          badge: badge, isNew: isNew, action: open)
            .accessibilityValue(store.displayedSummary.title.text(language))
    }
}

struct CareerView: View {
    @Environment(\.gameLanguage) private var language
    @ObservedObject var store: CareerStore
    let hubTabs: ProgressHubTabs
    let cloud: () -> Void
    let settings: () -> Void
    let close: () -> Void
    @State private var expandedAchievements: Bool?
    @State private var achievementPage = 0
    private let achievementPageSize = 4

    var body: some View {
        RushPage(backTitle: language(.home), onBack: close) {
            VStack(spacing: 14) {
                RushHeader(title: CareerCopy.career.text(language), symbol: "person.crop.circle.fill",
                           accent: TiltFuseColors.mint)
                hubTabs
                profile
                HStack {
                    Text(CareerCopy.achievements.text(language)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Text("\(store.displayedSummary.earned.count) / \(CareerBadge.allCases.count)").monospacedDigit()
                        .foregroundStyle(TiltFuseColors.dailyInk)
                }
                .font(.system(.title3, design: .rounded, weight: .black))
                Text(CareerCopy.xpHint.text(language))
                    .font(.system(.footnote, design: .rounded, weight: .semibold))
                    .foregroundStyle(TiltFuseColors.mutedInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                achievementGroup(earned: true)
                achievementGroup(earned: false)
                HStack(spacing: 8) { tools }
                synchronization
            }
        }
    }

    @ViewBuilder
    private var tools: some View {
        utility(language(.settings), icon: .gear, action: settings)
        utility("iCloud", icon: .cloudSync, action: cloud)
            .accessibilityLabel(CloudCopy.title.text(language))
    }

    private func utility(_ title: String, icon: GlossyIcon, action: @escaping () -> Void) -> some View {
        Button {
            ArcadeFeedback.click()
            action()
        } label: {
            HStack(spacing: 5) {
                GlossyArtImage(icon, size: 23).accessibilityHidden(true)
                Text(title).font(.system(size: 15, weight: .heavy, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
            .foregroundStyle(TiltFuseColors.ink)
            .padding(.horizontal, 5)
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 52, maxHeight: 52)
            .arcadeCard(16, fill: .white, accent: TiltFuseColors.rim)
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 16))
        .frame(minWidth: 0, maxWidth: .infinity)
    }

    private var profile: some View {
        let summary = store.displayedSummary
        return VStack(spacing: 12) {
            levelShield(summary)
            Text(summary.title.text(language))
                .font(.system(.title3, design: .rounded, weight: .black))
                .multilineTextAlignment(.center)
            rankTrack(summary)
            Text(summary.level < 100
                 ? language.number(Int64(summary.xp)) + " / " + language.number(Int64(summary.nextXP)) + " XP"
                 : language.number(Int64(summary.xp)) + " XP")
                .font(.system(.subheadline, design: .rounded, weight: .bold)).monospacedDigit()
            TimelineView(.everyMinute) { context in
                HStack(spacing: 7) {
                    GlossyLabel(CareerCopy.dailyStreak.text(language), icon: .flame, iconSize: 18)
                    Spacer(minLength: 2)
                    Text(language.streakLength(store.progress.dailyStreak(at: context.date)))
                }
                .font(.system(.footnote, design: .rounded, weight: .bold))
            }
        }
        .foregroundStyle(TiltFuseColors.ink)
        .padding(16)
        .arcadeCard(24, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
        .accessibilityElement(children: .combine)
    }

    private func levelShield(_ summary: CareerSummary) -> some View {
        ZStack {
            if let rank = summary.activeFrame {
                Image("GlossyRank\(rank)")
                    .resizable().scaledToFit()
                    .shadow(color: TiltFuseColors.ink.opacity(0.22), radius: 3, y: 4)
            } else {
                Image(systemName: "shield.fill")
                    .resizable().scaledToFit()
                    .foregroundStyle(TiltFuseColors.goldRamp)
                    .frame(width: 120, height: 124)
                    .shadow(color: TiltFuseColors.rushOrange.opacity(0.60), radius: 2, y: 4)
                Image(systemName: "shield.fill")
                    .resizable().scaledToFit()
                    .foregroundStyle(TiltFuseColors.endlessMenu)
                    .frame(width: 96, height: 99)
            }
            Text(language.number(Int64(summary.level)))
                .font(.system(size: 42, weight: .black, design: .rounded))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
                .frame(width: 68)
                .foregroundStyle(.white)
                .shadow(color: TiltFuseColors.ink, radius: 1, y: 3)
                .offset(y: summary.level >= 75 ? 2 : -4)
        }
        .frame(width: 124, height: 124)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language(.level, String(summary.level)))
    }

    private func rankTrack(_ summary: CareerSummary) -> some View {
        let progress = CareerSummary.rankFraction(level: summary.level, progress: summary.fraction)
        return GeometryReader { geo in
            let side = min(44, geo.size.width / 5.5)
            let width = max(0, geo.size.width - side / 2)
            ZStack(alignment: .topLeading) {
                Text(CareerCopy.profileFrames.text(language))
                    .font(.system(.caption, design: .rounded, weight: .heavy))
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .frame(width: max(1, width / 4 - side / 2 - 3), height: side, alignment: .leading)
                ZStack(alignment: .leading) {
                    Capsule().fill(.white)
                    Capsule().fill(TiltFuseColors.springGreenRamp)
                        .frame(width: width * CGFloat(progress))
                    Capsule().strokeBorder(TiltFuseColors.rim, lineWidth: 1.5)
                }
                .frame(width: width, height: 10)
                .offset(y: side + 3)
                ForEach(CareerSummary.frameLevels, id: \.self) { level in
                    let earned = summary.level >= level
                    VStack(spacing: 0) {
                        Image("GlossyRank\(level)")
                            .resizable().scaledToFit()
                            .frame(width: side, height: side)
                            .saturation(earned ? 1 : 0.55)
                            .opacity(earned ? 1 : 0.76)
                            .overlay {
                                Text(String(level))
                                    .font(.system(size: side * (level == 100 ? 0.27 : 0.34),
                                                  weight: .black, design: .rounded))
                                    .foregroundStyle(.white)
                                    .offset(y: level >= 75 ? 1 : -1)
                            }
                        Circle()
                            .fill(earned ? TiltFuseColors.mint : Color.white)
                            .overlay(Circle().strokeBorder(earned ? TiltFuseColors.ink : TiltFuseColors.rim, lineWidth: 2))
                            .frame(width: 16, height: 16)
                    }
                    .position(x: width * CGFloat(level) / 100, y: (side + 16) / 2)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(language(.level, String(level)))
                    .accessibilityValue(earned ? CareerCopy.unlocked.text(language) : language(.pending))
                }
            }
            .frame(width: geo.size.width, height: side + 16, alignment: .topLeading)
        }
        .frame(height: 60)
    }

    private var synchronization: some View {
        HStack(spacing: 8) {
            switch store.sync {
            case .local: Label(CareerCopy.local.text(language), systemImage: "iphone")
            case .differentAccount: GlossyLabel(CareerCopy.changed.text(language), icon: .profile, iconSize: 16)
            case .ready: GlossyLabel(CareerCopy.synced.text(language), icon: .check, iconSize: 16)
            case .syncing:
                ProgressView()
                Text(language(.gcChecking))
            case .pending:
                Text(CareerCopy.syncPending.text(language))
                Button(language(.retry)) {
                    ArcadeFeedback.click()
                    store.retry()
                }
                .frame(minHeight: 44).foregroundStyle(TiltFuseColors.rushBlue)
            }
        }
        .font(.system(.footnote, design: .rounded, weight: .bold))
        .foregroundStyle(TiltFuseColors.mutedInk)
        .multilineTextAlignment(.center)
    }

    private func achievementTitle(earned: Bool) -> String {
        switch language {
        case .en: earned ? "Earned" : "Locked"
        case .tr: earned ? "Kazanılanlar" : "Kilitliler"
        case .es: earned ? "Conseguidos" : "Bloqueados"
        case .de: earned ? "Erreicht" : "Gesperrt"
        case .fr: earned ? "Obtenus" : "Verrouillés"
        case .ja: earned ? "獲得済み" : "未獲得"
        case .pt: earned ? "Conquistadas" : "Bloqueadas"
        }
    }

    private func achievementGroup(earned: Bool) -> some View {
        let badges = CareerBadge.allCases.filter { (store.displayedSummary.basisPoints($0) >= 10_000) == earned }
        let expanded = expandedAchievements == earned
        let pages = max(1, (badges.count + achievementPageSize - 1) / achievementPageSize)
        let page = min(achievementPage, pages - 1)
        let accent = earned ? TiltFuseColors.mint : TiltFuseColors.dailyInk
        return VStack(spacing: 0) {
            Button {
                ArcadeFeedback.click()
                expandedAchievements = expanded ? nil : earned
                achievementPage = 0
            } label: {
                HStack(spacing: 8) {
                    GlossyArtImage(earned ? .check : .lock, size: 22)
                        .accessibilityHidden(true)
                    Text(achievementTitle(earned: earned))
                        .font(.system(.headline, design: .rounded, weight: .black))
                    Spacer(minLength: 4)
                    Text(language.number(Int64(badges.count))).monospacedDigit()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                }
                .foregroundStyle(TiltFuseColors.ink)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(badges.isEmpty)
            .accessibilityIdentifier(earned ? "career.earned" : "career.locked")
            if expanded && !badges.isEmpty {
                ForEach(Array(badges.dropFirst(page * achievementPageSize).prefix(achievementPageSize))) { badge in
                    Divider()
                    badgeRow(badge)
                }
                .padding(.horizontal, 12)
                if pages > 1 {
                    Divider()
                    HStack {
                        Button {
                            ArcadeFeedback.click()
                            achievementPage = max(0, page - 1)
                        } label: {
                            GlossyArtImage(.back, size: 22, fallbackSymbol: "chevron.left")
                                .frame(width: 44, height: 44)
                        }
                        .disabled(page == 0)
                        .accessibilityLabel(language(.back))
                        Spacer()
                        Text("\(page + 1) / \(pages)")
                            .monospacedDigit()
                            .font(.system(.caption, design: .rounded, weight: .bold))
                        Spacer()
                        Button {
                            ArcadeFeedback.click()
                            achievementPage = min(pages - 1, page + 1)
                        } label: {
                            GlossyArtImage(.next, size: 22, fallbackSymbol: "chevron.right")
                                .frame(width: 44, height: 44)
                        }
                        .disabled(page == pages - 1)
                        .accessibilityLabel(language(.next))
                    }
                    .foregroundStyle(accent)
                    .padding(.horizontal, 8)
                }
            }
        }
        .arcadeCard(20, fill: .white, accent: accent)
    }

    private func badgeRow(_ badge: CareerBadge) -> some View {
        let points = store.displayedSummary.basisPoints(badge)
        let earned = points == 10_000
        let accent = earned ? TiltFuseColors.rushOrange : TiltFuseColors.rushBlue
        return HStack(spacing: 11) {
            GlossyArtImage(asset: badge.glossyAsset, size: 42, fallbackSymbol: badge.symbol)
                .opacity(earned ? 1 : 0.45)
                .frame(width: 46, height: 46)
                .background(earned ? TiltFuseColors.cream : TiltFuseColors.sky, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(badge.name(language))
                        .font(.system(.headline, design: .rounded, weight: .heavy))
                    Spacer(minLength: 2)
                    if earned {
                        GlossyArtImage(.check, size: 20)
                            .accessibilityLabel(CareerCopy.unlocked.text(language))
                    } else {
                        Text((Double(points) / 10_000).formatted(.percent.locale(language.locale)
                            .precision(.fractionLength(0...2))))
                            .font(.system(.caption, design: .rounded, weight: .bold))
                            .foregroundStyle(accent).monospacedDigit()
                    }
                }
                Text(badge.detail(language)).foregroundStyle(TiltFuseColors.mutedInk)
                    .font(.system(.footnote, design: .rounded, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                if !earned {
                    ProgressView(value: Double(points), total: 10_000).tint(accent)
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(.vertical, 12).accessibilityElement(children: .combine)
    }
}

struct CareerRewards: View {
    @Environment(\.gameLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduce
    @ObservedObject var store: CareerStore
    @State private var revealed = false
    @State private var expanded = false

    var body: some View {
        if store.earnedXP > 0 || !store.unlocked.isEmpty {
            VStack(spacing: 6) {
                HStack {
                    Text(language(.level, String(store.summary.level)))
                    Spacer()
                    Text("+\(language.number(Int64(store.earnedXP))) XP").monospacedDigit()
                }
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                ProgressView(value: revealed || reduce ? store.summary.fraction : 0)
                    .tint(TiltFuseColors.dailyInk).accessibilityHidden(true)
                if let first = store.unlocked.first {
                    if store.unlocked.count == 1 { ribbon(first) }
                    else {
                        Button {
                            ArcadeFeedback.click()
                            withAnimation(reduce ? nil : .easeOut(duration: 0.18)) { expanded.toggle() }
                        } label: {
                            HStack {
                                ribbon(first)
                                Spacer(minLength: 4)
                                Text("+\(store.unlocked.count - 1)")
                                Image(systemName: expanded ? "chevron.up" : "chevron.down")
                            }.frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        if expanded {
                            ForEach(Array(store.unlocked.dropFirst())) { ribbon($0) }
                        }
                    }
                }
            }
            .foregroundStyle(TiltFuseColors.dailyInk)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .arcadeCard(18, fill: TiltFuseColors.iris, accent: TiltFuseColors.dailyInk)
            .onAppear {
                withAnimation(reduce ? nil : .spring(response: 0.48, dampingFraction: 0.68)) { revealed = true }
            }
        }
    }

    private func ribbon(_ badge: CareerBadge) -> some View {
        GlossyLabel(badge.name(language), asset: badge.glossyAsset, fallbackSymbol: badge.symbol, iconSize: 24)
            .font(.system(.subheadline, design: .rounded, weight: .heavy))
            .scaleEffect(revealed || reduce ? 1 : 0.78)
            .accessibilityLabel(CareerCopy.unlocked.text(language) + ", " + badge.name(language))
    }
}
