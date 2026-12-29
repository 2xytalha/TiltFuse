import SwiftUI
import GameKit

@MainActor
struct LeaderboardView: View {
    @Environment(\.gameLanguage) private var language
    @Environment(\.lobbyPageActive) private var pageActive
    @ObservedObject var service: GameCenterService
    let close: () -> Void
    private let presented: Bool
    private let backTitle: GameText
    @State private var mode: GameMode
    @State private var arcade: ArcadeBoard?
    @State private var scope: RankingScope
    @State private var previous = false
    @State private var today = LeaderboardRules.utcStart(of: .now)

    init(service: GameCenterService, mode: GameMode = .endless, scope: RankingScope = .global,
         presented: Bool = false, backTitle: GameText? = nil, close: @escaping () -> Void) {
        self.service = service
        self.presented = presented
        self.backTitle = backTitle ?? (presented ? .close : .home)
        self.close = close
        _mode = State(initialValue: mode)
        _scope = State(initialValue: scope)
    }

    private var yesterday: Bool { mode == .daily && previous }
    private var day: DailyChallenge {
        DailyChallenge(date: yesterday ? today.addingTimeInterval(-86_400) : today)
    }
    @State private var refreshSerial = 0
    @State private var snapshot: RankingSnapshot?
    @State private var loadedRequest: Request?
    @State private var loading = false
    @State private var failed = false

    private struct Request: Hashable {
        let mode: GameMode
        let arcade: ArcadeBoard?
        let scope: RankingScope
        let playerID: String?
        let day: UInt64
        let serial: Int
        let yesterday: Bool
    }

    private var request: Request {
        Request(mode: mode, arcade: arcade, scope: yesterday ? .global : scope, playerID: service.playerID,
                day: LeaderboardRules.occurrence(for: mode, at: today) ?? 0,
                serial: refreshSerial, yesterday: yesterday)
    }

    var body: some View {
        RushPage(backTitle: language(backTitle), backSymbol: presented ? "xmark" : "chevron.backward", onBack: close) {
            VStack(spacing: 12) {
                RushHeader(title: language(.leaderboards), symbol: "trophy.fill",
                           accent: TiltFuseColors.rushOrange, asset: "DockRankings")
                if !presented { modeChoices }
                if mode == .daily {
                    HStack(spacing: 6) {
                        choice(CareerCopy.today.text(language), selected: !yesterday) { previous = false }
                        choice(CareerCopy.yesterday.text(language), selected: yesterday) { previous = true }
                    }
                    Text(day.dateLabel(in: language) + " · " + language(.gcDailyUTC))
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .foregroundStyle(TiltFuseColors.mutedInk)
                }
                if mode == .weekly {
                    Text(WeeklyChallenge(date: today).title(in: language))
                        .font(.system(.headline, design: .rounded, weight: .bold))
                }
                localCard
                if arcade == .merge {
                    status(language.localizedArcade("Ranked from 2,048 points", "Sıralama 2.048 puandan başlar",
                        "Clasificación desde 2048 puntos", "Rangliste ab 2.048 Punkten", "Classement dès 2 048 points",
                        "2048点からランキングに参加", "Classificação a partir de 2.048 pontos"))
                }
                if !yesterday { scopeChoices }
                rankingContent
            }
        }
        .onChange(of: service.connection, initial: true) { _, _ in
            if pageActive { updateAccessPoint() }
        }
        .onChange(of: pageActive) { _, active in
            if active { updateAccessPoint() }
            else { GKAccessPoint.shared.isActive = false }
        }
        .onDisappear { if pageActive { GKAccessPoint.shared.isActive = false } }
        .task(id: pageActive ? request : nil) {
            if pageActive { await fetch(request) }
        }
        .task(id: pageActive) {
            guard pageActive else { return }
            service.refresh()
            today = LeaderboardRules.utcStart(of: .now)
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(15)) } catch { return }
                today = LeaderboardRules.utcStart(of: .now)
            }
        }
    }

    private func updateAccessPoint() {
        let point = GKAccessPoint.shared
        point.location = .topTrailing
        point.showHighlights = false
        point.isActive = service.connection == .connected
    }

    private var modeChoices: some View {
        let columns = [GridItem(.flexible(), spacing: 6), GridItem(.flexible())]
        return LazyVGrid(columns: columns, spacing: 6) {
            choice(language(.endless), selected: arcade == nil && mode == .endless) { arcade = nil; mode = .endless }
            choice(language(.blitzShort), selected: arcade == nil && mode == .blitz) { arcade = nil; mode = .blitz }
            choice(language(.dailyShort), selected: arcade == nil && mode == .daily) { arcade = nil; mode = .daily }
            choice(WeeklyCopy.short.text(language), selected: arcade == nil && mode == .weekly) { arcade = nil; mode = .weekly }
            choice(language.fitTitle, selected: arcade == .beat) { arcade = .beat; mode = .endless }
            choice("2048", selected: arcade == .merge) { arcade = .merge; mode = .endless }
        }
    }

    private var scopeChoices: some View {
        HStack(spacing: 6) {
            choice(language(.worldwide), selected: scope == .global) { scope = .global }
            choice(language(.friends), selected: scope == .friends) { scope = .friends }
        }
    }

    private func choice(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            ArcadeFeedback.click()
            action()
        } label: {
            Text(title)
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .lineLimit(2)
                .minimumScaleFactor(0.74)
                .multilineTextAlignment(.center)
                .foregroundStyle(selected ? .white : TiltFuseColors.rushBlue)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 48)
                .arcadeCard(16, fill: selected ? TiltFuseColors.rushBlue : .white,
                            accent: TiltFuseColors.rushBlue)
        }
        .buttonStyle(ArcadePressStyle(cornerRadius: 16))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var localBest: Int64 {
        if let arcade { return Int64(UserDefaults.standard.integer(forKey: arcade.bestKey)) }
        return ModeRecord(mode, on: day, week: WeeklyChallenge(date: today)).best()
    }

    private var localCard: some View {
        HStack {
            Label(language(.localBest), systemImage: "iphone")
                .font(.system(.subheadline, design: .rounded, weight: .bold))
            Spacer(minLength: 6)
            Text(language.number(localBest))
                .font(.system(.title3, design: .rounded, weight: .black))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.55)
        }
        .padding(14)
        .arcadeCard(18, fill: TiltFuseColors.sky, accent: TiltFuseColors.rushBlue)
    }

    @ViewBuilder
    private var rankingContent: some View {
        if service.connection != .connected {
            VStack(spacing: 10) {
                if service.connection == .checking {
                    ProgressView()
                    status(language(.gcChecking))
                    MenuAction(language(.retry), symbol: "arrow.clockwise", primary: false) { service.connect() }
                } else {
                    status(language(.gcOffline))
                    MenuAction(language(.connectGameCenter), symbol: "person.crop.circle.badge.checkmark") {
                        service.connect()
                    }
                }
            }
            .padding(16)
            .arcadeCard(20)
        } else {
            VStack(spacing: 9) {
                if service.pendingCount > 0 {
                    status(language(.gcPending))
                }
                if loading || loadedRequest != request {
                    ProgressView()
                    status(language(.gcLoading))
                } else if failed {
                    status(yesterday ? CareerCopy.noYesterday.text(language) : language(.gcUnavailable))
                } else if let snapshot {
                    ownCard(snapshot.own)
                    if snapshot.entries.isEmpty {
                        status(language(.gcNoEntries))
                    } else {
                        if request.scope == .friends, snapshot.own != nil, mode == .daily {
                            status(CareerCopy.differences.text(language))
                        }
                        LazyVStack(spacing: 5) {
                            ForEach(snapshot.entries) { entry in rankRow(entry, own: snapshot.own) }
                        }
                    }
                }
                MenuAction(language(.gcRefresh), symbol: "arrow.clockwise", primary: false) {
                    service.refresh()
                    refreshSerial += 1
                }
                .frame(maxWidth: 245)
            }
        }
    }

    private func status(_ title: String) -> some View {
        Text(title)
            .font(.system(.subheadline, design: .rounded, weight: .semibold))
            .foregroundStyle(TiltFuseColors.mutedInk)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
    }

    private func ownCard(_ own: RankingEntry?) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(language(.yourRank))
                .font(.system(.caption, design: .rounded, weight: .heavy))
                .foregroundStyle(TiltFuseColors.rushBlue)
            if let own {
                HStack {
                    Text("#\(language.number(Int64(own.rank)))")
                        .font(.system(.title2, design: .rounded, weight: .black))
                    Spacer()
                    Text(language.number(own.score))
                        .font(.system(.headline, design: .rounded, weight: .heavy))
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
            } else {
                Text(language(.gcNotRanked))
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .arcadeCard(20, fill: TiltFuseColors.cream, accent: TiltFuseColors.gold)
        .accessibilityElement(children: .combine)
    }

    private func rankRow(_ entry: RankingEntry, own: RankingEntry?) -> some View {
        HStack(spacing: 8) {
            Text("#\(language.number(Int64(entry.rank)))")
                .font(.system(.headline, design: .rounded, weight: .black))
                .foregroundStyle(TiltFuseColors.rushBlue)
                .frame(minWidth: 36, alignment: .leading)
            if (1...3).contains(entry.rank) {
                let cup: WeeklyTier = entry.rank == 1 ? .gold : (entry.rank == 2 ? .silver : .bronze)
                GlossyArtImage(asset: cup.cupAsset, size: 24)
                    .accessibilityLabel(cup.copy.text(language))
            }
            Text(entry.name)
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .lineLimit(1)
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 2) {
                Text(language.number(entry.score))
                    .font(.system(.subheadline, design: .rounded, weight: .black))
                if mode == .daily, request.scope == .friends, !entry.isLocal,
                   let own, own.score >= 0, entry.score >= 0 {
                    let delta = own.score - entry.score
                    Text((delta > 0 ? "+" : "") + language.number(delta))
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .foregroundStyle(delta >= 0 ? TiltFuseColors.mint : TiltFuseColors.rushOrange)
                }
            }
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(11)
        .arcadeCard(16, fill: entry.isLocal ? TiltFuseColors.sky : .white,
                    accent: entry.isLocal ? TiltFuseColors.rushBlue : TiltFuseColors.rim)
        .accessibilityElement(children: .combine)
    }

    private func fetch(_ target: Request) async {
        snapshot = nil
        failed = false
        loading = target.playerID != nil
        loadedRequest = target
        guard target.playerID != nil else { return }
        do {
            let result = try await service.rankings(for: target.mode, arcade: target.arcade, scope: target.scope, yesterday: target.yesterday)
            guard !Task.isCancelled, request == target else { return }
            snapshot = result
        } catch {
            guard !Task.isCancelled, request == target else { return }
            failed = true
        }
        loading = false
    }
}
