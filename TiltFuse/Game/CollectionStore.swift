import Combine
import Foundation

struct CollectionReward: Equatable {
    let stars: Int
    let unlocked: BlockTheme?
    let streak: Int?

    init(previous: CollectionProgress, current: CollectionProgress, login: Bool) {
        stars = current.stars - previous.stars
        unlocked = BlockTheme.allCases.reversed().first { !previous.isUnlocked($0) && current.isUnlocked($0) }
        streak = login ? current.streak : nil
    }
}

@MainActor
final class CollectionStore: ObservableObject {
    private static let key = "tiltfuse.collection.v1"
    @Published private(set) var progress: CollectionProgress

    init() {
        let saved = UserDefaults.standard.data(forKey: Self.key)
        let restored = CollectionProgress.decode(saved, date: .now)
        progress = restored
        // Persist today's rollover even if no scored action occurs before closing.
        if let data = try? JSONEncoder().encode(restored), data != saved {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }

    var theme: BlockTheme { progress.theme }

    func refresh() {
        var next = progress
        next.refresh(date: .now)
        commit(next)
    }

    func select(_ theme: BlockTheme) {
        var next = progress
        if next.select(theme) { commit(next) }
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
        guard commit(next), earned > 0 else { return nil }
        return CollectionReward(previous: previous, current: next, login: false)
    }

    @discardableResult
    private func commit(_ next: CollectionProgress) -> Bool {
        guard next != progress, let data = try? JSONEncoder().encode(next) else { return false }
        UserDefaults.standard.set(data, forKey: Self.key)
        progress = next
        return true
    }
}
