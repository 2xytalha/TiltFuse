import SwiftUI

/// A compact shortcut, independent from the three permanent game cards.
struct WeeklyEntryButton: View {
    @Environment(\.gameLanguage) private var language
    var badge = false
    var isNew = false
    let open: () -> Void

    var body: some View {
        TimelineView(.everyMinute) { context in
            let challenge = WeeklyChallenge(date: context.date)
            DashboardShortcut(title: WeeklyCopy.short.text(language), subtitle: challenge.title(in: language),
                              symbol: "trophy.fill", ramp: TiltFuseColors.goldRamp,
                              badge: badge, isNew: isNew, action: open)
                .accessibilityLabel(WeeklyCopy.title.text(language))
                .accessibilityValue(challenge.title(in: language))
        }
    }
}

@MainActor
struct WeeklyView: View {
    @Environment(\.gameLanguage) private var language
    @ObservedObject var collection: CollectionStore
    let start: () -> Void
    let rankings: () -> Void
    let close: () -> Void

    var body: some View {
        // UTC rollover coincides with a minute boundary. Only the small
        // countdown below refreshes every second while the detail page is open.
        TimelineView(.everyMinute) { context in
            let challenge = WeeklyChallenge(date: context.date)
            let event = challenge.event
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    GlossyArtImage(asset: event.glossyAsset, size: 46, fallbackSymbol: event.symbol)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(WeeklyCopy.title.text(language))
                            .font(.system(.caption, design: .rounded, weight: .bold))
                            .foregroundStyle(TiltFuseColors.dailyInk)
                        Text(challenge.title(in: language))
                            .font(.system(.title2, design: .rounded, weight: .black))
                            .lineLimit(2).minimumScaleFactor(0.75)
                            .accessibilityAddTraits(.isHeader)
                    }
                    Spacer(minLength: 0)
                    Button {
                        ArcadeFeedback.click()
                        close()
                    } label: {
                        GlossyArtImage(.close, size: 24)
                            .frame(width: 44, height: 44)
                            .arcadeCard(15, fill: .white, accent: TiltFuseColors.rim)
                    }
                    .buttonStyle(ArcadePressStyle(cornerRadius: 15))
                    .accessibilityLabel(language(.close))
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(TiltFuseColors.sky)
                .layoutPriority(1)
                ViewThatFits(in: .vertical) {
                    eventDetails(challenge)
                        .fixedSize(horizontal: false, vertical: true)
                    ScrollView { eventDetails(challenge) }
                        .scrollBounceBehavior(.basedOnSize)
                }
                VStack(spacing: 8) {
                    MenuAction(WeeklyCopy.play.text(language), symbol: "play.fill") {
                        if challenge.isCurrent(at: .now) { start() }
                    }
                    MenuAction(language(.leaderboards), symbol: "trophy.fill", primary: false, action: rankings)
                        .disabled(!challenge.ranked)
                }
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 15)
                .background(TiltFuseColors.cream)
                .layoutPriority(1)
            }
            .foregroundStyle(TiltFuseColors.ink)
            .background(TiltFuseColors.sky)
        }
    }

    private func eventDetails(_ challenge: WeeklyChallenge) -> some View {
        return VStack(spacing: 10) {
            VStack(spacing: 5) {
                WeeklyCountdown(challenge: challenge)
                if !challenge.ranked {
                    Text(challenge.remix == nil ? WeeklyCopy.preview.text(language) :
                         language.localizedArcade("Remix • Unranked", "Remix • Sıralamasız", "Remix • Sin clasificación", "Remix • Ohne Rangliste", "Remix • Hors classement", "リミックス・ランキング対象外", "Remix • Sem classificação"))
                        .font(.system(.footnote, design: .rounded, weight: .bold))
                }
                Text(challenge.rules(in: language))
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                Text(WeeklyCopy.conditions.text(language))
                    .font(.system(.caption, design: .rounded, weight: .medium))
            }
            .fixedSize(horizontal: false, vertical: true)
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 11).padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(TiltFuseColors.dailyMenu, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white, lineWidth: 2))
            reward(for: challenge)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
    }

    private func reward(for challenge: WeeklyChallenge) -> some View {
        let item = Cosmetic.weekly(challenge.event.rawValue)
        let owned = collection.progress.owns(item)
        let best: Int64
        let claimed: WeeklyTier?
        #if UNSIGNED_PREVIEW
        if let tier = collection.previewTier {
            claimed = WeeklyTier(rawValue: tier)
            best = claimed?.target(for: challenge) ?? 0
        } else {
            claimed = collection.progress.weeklyTier(for: challenge)
            best = ModeRecord(.weekly, week: challenge).best()
        }
        #else
        claimed = collection.progress.weeklyTier(for: challenge)
        best = ModeRecord(.weekly, week: challenge).best()
        #endif
        let target = challenge.target
        let repeatGold = collection.progress.weeklyGoldIsRepeat(for: challenge)
        return VStack(spacing: 7) {
            HStack(alignment: .center, spacing: 12) {
                CosmeticPreview(item: item, theme: collection.theme)
                    .frame(width: 74, height: 60)
                    .allowsHitTesting(false)
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text((owned ? WeeklyCopy.unlocked : .reward).text(language))
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .foregroundStyle(owned ? TiltFuseColors.mint : TiltFuseColors.rushOrange)
                    GlossyLabel(item.name(language),
                                asset: owned ? GlossyIcon.check.assetName : item.category.glossyAsset,
                                fallbackSymbol: owned ? "checkmark.circle.fill" : item.category.symbol,
                                iconSize: 22)
                        .font(.system(.title3, design: .rounded, weight: .heavy))
                        .foregroundStyle(TiltFuseColors.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
            Divider()
            Text(WeeklyCopy.tiers.text(language))
                .font(.system(.headline, design: .rounded, weight: .heavy))
                .foregroundStyle(TiltFuseColors.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(WeeklyTier.allCases, id: \.rawValue) { tier in
                tierRow(tier, challenge: challenge, claimed: claimed, repeatGold: repeatGold)
            }
            ProgressView(value: Double(min(target, max(0, best))), total: Double(target))
                .tint(claimed == .gold ? TiltFuseColors.mint : TiltFuseColors.rushOrange)
                .accessibilityHidden(true)
            scoreRow(language(.weeklyBest), value: best)
        }
        .padding(11)
        .arcadeCard(22, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
    }

    private func tierRow(_ tier: WeeklyTier, challenge: WeeklyChallenge,
                         claimed: WeeklyTier?, repeatGold: Bool) -> some View {
        let earned = (claimed?.rawValue ?? 0) >= tier.rawValue
        let target = tier.target(for: challenge)
        let item = Cosmetic.weekly(challenge.event.rawValue)
        return HStack(spacing: 9) {
            GlossyArtImage(asset: tier.cupAsset, size: 28, fallbackSymbol: tier.symbol)
                .overlay(alignment: .bottomTrailing) {
                    if earned { GlossyArtImage(.check, size: 14).offset(x: 3, y: 2) }
                }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(tier.copy.text(language))
                    .font(.system(.headline, design: .rounded, weight: .heavy))
                Text(language.number(target))
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                    .foregroundStyle(TiltFuseColors.mutedInk).monospacedDigit()
            }
            Spacer(minLength: 4)
            if tier == .gold && !repeatGold {
                Text(item.name(language))
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                GlossyLabel(tier == .bronze ? "+1" : tier == .silver ? "+2" : "+5",
                            icon: .star, iconSize: 16, spacing: 4)
                    .foregroundStyle(TiltFuseColors.rushOrange)
            }
        }
        .font(.system(.subheadline, design: .rounded, weight: .bold))
        .foregroundStyle(TiltFuseColors.ink)
        .padding(.horizontal, 8).padding(.vertical, 5)
        .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
        .accessibilityValue(earned ? WeeklyCopy.earned.text(language) : language.number(target))
    }

    private func scoreRow(_ label: String, value: Int64) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(TiltFuseColors.mutedInk)
            Spacer(minLength: 4)
            Text(language.number(value))
                .font(.system(.headline, design: .rounded, weight: .heavy))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(TiltFuseColors.ink)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct WeeklyCountdown: View {
    @Environment(\.gameLanguage) private var language
    let challenge: WeeklyChallenge

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let seconds = challenge.secondsRemaining(at: context.date)
            let days = seconds / 86_400
            let clock = String(format: "%02d:%02d:%02d", seconds / 3_600 % 24, seconds / 60 % 60, seconds % 60)
            let prefix = days > 0 ? String(days) + WeeklyCopy.days.text(language) + " " : ""
            HStack(spacing: 7) {
                Text(WeeklyCopy.countdown.text(language))
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                GlossyLabel(prefix + clock, icon: .clock, iconSize: 18, spacing: 6)
                    .font(.system(.headline, design: .rounded, weight: .black))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// The result refers to the occurrence captured at round start, including
/// when a paused game has been resumed in the following UTC week.
struct WeeklyResultView: View {
    @Environment(\.gameLanguage) private var language
    let challenge: WeeklyChallenge
    let score: Int64

    var body: some View {
        let event = challenge.event
        let now = Date.now
        let reached = challenge.tier(score: score, at: now)
        VStack(spacing: 6) {
            GlossyLabel(challenge.title(in: language), asset: event.glossyAsset,
                        fallbackSymbol: event.symbol, iconSize: 22)
                .font(.system(.headline, design: .rounded, weight: .heavy))
                .foregroundStyle(TiltFuseColors.dailyInk)
            if !challenge.isCurrent(at: now) {
                Text(WeeklyCopy.ended.text(language))
            } else if let reached {
                GlossyLabel(reached.copy.text(language), asset: reached.cupAsset, iconSize: 18)
                    .foregroundStyle(TiltFuseColors.mint)
            } else {
                Text(WeeklyTier.bronze.copy.text(language) + " · " +
                     language.number(WeeklyTier.bronze.target(for: challenge)))
                    .monospacedDigit()
                ProgressView(value: Double(max(0, score)), total: Double(WeeklyTier.bronze.target(for: challenge)))
                    .tint(TiltFuseColors.dailyInk)
                    .accessibilityHidden(true)
            }
        }
        .font(.system(.subheadline, design: .rounded, weight: .semibold))
        .multilineTextAlignment(.center)
        .padding(12)
        .frame(maxWidth: .infinity)
        .arcadeCard(18, fill: TiltFuseColors.iris, accent: TiltFuseColors.dailyInk)
        .accessibilityElement(children: .combine)
    }
}
