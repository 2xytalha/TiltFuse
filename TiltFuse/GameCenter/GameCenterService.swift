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
    weak var career: CareerStore?
    private var syncingBadges = false
    private var anotherSync = false
    private static let ownerKey = "droprush.gameCenter.achievementOwner.v1"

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
        syncAchievements()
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
        syncAchievements()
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

    private var lastArcadeAttempt: [ArcadeBoard: Date] = [:]

    func postArcade(_ board: ArcadeBoard, score: Int, flush: Bool) {
        #if !UNSIGNED_PREVIEW
        guard let playerID, isCurrentPlayer(playerID),
              UserDefaults.standard.string(forKey: Self.ownerKey) == playerID,
              let item = LeaderboardSubmission(playerID: playerID, arcade: board, score: Int64(score)) else { return }
        // Store the latest eligible result immediately, but avoid a network request per gesture.
        let now = Date.now
        queue.enqueue(item, now: now)
        persistQueue()
        if flush || now.timeIntervalSince(lastArcadeAttempt[board] ?? .distantPast) >= 30 {
            lastArcadeAttempt[board] = now
            retryPending()
        }
        #endif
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
                if let arcade = item.arcade {
                    guard arcade.accepts(item.score), isCurrentPlayer(identifier) else { continue }
                    try await GKLeaderboard.submitScore(points, context: 0, player: GKLocalPlayer.local,
                                                        leaderboardIDs: [arcade.leaderboardID])
                } else if let mode = item.mode, mode == .daily || mode == .weekly {
                    let board = try await loadBoard(mode)
                    guard isCurrentPlayer(identifier), item.isCurrent(at: .now),
                          LeaderboardRules.matches(mode, start: board.startDate,
                                                  duration: board.duration, now: .now)
                    else { continue }
                    // Instance submission targets this occurrence, not tomorrow's base leaderboard.
                    try await board.submitScore(points, context: 0, player: GKLocalPlayer.local)
                } else if let mode = item.mode {
                    try await GKLeaderboard.submitScore(points, context: 0, player: GKLocalPlayer.local,
                                                        leaderboardIDs: [mode.leaderboardID])
                }
                queue.acknowledge(item)
                persistQueue()
            } catch {
                // Keep the best unsubmitted result for this account. Never block gameplay.
                continue
            }
        }
    }

    private func loadBoard(_ mode: GameMode, arcade: ArcadeBoard? = nil) async throws -> GKLeaderboard {
        let id = arcade?.leaderboardID ?? mode.leaderboardID
        let boards = try await GKLeaderboard.loadLeaderboards(IDs: [id])
        guard let board = boards.first(where: { $0.baseLeaderboardID == id }) else { throw Failure.unavailable }
        return board
    }

    /// One local career belongs to the first authenticated player on this
    /// installation. Never replay their achievements into a switched account.
    /// The owner ID stays in local preferences, outside the CloudKit snapshot.
    func syncAchievements() {
        guard let career else { return }
        guard let playerID, isCurrentPlayer(playerID) else { career.setSync(.local); return }
        let defaults = UserDefaults.standard
        if let owner = defaults.string(forKey: Self.ownerKey), owner != playerID {
            career.setSync(.differentAccount)
            return
        }
        if defaults.string(forKey: Self.ownerKey) == nil {
            defaults.set(playerID, forKey: Self.ownerKey)
        }
        guard !syncingBadges else { anotherSync = true; return }
        syncingBadges = true
        career.setSync(.syncing)
        Task { await synchronizeBadges(for: playerID) }
    }

    private func synchronizeBadges(for owner: String) async {
        defer {
            syncingBadges = false
            if anotherSync {
                anotherSync = false
                syncAchievements()
            }
        }
        guard let career, isCurrentPlayer(owner) else { return }
        do {
            let previous = try await GKAchievement.loadAchievements()
            guard isCurrentPlayer(owner) else { return }
            var remote: [String: Int] = [:]
            for item in previous where item.percentComplete.isFinite {
                let percent = max(0, min(100, item.percentComplete))
                let points = item.isCompleted ? 10_000 : min(9_999, Int((percent * 100).rounded()))
                remote[item.identifier] = max(points, remote[item.identifier] ?? 0)
            }
            career.restoreAchievements(remote)
            let reports = career.summary.reports
            var changes: [GKAchievement] = []
            for (id, amount) in reports where amount > remote[id, default: 0] {
                let achievement = GKAchievement(identifier: id)
                achievement.percentComplete = Double(amount) / 100
                achievement.showsCompletionBanner = false
                changes.append(achievement)
            }
            if !changes.isEmpty {
                guard isCurrentPlayer(owner) else { return }
                // A missing new identifier in Connect must not block the original catalog.
                let original = Set(CareerBadge.allCases.prefix(25).map(\.id))
                let legacy = changes.filter { original.contains($0.identifier) }
                let added = changes.filter { !original.contains($0.identifier) }
                if !legacy.isEmpty { try await GKAchievement.report(legacy) }
                guard isCurrentPlayer(owner) else { return }
                if !added.isEmpty { try await GKAchievement.report(added) }
            }
            if isCurrentPlayer(owner) { career.setSync(.ready) }
        } catch {
            // Local progress is the durable outbox. Foreground, refresh or
            // the next round retries only the positive differences.
            if isCurrentPlayer(owner) { career.setSync(.pending) }
        }
    }

    func rankings(for mode: GameMode, arcade: ArcadeBoard?, scope: RankingScope,
                  yesterday: Bool = false) async throws -> RankingSnapshot {
        guard let playerID, isCurrentPlayer(playerID) else { throw Failure.unavailable }
        guard arcade == nil || (mode == .endless && !yesterday) else { throw Failure.unavailable }
        var board = try await loadBoard(mode, arcade: arcade)
        if yesterday {
            guard mode == .daily, isCurrentPlayer(playerID),
                  LeaderboardRules.matches(.daily, start: board.startDate, duration: board.duration, now: .now),
                  let previous = try await board.loadPreviousOccurrence() else { throw Failure.dailyUnavailable }
            // GameKit can return the last day played, which may be older.
            board = previous
        }
        guard LeaderboardRules.matches(mode, start: board.startDate, duration: board.duration,
                                       now: .now, yesterday: yesterday) else { throw Failure.dailyUnavailable }
        guard isCurrentPlayer(playerID) else { throw Failure.accountChanged }
        let (own, entries, _) = try await board.loadEntries(
            for: scope == .global ? .global : .friendsOnly,
            timeScope: .allTime, range: NSRange(location: 1, length: 25))
        guard isCurrentPlayer(playerID) else { throw Failure.accountChanged }
        guard LeaderboardRules.matches(mode, start: board.startDate, duration: board.duration,
                                       now: .now, yesterday: yesterday) else { throw Failure.dailyUnavailable }
        func row(_ entry: GKLeaderboard.Entry) -> RankingEntry {
            RankingEntry(id: entry.player.gamePlayerID, rank: entry.rank, name: entry.player.displayName,
                         score: Int64(entry.score), isLocal: entry.player.gamePlayerID == playerID)
        }
        func valid(_ entry: GKLeaderboard.Entry) -> Bool {
            entry.rank > 0 && (arcade?.accepts(Int64(entry.score)) ?? true)
        }
        return RankingSnapshot(own: own.flatMap { valid($0) ? row($0) : nil },
                               entries: entries.filter { valid($0) }.map(row))
    }
}
