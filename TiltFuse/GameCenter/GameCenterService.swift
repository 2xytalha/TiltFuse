import Foundation
import Combine
@preconcurrency import GameKit
import UIKit

enum RankingScope: Hashable, Sendable {
    case global, friends
}

struct RankingEntry: Identifiable, Sendable {
    let id: String
    let rank: Int
    let name: String
    let score: Int64
    let isLocal: Bool
}

struct RankingSnapshot: Sendable {
    let own: RankingEntry?
    let entries: [RankingEntry]
}

@MainActor
final class GameCenterService: ObservableObject {
    enum Connection: Equatable { case checking, disconnected, signInRequired, connected }
    enum Failure: Error { case unavailable, accountChanged, dailyUnavailable }

    @Published private(set) var connection: Connection = .checking
    @Published private(set) var playerID: String?
    @Published private(set) var pendingCount = 0

    private static let queueKey = "tiltfuse.gameCenter.pending.v1"
    private var queue: LeaderboardQueue
    private var started = false
    private var draining = false
    private var signInController: UIViewController?

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.queueKey),
           let saved = try? JSONDecoder().decode(LeaderboardQueue.self, from: data) {
            queue = saved
        } else {
            queue = LeaderboardQueue()
        }
    }

    func start() {
        guard !started else { refresh(); return }
        started = true
        installHandler()
    }

    // Never present a login controller over a live round. The menu owns consent.
    private func installHandler() {
        GKLocalPlayer.local.authenticateHandler = Self.authenticationHandler(for: self)
    }

    private nonisolated static func authenticationHandler(for service: GameCenterService)
        -> (UIViewController?, (any Error)?) -> Void {
        { [weak service] controller, error in
            let failed = error != nil
            Task { @MainActor [weak service] in
                service?.authenticationChanged(controller: controller, failed: failed)
            }
        }
    }

    private func authenticationChanged(controller: UIViewController?, failed: Bool) {
        signInController = controller
        updateIdentity()
        if playerID != nil {
            signInController = nil
            connection = .connected
            retryPending()
        } else {
            connection = controller != nil && !failed ? .signInRequired : .disconnected
        }
    }

    private func updateIdentity() {
        let player = GKLocalPlayer.local
        let identifier = player.isAuthenticated ? player.gamePlayerID : nil
        if playerID != identifier { playerID = identifier }
        queue.prune(at: .now)
        persistQueue()
    }

    func refresh() {
        updateIdentity()
        if playerID != nil {
            connection = .connected
            retryPending()
        } else if connection == .connected {
            connection = .disconnected
        }
    }

    func connect() {
        if GKLocalPlayer.local.isAuthenticated { refresh(); return }
        if let controller = signInController,
           let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
           let root = scene.windows.first(where: \.isKeyWindow)?.rootViewController {
            var presenter = root
            while let next = presenter.presentedViewController { presenter = next }
            guard presenter !== controller, controller.presentingViewController == nil else { return }
            signInController = nil
            connection = .checking
            presenter.present(controller, animated: true)
        } else {
            connection = .checking
            installHandler()
        }
    }

    func submitFinished(mode: GameMode, score: Int64, dayUTC: UInt64?) {
        updateIdentity()
        guard let playerID,
              let item = LeaderboardSubmission(playerID: playerID, mode: mode,
                                               score: score, dayUTC: dayUTC, now: .now) else { return }
        queue.enqueue(item, now: .now)
        persistQueue()
        retryPending()
    }

    private func persistQueue() {
        if let data = try? JSONEncoder().encode(queue) {
            UserDefaults.standard.set(data, forKey: Self.queueKey)
        }
        let count = queue.entries.filter { $0.playerID == playerID }.count
        if pendingCount != count { pendingCount = count }
    }

    private func isCurrentPlayer(_ identifier: String) -> Bool {
        GKLocalPlayer.local.isAuthenticated && GKLocalPlayer.local.gamePlayerID == identifier
    }

    func retryPending() {
        guard !draining, let playerID, queue.entries.contains(where: { $0.playerID == playerID }) else { return }
        draining = true
        Task { await drain(for: playerID) }
    }

    private func drain(for identifier: String) async {
        defer {
            draining = false
            queue.prune(at: .now)
            persistQueue()
        }
        // Limit each item to one attempt per drain; retries happen on foreground or refresh.
        var attempted: [LeaderboardSubmission] = []
        while isCurrentPlayer(identifier) {
            queue.prune(at: .now)
            guard let item = queue.entries.first(where: {
                $0.playerID == identifier && !attempted.contains($0)
            }) else { return }
            attempted.append(item)
            guard let points = Int(exactly: item.score) else { queue.acknowledge(item); continue }
            do {
                if item.mode == .daily {
                    let board = try await loadBoard(.daily)
                    guard isCurrentPlayer(identifier), item.isCurrent(at: .now),
                          LeaderboardRules.matchesDailyOccurrence(start: board.startDate,
                                                                  duration: board.duration, now: .now)
                    else { continue }
                    // Instance submission targets this occurrence, not tomorrow's base leaderboard.
                    try await board.submitScore(points, context: 0, player: GKLocalPlayer.local)
                } else {
                    try await GKLeaderboard.submitScore(points, context: 0, player: GKLocalPlayer.local,
                                                        leaderboardIDs: [item.mode.leaderboardID])
                }
                queue.acknowledge(item)
                persistQueue()
            } catch {
                // Keep the best unsubmitted result for this account. Never block gameplay.
                continue
            }
        }
    }

    private func loadBoard(_ mode: GameMode) async throws -> GKLeaderboard {
        let boards = try await GKLeaderboard.loadLeaderboards(IDs: [mode.leaderboardID])
        guard let board = boards.first else { throw Failure.unavailable }
        return board
    }

    func rankings(for mode: GameMode, scope: RankingScope) async throws -> RankingSnapshot {
        guard let playerID, isCurrentPlayer(playerID) else { throw Failure.unavailable }
        let board = try await loadBoard(mode)
        if mode == .daily,
           !LeaderboardRules.matchesDailyOccurrence(start: board.startDate, duration: board.duration, now: .now) {
            throw Failure.dailyUnavailable
        }
        guard isCurrentPlayer(playerID) else { throw Failure.accountChanged }
        let (own, entries, _) = try await board.loadEntries(
            for: scope == .global ? .global : .friendsOnly,
            timeScope: .allTime, range: NSRange(location: 1, length: 25))
        guard isCurrentPlayer(playerID) else { throw Failure.accountChanged }
        if mode == .daily,
           !LeaderboardRules.matchesDailyOccurrence(start: board.startDate, duration: board.duration, now: .now) {
            throw Failure.dailyUnavailable
        }
        func row(_ entry: GKLeaderboard.Entry) -> RankingEntry {
            RankingEntry(id: entry.player.gamePlayerID, rank: entry.rank, name: entry.player.displayName,
                         score: Int64(entry.score), isLocal: entry.player.gamePlayerID == playerID)
        }
        return RankingSnapshot(own: own.flatMap { $0.rank > 0 ? row($0) : nil },
                               entries: entries.map(row))
    }
}
