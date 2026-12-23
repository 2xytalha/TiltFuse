import Combine
import Foundation

/// Persists UI-only menu badge acknowledgements in UserDefaults without
/// introducing a separate economy or achievement model.
@MainActor
final class MenuUXStore: ObservableObject {
    private static let badgeKey = "droprush.menu.badges.v1"
    private let defaults: UserDefaults
    @Published private(set) var badgeRecord: MenuBadgeRecord

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.badgeKey),
           let decoded = try? JSONDecoder().decode(MenuBadgeRecord.self, from: data) {
            badgeRecord = decoded
        } else {
            badgeRecord = MenuBadgeRecord()
        }
    }

    func bootstrap(collection: CollectionProgress, career: CareerSummary) {
        var next = badgeRecord
        next.bootstrapIfNeeded(collection: collection, career: career)
        commitBadges(next)
    }

    func badges(collection: CollectionProgress, career: CareerSummary, now: Date = .now) -> MenuBadges {
        badgeRecord.badges(collection: collection, career: career, now: now)
    }

    func markMissionsSeen(collection: CollectionProgress) {
        var next = badgeRecord
        next.markMissionsSeen(collection: collection)
        commitBadges(next)
    }

    func markCollectionSeen(collection: CollectionProgress) {
        var next = badgeRecord
        next.markCollectionSeen(collection: collection)
        commitBadges(next)
    }

    func markWeeklySeen(now: Date = .now) {
        var next = badgeRecord
        next.markWeeklySeen(now: now)
        commitBadges(next)
    }

    func markCareerSeen(career: CareerSummary) {
        var next = badgeRecord
        next.markCareerSeen(career: career)
        commitBadges(next)
    }

    private func commitBadges(_ next: MenuBadgeRecord) {
        guard next != badgeRecord else { return }
        badgeRecord = next
        if let data = try? JSONEncoder().encode(next) {
            defaults.set(data, forKey: Self.badgeKey)
        }
    }
}
