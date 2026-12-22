import SwiftUI

struct RoundRewards: View {
    @Environment(\.gameLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let manager: GameManager
    @State private var shown = false

    var body: some View {
        let progress = manager.collection.progress
        let remaining = manager.highScore - manager.score
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(language(.roundReward))
                Spacer()
                Label("+\(manager.roundStars)", systemImage: "star.fill")
                    .foregroundStyle(TiltFuseColors.rushOrange)
            }.font(.system(.headline, design: .rounded, weight: .heavy))
            if manager.highScore > 0 && remaining >= 0 && remaining <= manager.highScore / 5 {
                Label(language(.nearBest, language.number(remaining + 1)), systemImage: "flag.fill")
            } else if let goal = progress.missions.first(where: { progress.progress(for: $0) < $0.target }) {
                let count = progress.progress(for: goal)
                HStack {
                    Text(language(goal.metric.title))
                    Spacer()
                    Text("\(count)/\(goal.target)").monospacedDigit()
                }
                ProgressView(value: shown ? Double(count) : 0, total: Double(goal.target))
                    .tint(TiltFuseColors.mint).accessibilityHidden(true)
            } else {
                Label(language(.allMissionsDone), systemImage: "checkmark.seal.fill")
            }
            if let next = BlockTheme.allCases.first(where: { ($0.starsRequired ?? 0) > progress.stars }),
               let cost = next.starsRequired {
                Text(language(.toTheme, String(cost - progress.stars), language(next.title)))
                    .foregroundStyle(TiltFuseColors.mutedInk)
            }
        }
        .font(.system(.subheadline, design: .rounded, weight: .bold))
        .padding(14).arcadeCard(19, fill: TiltFuseColors.mintWash, accent: TiltFuseColors.mint)
        .accessibilityElement(children: .combine)
        .onAppear { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.55)) { shown = true } }
    }
}
