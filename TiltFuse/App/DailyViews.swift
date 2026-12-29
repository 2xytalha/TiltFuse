import SwiftUI

struct DailyPauseDetails: View {
    @Environment(\.gameLanguage) private var language
    let round: DailyRound

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                GlossyLabel(round.challenge.dateLabel(in: language) + " UTC", icon: .daily, iconSize: 18)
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
    @State private var showingScores = false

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
                    GlossyArtImage(.trophy, size: 22)
                        .accessibilityHidden(true)
                    Text(language(.dailyBest))
                    Spacer(minLength: 4)
                    Text(language.number(highScore)).monospacedDigit()
                }
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .padding(14)
                .arcadeCard(18, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
                .accessibilityElement(children: .combine)

                TimelineView(.everyMinute) { context in
                    let sameDay = DailyChallenge(date: context.date) == result.challenge
                    MenuAction(sameDay ? language(.retry) : language(.playToday),
                               symbol: sameDay ? "arrow.clockwise" : "calendar", action: restart)
                }
                FirstVisitGuide(lesson: .stars)
                CareerRewards(store: manager.career)
                RoundRewards(manager: manager)
                dailyActions
                MenuAction(language(.home), symbol: "house.fill", primary: false, action: home)
            }
        }
        .sheet(isPresented: $showingScores) {
            LeaderboardView(service: manager.gameCenter, mode: .daily, scope: .friends, presented: true) {
                showingScores = false
            }
            .foregroundStyle(TiltFuseColors.ink)
        }
    }

    private var dailyActions: some View {
        TimelineView(.everyMinute) { context in
            let streak = manager.career.progress.dailyStreak(at: context.date)
            VStack(spacing: 9) {
                HStack {
                    GlossyLabel(CareerCopy.dailyStreak.text(language), icon: .flame, iconSize: 18)
                    Spacer(minLength: 4)
                    Text(language.streakLength(streak))
                }
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .foregroundStyle(TiltFuseColors.dailyInk)
                HStack(spacing: 8) {
                    MenuAction(language(.friends), symbol: "person.2.fill", primary: false) {
                        showingScores = true
                    }
                    DailyShareButton(result: result, streak: streak)
                }
                if result.challenge == DailyChallenge(date: context.date) {
                    invite
                }
            }
        }
    }

    private var invite: some View {
        let link = DailyInvite.link(for: result.challenge)
        let invitation = CareerCopy.invite.text(language) + "\n" + result.summary(in: language) + "\n" + link.absoluteString
        return ShareLink(item: invitation) {
            Label(CareerCopy.challenge.text(language), systemImage: "paperplane.fill")
                .font(.system(.headline, design: .rounded, weight: .heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, 12).padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(TiltFuseColors.dailyMenu, in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 18))
    }
}

private struct DailyScoreCard: View {
    @Environment(\.gameLanguage) private var language
    let result: DailyResult

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                GlossyLabel(language(.daily), icon: .daily, iconSize: 20)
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
    let streak: Int

    var body: some View {
        VStack(spacing: 11) {
            HStack(spacing: 10) {
                RushBlockFace(tint: TiltFuseColors.mint)
                    .frame(width: 28, height: 28).rotationEffect(.degrees(-14))
                Image("DropRushWordmark")
                    .resizable().scaledToFit()
                    .frame(width: 158, height: 96)
                RushBlockFace(tint: TiltFuseColors.gold)
                    .frame(width: 28, height: 28).rotationEffect(.degrees(14))
            }
            DailyScoreCard(result: result)
            GlossyLabel(result.outcome == .complete ? language(.complete) : language(.boardFull),
                        symbol: result.outcome == .complete ? "flag.checkered" : "exclamationmark.triangle.fill",
                        iconSize: 20)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(TiltFuseColors.ink)
            if streak > 0 {
                GlossyLabel(CareerCopy.dailyStreak.text(language) + " · " + language.streakLength(streak),
                            icon: .flame, iconSize: 16)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(TiltFuseColors.dailyInk)
                    .lineLimit(1).minimumScaleFactor(0.68)
            }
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
    let streak: Int
    @State private var rendered: Image?

    private struct RenderKey: Equatable {
        let result: DailyResult
        let language: GameLanguage
        let streak: Int
    }

    var body: some View {
        Group {
            if let rendered {
                ShareLink(item: rendered, preview: SharePreview(Text("DropRush! · " + language(.daily)), image: rendered)) {
                    shareLabel
                }
            } else {
                ShareLink(item: result.summary(in: language)) { shareLabel }
            }
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 18))
        .simultaneousGesture(TapGesture().onEnded { ArcadeFeedback.click() })
        .task(id: RenderKey(result: result, language: language, streak: streak)) {
            rendered = nil
            await Task.yield()
            guard !Task.isCancelled else { return }
            let selected = language
            let poster = DailyPoster(result: result, streak: streak)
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

@MainActor
struct RecordShareButton: View {
    @Environment(\.gameLanguage) private var language
    let mode: GameMode
    let score: Int64
    let combo: Int
    @State private var rendered: Image?

    private var summary: String {
        "DropRush! · " + language(mode.title) + " · " + language(.newRecord) + " · " + language.number(score)
    }

    var body: some View {
        Group {
            if let rendered {
                ShareLink(item: rendered, preview: SharePreview(Text(summary), image: rendered)) { label }
            } else {
                ShareLink(item: summary) { label }
            }
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 18))
        .task(id: summary + " / " + String(combo)) {
            rendered = nil
            await Task.yield()
            guard !Task.isCancelled else { return }
            let poster = VStack(spacing: 15) {
                Image("DropRushWordmark").resizable().scaledToFit().frame(width: 185, height: 124)
                Text(language(mode.title)).font(.system(.headline, design: .rounded, weight: .heavy))
                GlossyLabel(language(.newRecord), icon: .trophy, iconSize: 24)
                    .font(.system(.title2, design: .rounded, weight: .black))
                VStack(spacing: 5) {
                    Text(language(.score)).font(.headline)
                    Text(language.number(score))
                        .font(.system(size: 48, weight: .black, design: .rounded))
                        .lineLimit(1).minimumScaleFactor(0.45).monospacedDigit()
                    Text(language(.bestCombo) + " ×" + String(combo)).font(.headline)
                }
                .foregroundStyle(.white)
                .padding(20).frame(maxWidth: .infinity)
                .background(mode == .blitz ? TiltFuseColors.blitzMenu : TiltFuseColors.endlessMenu,
                            in: RoundedRectangle(cornerRadius: 26))
            }
            .foregroundStyle(TiltFuseColors.ink)
            .padding(20)
            .frame(width: 360, height: 450)
            .background(TiltFuseColors.canvas)
            .environment(\.colorScheme, .light)
            .environment(\.dynamicTypeSize, .medium)
            .environment(\.locale, language.locale)
            let renderer = ImageRenderer(content: poster)
            renderer.scale = 3
            if let image = renderer.uiImage { rendered = Image(uiImage: image) }
        }
    }

    private var label: some View {
        Label(language(.share), systemImage: "square.and.arrow.up")
            .font(.system(.headline, design: .rounded, weight: .heavy))
            .foregroundStyle(TiltFuseColors.rushBlue)
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 52)
            .arcadeCard(18, fill: .white, accent: TiltFuseColors.rushBlue)
    }
}
