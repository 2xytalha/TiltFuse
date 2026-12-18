import Combine
import Foundation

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

    func record(_ event: MissionEvent) {
        var next = progress
        next.record(event, date: .now)
        commit(next)
    }

    private func commit(_ next: CollectionProgress) {
        guard next != progress, let data = try? JSONEncoder().encode(next) else { return }
        UserDefaults.standard.set(data, forKey: Self.key)
        progress = next
    }
}
