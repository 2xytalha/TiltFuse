import SwiftUI
import GameKit

@MainActor
struct LeaderboardView: View {
    @Environment(\.gameLanguage) private var language
    @ObservedObject var service: GameCenterService
    let close: () -> Void
    @State private var mode = GameMode.endless
    @State private var scope = RankingScope.global
    @State private var day = DailyChallenge(date: .now)
    @State private var refreshSerial = 0
    @State private var snapshot: RankingSnapshot?
    @State private var loadedRequest: Request?
    @State private var loading = false
    @State private var failed = false

    private struct Request: Hashable {
        let mode: GameMode
        let scope: RankingScope
        let playerID: String?
        let day: UInt64
        let serial: Int
    }

    private var request: Request {
        Request(mode: mode, scope: scope, playerID: service.playerID,
                day: mode == .daily ? day.dayUTC : 0, serial: refreshSerial)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Reserve a fixed corner for GameKit's own control, even while scrolling.
            HStack(spacing: 12) {
                Image(systemName: "trophy.fill")
                    .font(.title2.bold())
                    .foregroundStyle(TiltFuseColors.ink)
                    .frame(width: 46, height: 46)
                    .background(TiltFuseColors.goldRamp, in: RoundedRectangle(cornerRadius: 16))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(language(.leaderboards))
                        .font(.system(.title2, design: .rounded, weight: .black))
                        .foregroundStyle(TiltFuseColors.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("Game Center")
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .foregroundStyle(TiltFuseColors.rushBlue)
                }
                Spacer(minLength: 0)
            }
            .padding(.leading, 22)
            .padding(.trailing, 86)
            .frame(minHeight: 82)
            .background(TiltFuseColors.sky)
            RushPage {
                VStack(spacing: 12) {
                    modeChoices
                    if mode == .daily {
                        Text(day.dateLabel(in: language) + " · " + language(.gcDailyUTC))
                            .font(.system(.caption, design: .rounded, weight: .bold))
                            .foregroundStyle(TiltFuseColors.mutedInk)
                    }
                    localCard
                    scopeChoices
                    rankingContent
                    MenuAction(language(.home), symbol: "house.fill", primary: false, action: close)
                }
            }
            .clipped()
        }
        .onChange(of: service.connection, initial: true) { _, connection in
            let point = GKAccessPoint.shared
            point.location = .topTrailing
            point.showHighlights = false
            point.isActive = connection == .connected
        }
        .onDisappear { GKAccessPoint.shared.isActive = false }
        .task(id: request) { await fetch(request) }
        .task {
            service.refresh()
            day = DailyChallenge(date: .now)
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(15)) } catch { return }
                day = DailyChallenge(date: .now)
            }
        }
    }

    private var modeChoices: some View {
        HStack(spacing: 5) {
            choice(language(.endless), selected: mode == .endless) { mode = .endless }
            choice(language(.blitzShort), selected: mode == .blitz) { mode = .blitz }
            choice(language(.dailyShort), selected: mode == .daily) { mode = .daily }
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

    private var localCard: some View {
        HStack {
            Label(language(.localBest), systemImage: "iphone")
                .font(.system(.subheadline, design: .rounded, weight: .bold))
            Spacer(minLength: 6)
            Text(language.number(ModeRecord(mode, on: day).best()))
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
                    status(language(.gcUnavailable))
                } else if let snapshot {
                    ownCard(snapshot.own)
                    if snapshot.entries.isEmpty {
                        status(language(.gcNoEntries))
                    } else {
                        LazyVStack(spacing: 5) {
                            ForEach(snapshot.entries) { entry in rankRow(entry) }
                        }
                    }
                }
                MenuAction(language(.gcRefresh), symbol: "arrow.clockwise", primary: false) {
                    service.refresh()
                    refreshSerial += 1
                }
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

    private func rankRow(_ entry: RankingEntry) -> some View {
        HStack(spacing: 8) {
            Text("#\(language.number(Int64(entry.rank)))")
                .font(.system(.headline, design: .rounded, weight: .black))
                .foregroundStyle(TiltFuseColors.rushBlue)
                .frame(minWidth: 36, alignment: .leading)
            Text(entry.name)
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(language.number(entry.score))
                .font(.system(.subheadline, design: .rounded, weight: .black))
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
            let result = try await service.rankings(for: target.mode, scope: target.scope)
            guard !Task.isCancelled, request == target else { return }
            snapshot = result
        } catch {
            guard !Task.isCancelled, request == target else { return }
            failed = true
        }
        loading = false
    }
}
