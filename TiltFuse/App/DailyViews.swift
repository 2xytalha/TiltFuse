import SwiftUI

struct DailyPauseDetails: View {
    @Environment(\.gameLanguage) private var language
    let round: DailyRound

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(round.challenge.dateLabel(in: language) + " UTC", systemImage: "calendar")
                Spacer(minLength: 4)
                Text(language(.blocks) + " \(round.drops) / \(DailyRound.limit)").monospacedDigit()
            }
            .font(.system(.subheadline, design: .rounded, weight: .heavy))
            .lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(TiltFuseColors.dailyInk)
            Text(language(.dailyRules))
                .font(.system(.footnote, design: .rounded, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .arcadeCard(20, fill: TiltFuseColors.iris, accent: TiltFuseColors.dailyInk)
    }
}

struct DailyResultsView: View {
    let manager: GameManager
    @Environment(\.gameLanguage) private var language
    let result: DailyResult
    let highScore: Int64
    let newRecord: Bool
    let restart: () -> Void
    let home: () -> Void

    var body: some View {
        let complete = result.outcome == .complete
        RushPage {
            VStack(spacing: 13) {
                RushHeader(title: complete ? language(.allBlocks) : language(.boardFull),
                           symbol: complete ? "flag.checkered" : "exclamationmark.triangle.fill",
                           accent: complete ? TiltFuseColors.dailyInk : TiltFuseColors.pink)
                DailyScoreCard(result: result)
                if newRecord { RecordCelebration(title: language(.newDaily)) }
                HStack(spacing: 8) {
                    Image(systemName: "trophy.fill").foregroundStyle(TiltFuseColors.rushOrange)
                    Text(language(.dailyBest))
                    Spacer(minLength: 4)
                    Text(language.number(highScore)).monospacedDigit()
                }
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .padding(14)
                .arcadeCard(18, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
                .accessibilityElement(children: .combine)

                RoundRewards(manager: manager)
                TimelineView(.everyMinute) { context in
                    let sameDay = DailyChallenge(date: context.date) == result.challenge
                    MenuAction(sameDay ? language(.retry) : language(.playToday),
                               symbol: sameDay ? "arrow.clockwise" : "calendar", action: restart)
                }
                DailyShareButton(result: result)
                MenuAction(language(.home), symbol: "house.fill", primary: false, action: home)
            }
        }
    }
}

private struct DailyScoreCard: View {
    @Environment(\.gameLanguage) private var language
    let result: DailyResult

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Label(language(.daily), systemImage: "calendar")
                    .font(.system(.headline, design: .rounded, weight: .heavy))
                Spacer(minLength: 4)
                Text(result.challenge.dateLabel(in: language) + " UTC")
                    .font(.system(.caption, design: .rounded, weight: .bold))
                    .monospacedDigit()
            }
            .lineLimit(1).minimumScaleFactor(0.74)
            VStack(spacing: 1) {
                Text(language.caps(.score))
                    .font(.system(.caption, design: .rounded, weight: .heavy))
                    .tracking(1.2)
                Text(language.number(result.score))
                    .font(.system(size: 48, weight: .black, design: .rounded))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.45)
            }
            HStack(spacing: 8) {
                metric(language(.blocks), value: "\(result.drops) / \(DailyRound.limit)")
                Rectangle().fill(.white.opacity(0.45)).frame(width: 1, height: 34)
                metric(language(.bestCombo), value: "×\(result.bestCombo)")
            }
            .padding(.vertical, 11)
            .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
            Text(language(.rules, String(DailyChallenge.rulesVersion)))
                .font(.system(.caption2, design: .rounded, weight: .bold))
        }
        .padding(17)
        .frame(maxWidth: .infinity)
        .foregroundStyle(.white)
        .background(TiltFuseColors.dailyRamp, in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(.white, lineWidth: 2))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(result.summary(in: language)))
    }

    private func metric(_ title: String, value: String) -> some View {
        VStack(spacing: 3) {
            Text(title).font(.system(.caption, design: .rounded, weight: .bold))
            Text(value)
                .font(.system(.title3, design: .rounded, weight: .black))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}

/// A standalone 1080 × 1350 share composition, never a screenshot of the game.
private struct DailyPoster: View {
    @Environment(\.gameLanguage) private var language
    let result: DailyResult

    var body: some View {
        VStack(spacing: 15) {
            Image("DropRushWordmark")
                .resizable().scaledToFit()
                .frame(width: 168, height: 112)
            DailyScoreCard(result: result)
            Label(result.outcome == .complete ? language(.complete) : language(.boardFull),
                  systemImage: result.outcome == .complete ? "flag.checkered" : "exclamationmark.triangle.fill")
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(TiltFuseColors.ink)
        }
        .padding(.horizontal, 20)
        .frame(width: 360, height: 450)
        .background(TiltFuseColors.canvas)
        .environment(\.colorScheme, .light)
        .environment(\.dynamicTypeSize, .medium)
    }
}

private struct DailyShareButton: View {
    @Environment(\.gameLanguage) private var language
    let result: DailyResult
    @State private var rendered: Image?

    var body: some View {
        Group {
            if let rendered {
                ShareLink(item: rendered, preview: SharePreview(Text("Drop Rush · " + language(.daily)), image: rendered)) {
                    shareLabel
                }
            } else {
                ShareLink(item: result.summary(in: language)) { shareLabel }
            }
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 18))
        .simultaneousGesture(TapGesture().onEnded { ArcadeFeedback.click() })
        .onChange(of: language, initial: true) { _, selected in
            rendered = nil
            let poster = DailyPoster(result: result)
                .environment(\.gameLanguage, selected)
                .environment(\.locale, selected.locale)
            let renderer = ImageRenderer(content: poster)
            renderer.scale = 3
            if let image = renderer.uiImage { rendered = Image(uiImage: image) }
        }
    }

    private var shareLabel: some View {
        Label(language(.share), systemImage: "square.and.arrow.up")
            .font(.system(.headline, design: .rounded, weight: .heavy))
            .foregroundStyle(TiltFuseColors.dailyInk)
            .padding(.horizontal, 12).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 52)
            .arcadeCard(18, fill: TiltFuseColors.iris, accent: TiltFuseColors.dailyInk)
    }
}
