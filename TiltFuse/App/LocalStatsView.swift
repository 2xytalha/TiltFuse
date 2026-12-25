import SwiftUI

@MainActor
struct LocalStatsView: View {
    @Environment(\.gameLanguage) private var language
    @ObservedObject private var store = LocalStatsStore.shared
    let hubTabs: ProgressHubTabs
    let close: () -> Void

    init(hubTabs: ProgressHubTabs, close: @escaping () -> Void) {
        self.hubTabs = hubTabs
        self.close = close
    }

    private var stats: LocalStats { store.summary }

    var body: some View {
        RushPage(backTitle: language(.back), onBack: close) {
            VStack(spacing: 14) {
                RushHeader(title: LocalStatsCopy.title.text(language), symbol: "chart.bar.fill",
                           accent: TiltFuseColors.rushBlue)
                hubTabs
                VStack(spacing: 10) {
                    metric(.rounds, number(stats.rounds))
                    metric(.average, stats.rounds == 0 ? "—" : GameManager.timeText(stats.averageSeconds))
                    metric(.replay, number(stats.replays))
                    metric(.tutorial, (stats.completedTutorial ? LocalStatsCopy.finished : .unrecorded).text(language))
                }
                .padding(16)
                .arcadeCard(20, fill: TiltFuseColors.sky, accent: TiltFuseColors.rushBlue)
                modes
                losses
                visits
            }
        }
        .onAppear { store.visit() }
    }

    private func number(_ value: Int) -> String {
        language.number(Int64(value))
    }

    private func metric(_ label: LocalStatsCopy, _ value: String) -> some View {
        row(label.text(language), value: value)
    }

    private func row(_ label: String, value: String, color: Color = TiltFuseColors.ink) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label)
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(TiltFuseColors.mutedInk)
            Spacer(minLength: 0)
            Text(value).multilineTextAlignment(.trailing)
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .monospacedDigit().foregroundStyle(color)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private func title(_ key: LocalStatsCopy) -> some View {
        Text(key.text(language))
            .font(.system(.headline, design: .rounded, weight: .heavy))
            .foregroundStyle(TiltFuseColors.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }

    private var modes: some View {
        VStack(alignment: .leading, spacing: 10) {
            title(.byMode)
            ForEach([GameMode.endless, .blitz, .daily, .weekly], id: \.self) { mode in
                let count = stats.roundsByMode[mode, default: 0]
                let name = mode == .weekly ? WeeklyCopy.title.text(language) : language(mode.title)
                VStack(spacing: 4) {
                    row(name, value: number(count))
                    ProgressView(value: Double(count), total: Double(max(1, stats.rounds)))
                        .tint(TiltFuseColors.rushBlue)
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(16)
        .arcadeCard(20)
    }

    private var losses: some View {
        let levels = stats.lossesByLevel.keys.sorted()
        return VStack(alignment: .leading, spacing: 8) {
            if levels.isEmpty {
                title(.losses)
                Text(LocalStatsCopy.noLosses.text(language))
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .foregroundStyle(TiltFuseColors.mutedInk)
            } else {
                DisclosureGroup {
                    ForEach(levels, id: \.self) { level in
                        row(language(.level, number(level)), value: number(stats.lossesByLevel[level, default: 0]))
                    }
                } label: { title(.losses) }
                .tint(TiltFuseColors.rushBlue)
            }
        }
        .padding(16)
        .arcadeCard(20, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
    }

    private var visits: some View {
        VStack(alignment: .leading, spacing: 9) {
            title(.visits)
            ForEach(LocalStats.checkpoints, id: \.self) { day in
                let visit = stats.status(day: day)
                let label: LocalStatsCopy = switch visit {
                case .visited: .visited
                case .missed: .missed
                case .pending: .pending
                }
                let dayName = LocalStatsCopy.day.text(language).replacingOccurrences(of: "%d", with: number(day))
                row(dayName, value: label.text(language),
                    color: visit == .visited ? TiltFuseColors.mint : TiltFuseColors.mutedInk)
            }
        }
        .padding(16)
        .arcadeCard(20)
    }
}
