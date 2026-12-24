import SwiftUI

/// A compact shortcut, independent from the three permanent game cards.
struct WeeklyEntryButton: View {
    @Environment(\.gameLanguage) private var language
    var badge = false
    var isNew = false
    let open: () -> Void

    var body: some View {
        TimelineView(.everyMinute) { context in
            let event = WeeklyChallenge(date: context.date).event
            Button {
                ArcadeFeedback.click()
                open()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: event.symbol).font(.title3.bold())
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        ViewThatFits(in: .horizontal) {
                            Text(WeeklyCopy.title.text(language)).fixedSize()
                            Text(WeeklyCopy.short.text(language))
                        }
                        .font(.system(.caption, design: .rounded, weight: .semibold))
                        ViewThatFits(in: .horizontal) {
                            Text(event.title(in: language)).fixedSize()
                            Text(event.compactTitle(in: language))
                        }
                        .font(.system(.subheadline, design: .rounded, weight: .heavy))
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(TiltFuseColors.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(TiltFuseColors.goldRamp, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                .arcadeGloss(cornerRadius: 19)
            }
            .buttonStyle(ArcadePressStyle(cornerRadius: 19))
            .menuBadgeDot(badge && !isNew, label: language(.newBadge))
            .menuNewPill(isNew, label: language(.newBadge))
            .accessibilityLabel(WeeklyCopy.title.text(language))
            .accessibilityValue(event.title(in: language))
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
            RushPage(backTitle: language(.home), onBack: close) {
                VStack(spacing: 14) {
                    RushHeader(title: event.title(in: language), symbol: event.symbol,
                               accent: TiltFuseColors.rushOrange, subtitle: WeeklyCopy.title.text(language))
                    VStack(spacing: 12) {
                        WeeklyCountdown(challenge: challenge)
                        if !challenge.ranked {
                            Text(WeeklyCopy.preview.text(language))
                                .font(.system(.footnote, design: .rounded, weight: .bold))
                        }
                        Text(event.rules(in: language))
                            .font(.system(.headline, design: .rounded, weight: .bold))
                        Text(WeeklyCopy.conditions.text(language))
                            .font(.system(.subheadline, design: .rounded, weight: .medium))
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .background(TiltFuseColors.dailyMenu, in: RoundedRectangle(cornerRadius: 24))
                    .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.white, lineWidth: 2))
                    reward(for: challenge)
                    MenuAction(WeeklyCopy.play.text(language), symbol: "play.fill") {
                        if challenge.isCurrent(at: .now) { start() }
                    }
                    MenuAction(language(.leaderboards), symbol: "trophy.fill", primary: false, action: rankings)
                        .disabled(!challenge.ranked)
                }
            }
        }
    }

    private func reward(for challenge: WeeklyChallenge) -> some View {
        let item = Cosmetic.weekly(challenge.event.rawValue)
        let owned = collection.progress.owns(item)
        let best = ModeRecord(.weekly, week: challenge).best()
        let target = challenge.event.target
        let claimed = collection.progress.weeklyTier(for: challenge)
        let repeatGold = collection.progress.weeklyGoldIsRepeat(for: challenge)
        return VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                CosmeticPreview(item: item, theme: collection.theme)
                    .frame(width: 94, height: 86)
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text((owned ? WeeklyCopy.unlocked : .reward).text(language))
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .foregroundStyle(owned ? TiltFuseColors.mint : TiltFuseColors.rushOrange)
                    Label(item.name(language), systemImage: owned ? "checkmark.circle.fill" : item.category.symbol)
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
        .padding(16)
        .arcadeCard(22, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
    }

    private func tierRow(_ tier: WeeklyTier, challenge: WeeklyChallenge,
                         claimed: WeeklyTier?, repeatGold: Bool) -> some View {
        let earned = (claimed?.rawValue ?? 0) >= tier.rawValue
        let accent = earned ? TiltFuseColors.mint : TiltFuseColors.rushOrange
        let target = tier.target(for: challenge.event)
        let item = Cosmetic.weekly(challenge.event.rawValue)
        return HStack(spacing: 9) {
            Image(systemName: earned ? "checkmark.circle.fill" : tier.symbol)
                .font(.headline)
                .foregroundStyle(accent).frame(width: 24)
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
                Label(tier == .bronze ? "+1" : tier == .silver ? "+2" : "+5",
                      systemImage: "star.fill")
                    .foregroundStyle(TiltFuseColors.rushOrange)
            }
        }
        .font(.system(.subheadline, design: .rounded, weight: .bold))
        .foregroundStyle(TiltFuseColors.ink)
        .padding(8)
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
            VStack(spacing: 3) {
                Text(WeeklyCopy.countdown.text(language))
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                Label(prefix + clock, systemImage: "timer")
                    .font(.system(.title2, design: .rounded, weight: .black))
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
            Label(event.title(in: language), systemImage: event.symbol)
                .font(.system(.headline, design: .rounded, weight: .heavy))
                .foregroundStyle(TiltFuseColors.dailyInk)
            if !challenge.isCurrent(at: now) {
                Text(WeeklyCopy.ended.text(language))
            } else if let reached {
                Label(reached.copy.text(language), systemImage: reached.symbol)
                    .foregroundStyle(TiltFuseColors.mint)
            } else {
                Text(WeeklyTier.bronze.copy.text(language) + " · " +
                     language.number(WeeklyTier.bronze.target(for: event)))
                    .monospacedDigit()
                ProgressView(value: Double(max(0, score)), total: Double(WeeklyTier.bronze.target(for: event)))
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
