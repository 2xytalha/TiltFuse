import Combine
import Foundation

/// Persists UI-only menu badge acknowledgements in UserDefaults without
/// introducing a separate economy or achievement model.
@MainActor
final class MenuUXStore: ObservableObject {
    private static let badgeKey = "droprush.menu.badges.v1"
    private static let unlockKey = "droprush.menu.unlocks.v1"
    #if UNSIGNED_PREVIEW
    @Published var previewUnlocked = false
    #endif
    private let defaults: UserDefaults
    @Published private(set) var badgeRecord: MenuBadgeRecord
    @Published private(set) var unlockRecord: MenuUnlockRecord

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.badgeKey),
           let decoded = try? JSONDecoder().decode(MenuBadgeRecord.self, from: data) {
            badgeRecord = decoded
        } else {
            badgeRecord = MenuBadgeRecord()
        }
        if let data = defaults.data(forKey: Self.unlockKey),
           let decoded = try? JSONDecoder().decode(MenuUnlockRecord.self, from: data) {
            unlockRecord = decoded
        } else {
            unlockRecord = MenuUnlockRecord()
        }
    }

    func bootstrap(existingPlayer: Bool, completedRounds: Int,
                   collection: CollectionProgress, career: CareerSummary) {
        var nextBadges = badgeRecord
        nextBadges.bootstrapIfNeeded(collection: collection, career: career)
        commitBadges(nextBadges)

        var nextUnlocks = unlockRecord
        nextUnlocks.bootstrapIfNeeded(existingPlayer: existingPlayer, completedRounds: completedRounds,
                                      collection: collection)
        commitUnlocks(nextUnlocks)
    }

    func evaluateUnlocks(completedRounds: Int, collection: CollectionProgress) {
        var nextUnlocks = unlockRecord
        nextUnlocks.evaluate(completedRounds: completedRounds, collection: collection)
        commitUnlocks(nextUnlocks)
    }

    func unlockFromCloud(completedRounds: Int, collection: CollectionProgress,
                         suppressNewAnnouncements: Bool = false) {
        var nextUnlocks = unlockRecord
        nextUnlocks.unlockFromCloud(completedRounds: completedRounds, collection: collection,
                                    suppressNewAnnouncements: suppressNewAnnouncements)
        commitUnlocks(nextUnlocks)
    }

    func isUnlocked(_ feature: MenuFeature) -> Bool {
        #if UNSIGNED_PREVIEW
        if previewUnlocked { return true }
        #endif
        return unlockRecord.isUnlocked(feature)
    }

    func hasNewPill(_ feature: MenuFeature) -> Bool {
        unlockRecord.hasNewPill(feature)
    }

    var pendingAnnouncements: [MenuFeature] {
        unlockRecord.pendingAnnouncements
    }

    func markAnnounced(_ features: [MenuFeature]) {
        var next = unlockRecord
        next.markAnnounced(features)
        commitUnlocks(next)
    }

    func badges(collection: CollectionProgress, career: CareerSummary, now: Date = .now) -> MenuBadges {
        let raw = badgeRecord.badges(collection: collection, career: career, now: now)
        return MenuBadges(
            missions: raw.missions,
            collection: raw.collection && isUnlocked(.collection),
            weekly: raw.weekly && isUnlocked(.weekly),
            career: raw.career && isUnlocked(.career)
        )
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
        markAnnounced([.collection])
    }

    func markWeeklySeen(now: Date = .now) {
        var next = badgeRecord
        next.markWeeklySeen(now: now)
        commitBadges(next)
        markAnnounced([.weekly])
    }

    func markCareerSeen(career: CareerSummary) {
        var next = badgeRecord
        next.markCareerSeen(career: career)
        commitBadges(next)
        markAnnounced([.career])
    }

    private func commitBadges(_ next: MenuBadgeRecord) {
        guard next != badgeRecord else { return }
        badgeRecord = next
        if let data = try? JSONEncoder().encode(next) {
            defaults.set(data, forKey: Self.badgeKey)
        }
    }

    private func commitUnlocks(_ next: MenuUnlockRecord) {
        guard next != unlockRecord else { return }
        unlockRecord = next
        if let data = try? JSONEncoder().encode(next) {
            defaults.set(data, forKey: Self.unlockKey)
        }
    }
}
