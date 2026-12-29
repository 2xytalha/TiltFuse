import SwiftUI

struct RoundRewards: View {
    @Environment(\.gameLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let manager: GameManager
    @State private var shown = false

    var body: some View {
        let progress = manager.collection.progress
        let best = manager.highScore
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(language(.roundReward))
                Spacer()
                GlossyLabel("+" + language.number(Int64(manager.roundStars)), icon: .star, iconSize: 18, spacing: 4)
                    .foregroundStyle(TiltFuseColors.rushOrange)
            }.font(.system(.headline, design: .rounded, weight: .heavy))
            if !manager.newRecord && best > 0 && best >= manager.score {
                let deficit = best - manager.score
                let required = deficit == Int64.max ? deficit : deficit + 1
                GlossyLabel(language(.nearBest, language.number(required)), icon: .trophy, iconSize: 16)
            }
            if let goal = nearestMission(progress) {
                let count = progress.progress(for: goal)
                HStack(spacing: 6) {
                    Text(goal.title(language))
                    Spacer(minLength: 2)
                    Text("\(language.number(Int64(count)))/\(language.number(Int64(goal.target)))").monospacedDigit()
                }
                ProgressView(value: shown ? Double(count) : 0, total: Double(goal.target))
                    .tint(TiltFuseColors.mint).accessibilityHidden(true)
            } else {
                GlossyLabel(language(.allMissionsDone), icon: .check, iconSize: 18)
            }
            if let next = nextReward(progress) {
                Text(next)
                    .font(.system(.caption, design: .rounded, weight: .semibold))
                    .foregroundStyle(TiltFuseColors.mutedInk)
            }
        }
        .font(.system(.subheadline, design: .rounded, weight: .bold))
        .fixedSize(horizontal: false, vertical: true)
        .padding(14).arcadeCard(19, fill: TiltFuseColors.mintWash, accent: TiltFuseColors.mint)
        .accessibilityElement(children: .combine)
        .onAppear { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.55)) { shown = true } }
    }

    private func nearestMission(_ progress: CollectionProgress) -> DailyMission? {
        var best: DailyMission?
        var ratio = -1.0
        for mission in progress.missions {
            let count = progress.progress(for: mission)
            let fraction = Double(count) / Double(mission.target)
            if count < mission.target && fraction > ratio {
                best = mission
                ratio = fraction
            }
        }
        return best
    }

    private func nextReward(_ progress: CollectionProgress) -> String? {
        var target: Cosmetic?
        var remaining = Int.max
        var streakTarget: Int?
        for item in Cosmetic.all where !progress.owns(item) {
            let gap: Int
            switch item.gate {
            case .earned(let cost): gap = cost - progress.stars
            case .price(let cost): gap = max(0, cost - progress.balance)
            case .streak(let days):
                streakTarget = min(streakTarget ?? days, days)
                continue
            case .event: continue
            }
            if gap < remaining { remaining = gap; target = item }
        }
        if let target {
            if remaining == 0 { return CollectionCopy.available.text(language) + " · " + target.name(language) }
            let hint = language(.toTheme, language.number(Int64(remaining)), target.name(language))
            if case .price = target.gate { return hint.replacingOccurrences(of: "★", with: "DC") }
            return hint
        }
        if let days = streakTarget, let item = Cosmetic.all.first(where: { $0.gate == .streak(days) }) {
            return item.name(language) + " · " + language(.loginStreak) + " \(progress.streak)/\(days)"
        }
        return nil
    }
}
