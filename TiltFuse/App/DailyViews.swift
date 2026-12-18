import SwiftUI

struct DailyPauseDetails: View {
    let round: DailyRound

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(round.challenge.dateLabel + " UTC", systemImage: "calendar")
                Spacer(minLength: 4)
                Text("\(round.drops) / \(DailyRound.limit) blok").monospacedDigit()
            }
            .font(.system(.subheadline, design: .rounded, weight: .heavy))
            .foregroundStyle(TiltFuseColors.dailyInk)
            Text("Herkese aynı dört renk ve aynı blok sırası. Çizgiyi aşan blokları 3 saniyede kurtar. Son bloktan sonra 3 saniyen daha var.")
                .font(.system(.footnote, design: .rounded, weight: .semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .arcadeCard(20, fill: TiltFuseColors.iris, accent: TiltFuseColors.dailyInk)
    }
}

struct DailyResultsView: View {
    let result: DailyResult
    let highScore: Int64
    let newRecord: Bool
    let restart: () -> Void
    let home: () -> Void

    var body: some View {
        let complete = result.outcome == .complete
        RushPage {
            VStack(spacing: 13) {
                RushHeader(title: complete ? "100 blok tamam!" : "Tahta taştı",
                           symbol: complete ? "flag.checkered" : "exclamationmark.triangle.fill",
                           accent: complete ? TiltFuseColors.dailyInk : TiltFuseColors.pink)
                DailyScoreCard(result: result)
                HStack(spacing: 8) {
                    Image(systemName: "trophy.fill").foregroundStyle(TiltFuseColors.rushOrange)
                    Text(newRecord ? "Yeni günlük rekor!" : "Günün rekoru")
                    Spacer(minLength: 4)
                    Text(highScore.formatted()).monospacedDigit()
                }
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .padding(14)
                .arcadeCard(18, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
                .accessibilityElement(children: .combine)

                TimelineView(.everyMinute) { context in
                    let sameDay = DailyChallenge(date: context.date) == result.challenge
                    MenuAction(sameDay ? "Tekrar Dene" : "Bugünün Oyununa Başla",
                               symbol: sameDay ? "arrow.clockwise" : "calendar", action: restart)
                }
                DailyShareButton(result: result)
                MenuAction("Ana Menü", symbol: "house.fill", primary: false, action: home)
            }
        }
    }
}

private struct DailyScoreCard: View {
    let result: DailyResult

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Label("Daily Seed", systemImage: "calendar")
                    .font(.system(.headline, design: .rounded, weight: .heavy))
                Spacer(minLength: 4)
                Text(result.challenge.dateLabel + " UTC")
                    .font(.system(.caption, design: .rounded, weight: .bold))
                    .monospacedDigit()
            }
            .lineLimit(1).minimumScaleFactor(0.74)
            VStack(spacing: 1) {
                Text("PUAN")
                    .font(.system(.caption, design: .rounded, weight: .heavy))
                    .tracking(1.2)
                Text(result.score.formatted())
                    .font(.system(size: 48, weight: .black, design: .rounded))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.45)
            }
            HStack(spacing: 8) {
                metric("Blok", value: "\(result.drops) / \(DailyRound.limit)")
                Rectangle().fill(.white.opacity(0.45)).frame(width: 1, height: 34)
                metric("En iyi kombo", value: "×\(result.bestCombo)")
            }
            .padding(.vertical, 11)
            .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
            Text("Kural v\(DailyChallenge.rulesVersion)")
                .font(.system(.caption2, design: .rounded, weight: .bold))
        }
        .padding(17)
        .frame(maxWidth: .infinity)
        .foregroundStyle(.white)
        .background(TiltFuseColors.dailyRamp, in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(.white, lineWidth: 2))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(result.summary))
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
    let result: DailyResult

    var body: some View {
        VStack(spacing: 15) {
            Image("DropRushWordmark")
                .resizable().scaledToFit()
                .frame(width: 168, height: 112)
            DailyScoreCard(result: result)
            Label(result.outcome == .complete ? "Tamamlandı" : "Tahta taştı",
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
    let result: DailyResult
    @State private var rendered: Image?

    var body: some View {
        Group {
            if let rendered {
                ShareLink(item: rendered, preview: SharePreview("Drop Rush · Daily Seed", image: rendered)) {
                    shareLabel
                }
            } else {
                ShareLink(item: result.summary) { shareLabel }
            }
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 18))
        .simultaneousGesture(TapGesture().onEnded { ArcadeFeedback.click() })
        .onAppear {
            guard rendered == nil else { return }
            let renderer = ImageRenderer(content: DailyPoster(result: result))
            renderer.scale = 3
            if let image = renderer.uiImage { rendered = Image(uiImage: image) }
        }
    }

    private var shareLabel: some View {
        Label("Skoru Paylaş", systemImage: "square.and.arrow.up")
            .font(.system(.headline, design: .rounded, weight: .heavy))
            .foregroundStyle(TiltFuseColors.dailyInk)
            .padding(.horizontal, 12).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 52)
            .arcadeCard(18, fill: TiltFuseColors.iris, accent: TiltFuseColors.dailyInk)
    }
}
