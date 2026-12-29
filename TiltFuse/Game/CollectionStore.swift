import Combine
import Foundation

struct CollectionReward: Equatable {
    let stars: Int
    let unlocked: Cosmetic?
    let streak: Int?

    init(previous: CollectionProgress, current: CollectionProgress, login: Bool) {
        stars = current.stars - previous.stars
        unlocked = Cosmetic.all.reversed().first { !previous.owns($0) && current.owns($0) }
        streak = login ? current.streak : nil
    }
}

@MainActor
final class CollectionStore: ObservableObject {
    private static let legacyKey = "tiltfuse.collection.v1"
    private static let key = "tiltfuse.collection.v2"
    private static let partialKey = key + ".partial"
    @Published private(set) var progress: CollectionProgress
    @Published private(set) var purchasing: Cosmetic?
    var purchaseHandler: (@MainActor (Cosmetic) async -> Bool)?

    init() {
        let defaults = UserDefaults.standard
        let saved = defaults.data(forKey: Self.key)
        let current = saved.flatMap { try? JSONDecoder().decode(CollectionProgress.self, from: $0) }
        if current == nil, let saved, defaults.data(forKey: Self.key + ".recovery") == nil {
            defaults.set(saved, forKey: Self.key + ".recovery")
        }
        // Leave the original v1 record intact as a migration fallback.
        var restored = current ?? CollectionProgress.decode(defaults.data(forKey: Self.legacyKey), date: .now)
        restored.refresh(date: .now)
        if let data = defaults.data(forKey: Self.partialKey),
           let partial = try? JSONDecoder().decode(CollectionProgress.Partial.self, from: data) {
            restored.restorePartial(partial)
        }
        progress = restored
        if current != restored, let data = try? JSONEncoder().encode(restored) {
            defaults.set(data, forKey: Self.key)
        }
    }

    #if UNSIGNED_PREVIEW
    @Published var previewStars: Int?
    @Published var previewTier: Int?
    @Published var previewUnlocked = false {
        didSet { if !previewUnlocked { previewSelection.removeAll() } }
    }
    @Published private var previewSelection: [CosmeticCategory: Cosmetic] = [:]
    #endif

    func wearing(_ category: CosmeticCategory) -> Cosmetic {
        #if UNSIGNED_PREVIEW
        if previewUnlocked, let item = previewSelection[category] { return item }
        #endif
        return progress.wearing(category)
    }

    func available(_ item: Cosmetic) -> Bool {
        #if UNSIGNED_PREVIEW
        if previewUnlocked { return true }
        #endif
        return progress.owns(item)
    }

    var theme: BlockTheme {
        if case .block(let value) = wearing(.blocks) { return value }
        return progress.theme
    }
    var field: FieldStyle {
        if case .field(let value) = wearing(.fields) { return value }
        return progress.field
    }
    var trail: TrailStyle {
        if case .trail(let value) = wearing(.trails) { return value }
        return progress.trail
    }
    var burst: BurstStyle {
        if case .burst(let value) = wearing(.bursts) { return value }
        return progress.burst
    }

    func refresh() {
        var next = progress
        next.refresh(date: .now)
        commit(next)
    }

    func merge(_ other: CollectionProgress) {
        var next = progress
        next.merge(other)
        commit(next)
    }

    func equip(_ item: Cosmetic) {
        #if UNSIGNED_PREVIEW
        if previewUnlocked {
            previewSelection[item.category] = item
            return
        }
        #endif
        var next = progress
        if next.equip(item) { commit(next) }
    }

    func awardWeekly(_ challenge: WeeklyChallenge, score: Int64, at date: Date) -> CollectionReward? {
        var next = progress
        guard next.awardWeekly(challenge, score: score, at: date) else { return nil }
        let reward = CollectionReward(previous: progress, current: next, login: false)
        return commit(next) ? reward : nil
    }

    func solvePuzzle(_ index: Int) {
        #if UNSIGNED_PREVIEW
        if previewUnlocked { return }
        #endif
        var next = progress
        next.solvePuzzle(index)
        if next.solvedPuzzles.contains(index) {
            next.recordArcade(.chain, amount: 1, date: .now)
        }
        commit(next)
    }

    func recordArcade(_ mission: ArcadeMission, amount: Int) {
        #if UNSIGNED_PREVIEW
        if previewUnlocked { return }
        #endif
        guard amount > 0 else { return }
        var next = progress
        next.recordArcade(mission, amount: amount, date: .now)
        commit(next)
    }

    func awardCareer(level: Int) -> CollectionReward? {
        var next = progress
        guard next.awardCareer(level: level) > 0 else { return nil }
        let reward = CollectionReward(previous: progress, current: next, login: false)
        return commit(next) ? reward : nil
    }

    /// Only called after the CloudKit transport has verified the linked account
    /// and confirmed a connection failure. The same permanent purchase receipt
    /// will be merged when the connection returns.
    func deferredPurchase(_ item: Cosmetic) -> Bool {
        var next = progress
        guard next.purchase(item) else { return false }
        return commit(next) || progress.owns(item)
    }

    func buy(_ item: Cosmetic) async -> Bool {
        guard purchasing == nil, case .price = item.gate else { return false }
        purchasing = item
        defer { purchasing = nil }
        if let purchaseHandler {
            // Always use the confirmed server snapshot. A stale pre-await
            // balance must never replace a reward earned during the request.
            guard await purchaseHandler(item), progress.owns(item) else { return false }
            equip(item)
            return true
        }
        var next = progress
        guard next.purchase(item), next.equip(item) else { return false }
        return commit(next) || progress.owns(item)
    }

    func collectStar() -> CollectionReward? {
        var next = progress
        guard next.collectStar(date: .now) else { return nil }
        let reward = CollectionReward(previous: progress, current: next, login: false)
        return commit(next) ? reward : nil
    }

    func checkIn() -> CollectionReward? {
        var next = progress
        guard next.checkIn(date: .now) else { return nil }
        let reward = CollectionReward(previous: progress, current: next, login: true)
        return commit(next) ? reward : nil
    }

    func record(_ event: MissionEvent) -> CollectionReward? {
        var next = progress
        let earned = next.record(event, date: .now)
        let previous = progress
        guard commit(next, countersOnly: earned == 0 && previous.day == next.day), earned > 0 else { return nil }
        return CollectionReward(previous: previous, current: next, login: false)
    }

    @discardableResult
    private func commit(_ next: CollectionProgress, countersOnly: Bool = false) -> Bool {
        guard next != progress else { return false }
        if countersOnly {
            guard let data = try? JSONEncoder().encode(next.partial) else { return false }
            UserDefaults.standard.set(data, forKey: Self.partialKey)
        } else {
            guard let data = try? JSONEncoder().encode(next) else { return false }
            UserDefaults.standard.set(data, forKey: Self.key)
            UserDefaults.standard.removeObject(forKey: Self.partialKey)
        }
        progress = next
        return true
    }
}
