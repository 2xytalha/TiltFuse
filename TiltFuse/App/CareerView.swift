import SwiftUI

struct CareerButton: View {
    @Environment(\.gameLanguage) private var language
    @ObservedObject var store: CareerStore
    let open: () -> Void

    var body: some View {
        Button {
            ArcadeFeedback.click()
            open()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.title2.bold()).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(CareerCopy.career.text(language))
                        .font(.system(.caption, design: .rounded, weight: .semibold))
                    Text(language(.level, String(store.summary.level)))
                        .font(.system(.headline, design: .rounded, weight: .heavy))
                        .monospacedDigit()
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.footnote.bold()).accessibilityHidden(true)
            }
            .foregroundStyle(.white).multilineTextAlignment(.leading)
            .padding(.horizontal, 12).padding(.vertical, 9)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(TiltFuseColors.dailyMenu, in: RoundedRectangle(cornerRadius: 19))
            .overlay(RoundedRectangle(cornerRadius: 19).strokeBorder(.white, lineWidth: 2))
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 19))
        .accessibilityValue(store.summary.title.text(language))
    }
}

struct CareerView: View {
    @Environment(\.gameLanguage) private var language
    @ObservedObject var store: CareerStore
    let stats: () -> Void
    let cloud: () -> Void
    let close: () -> Void

    var body: some View {
        RushPage {
            VStack(spacing: 14) {
                HStack {
                    Text(CareerCopy.career.text(language))
                        .font(.system(.title, design: .rounded, weight: .black))
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button {
                        ArcadeFeedback.click()
                        close()
                    } label: {
                        Image(systemName: "house.fill").font(.headline)
                            .foregroundStyle(TiltFuseColors.rushBlue)
                            .frame(width: 46, height: 46).arcadeCard(16)
                    }
                    .buttonStyle(ArcadePressStyle(cornerRadius: 16))
                    .accessibilityLabel(language(.home))
                }
                profile
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { tools }
                    VStack(spacing: 8) { tools }
                }
                synchronization
                HStack {
                    Text(CareerCopy.achievements.text(language)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Text("\(store.summary.earned.count) / \(CareerBadge.allCases.count)").monospacedDigit()
                        .foregroundStyle(TiltFuseColors.dailyInk)
                }
                .font(.system(.title3, design: .rounded, weight: .black))
                Text(CareerCopy.xpHint.text(language))
                    .font(.system(.footnote, design: .rounded, weight: .semibold))
                    .foregroundStyle(TiltFuseColors.mutedInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                LazyVStack(spacing: 0) {
                    ForEach(CareerBadge.allCases) { badge in
                        if badge != .firstRush { Divider() }
                        badgeRow(badge)
                    }
                }
                .padding(.horizontal, 14)
                .arcadeCard(22)
                MenuAction(language(.home), symbol: "house.fill", primary: false, action: close)
            }
        }
    }

    @ViewBuilder
    private var tools: some View {
        MenuAction(LocalStatsCopy.title.text(language), symbol: "chart.bar.fill", primary: false, action: stats)
        MenuAction(CloudCopy.title.text(language), symbol: "icloud.fill", primary: false, action: cloud)
    }

    private var profile: some View {
        let summary = store.summary
        return VStack(alignment: .leading, spacing: 11) {
            HStack {
                Image(systemName: "medal.fill").font(.title).foregroundStyle(TiltFuseColors.gold)
                Text(summary.title.text(language))
                    .font(.system(.title2, design: .rounded, weight: .black))
                Spacer(minLength: 4)
                Text(language(.levelShort, String(summary.level)))
                    .font(.system(.headline, design: .rounded, weight: .heavy))
                    .monospacedDigit().fixedSize(horizontal: true, vertical: false)
            }
            ProgressView(value: summary.fraction).tint(TiltFuseColors.gold)
                .accessibilityHidden(true)
            Text(summary.level < 100
                 ? language.number(Int64(summary.xp)) + " / " + language.number(Int64(summary.nextXP)) + " XP"
                 : language.number(Int64(summary.xp)) + " XP")
                .font(.system(.subheadline, design: .rounded, weight: .bold)).monospacedDigit()
            TimelineView(.everyMinute) { context in
                HStack(spacing: 7) {
                    Label(CareerCopy.dailyStreak.text(language), systemImage: "flame.fill")
                    Spacer(minLength: 2)
                    Text(language(.streakDays, String(store.progress.dailyStreak(at: context.date))))
                }
                .font(.system(.footnote, design: .rounded, weight: .bold))
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(TiltFuseColors.dailyMenu, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.white, lineWidth: 2))
        .accessibilityElement(children: .combine)
    }

    private var synchronization: some View {
        HStack(spacing: 8) {
            switch store.sync {
            case .local: Label(CareerCopy.local.text(language), systemImage: "iphone")
            case .differentAccount: Label(CareerCopy.changed.text(language), systemImage: "person.fill")
            case .ready: Label(CareerCopy.synced.text(language), systemImage: "checkmark.circle.fill")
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

    private func badgeRow(_ badge: CareerBadge) -> some View {
        let points = store.summary.basisPoints(badge)
        let earned = points == 10_000
        let accent = earned ? TiltFuseColors.rushOrange : TiltFuseColors.rushBlue
        return HStack(spacing: 11) {
            Image(systemName: badge.symbol)
                .font(.system(size: 19, weight: .heavy))
                .foregroundStyle(accent)
                .frame(width: 43, height: 43)
                .background(earned ? TiltFuseColors.cream : TiltFuseColors.sky, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(badge.name(language))
                        .font(.system(.headline, design: .rounded, weight: .heavy))
                    Spacer(minLength: 2)
                    if earned {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(TiltFuseColors.mint)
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
        Label(badge.name(language), systemImage: badge.symbol)
            .font(.system(.subheadline, design: .rounded, weight: .heavy))
            .scaleEffect(revealed || reduce ? 1 : 0.78)
            .accessibilityLabel(CareerCopy.unlocked.text(language) + ", " + badge.name(language))
    }
}
