import Foundation

/// Persisted UI acknowledgement state for main-menu notification dots.
/// Reads directly from CollectionProgress, CareerSummary and WeeklyChallenge
/// without duplicating economy or achievement rules.
struct MenuBadgeRecord: Codable, Equatable, Sendable {
    var initialized = false
    var seenMissionDay: UInt64 = 0
    var seenCompletedMissions = 0
    var seenAffordable: Set<String> = []
    var seenWeeklyUTC: UInt64 = 0
    var seenAchievements: Set<String> = []

    static func key(for item: Cosmetic) -> String {
        switch item {
        case .block(let value): "block.\(value.rawValue)"
        case .trail(let value): "trail.\(value.rawValue)"
        case .burst(let value): "burst.\(value.rawValue)"
        case .music(let pack): "music.\(pack.rawValue)"
        case .sound(let pack): "sound.\(pack.rawValue)"
        case .field(let value): "field.\(value.rawValue)"
        }
    }

    static func affordableCosmeticKeys(in progress: CollectionProgress) -> Set<String> {
        var keys: Set<String> = []
        for item in Cosmetic.all where !progress.owns(item) {
            if case .price(let cost) = item.gate, progress.balance >= cost {
                keys.insert(key(for: item))
            }
        }
        return keys
    }

    mutating func bootstrapIfNeeded(collection: CollectionProgress, career: CareerSummary) {
        guard !initialized else { return }
        initialized = true
        // Seed already-earned history on upgrade so existing players only see
        // dots for newly earned rewards rather than stale pre-1.4.0 history.
        if career.xp > 0 || !career.earned.isEmpty {
            seenAchievements = career.earned
        }
        if collection.completedMissions > 0 {
            seenMissionDay = collection.day
            seenCompletedMissions = collection.completedMissions
        }
    }

    func badges(collection: CollectionProgress, career: CareerSummary, now: Date) -> MenuBadges {
        let seenToday = seenMissionDay == collection.day ? seenCompletedMissions : 0
        let missions = collection.completedMissions > seenToday
        let affordable = Self.affordableCosmeticKeys(in: collection)
        let collectionBadge = !affordable.subtracting(seenAffordable).isEmpty
        let weekUTC = WeeklyChallenge(date: now).weekUTC
        let weekly = weekUTC > seenWeeklyUTC
        let careerBadge = !career.earned.subtracting(seenAchievements).isEmpty
        return MenuBadges(missions: missions, collection: collectionBadge, weekly: weekly, career: careerBadge)
    }

    mutating func markMissionsSeen(collection: CollectionProgress) {
        seenMissionDay = collection.day
        seenCompletedMissions = collection.completedMissions
    }

    mutating func markCollectionSeen(collection: CollectionProgress) {
        let affordable = Self.affordableCosmeticKeys(in: collection)
        seenAffordable.formUnion(affordable)
        // Prune items the player already purchased so the persisted set stays small.
        let owned = Set(Cosmetic.all.filter { collection.owns($0) }.map(Self.key(for:)))
        seenAffordable.subtract(owned)
    }

    mutating func markWeeklySeen(now: Date) {
        seenWeeklyUTC = max(seenWeeklyUTC, WeeklyChallenge(date: now).weekUTC)
    }

    mutating func markCareerSeen(career: CareerSummary) {
        seenAchievements.formUnion(career.earned)
    }
}

struct MenuBadges: Equatable, Sendable {
    let missions: Bool
    let collection: Bool
    let weekly: Bool
    let career: Bool

    static let none = Self(missions: false, collection: false, weekly: false, career: false)
    var any: Bool { missions || collection || weekly || career }
}

enum MenuFeature: String, CaseIterable, Codable, Hashable, Sendable {
    case collection, career, weekly
}

/// Sticky progressive unlock state for main menu sections.
/// Once unlocked, a feature never re-locks, and existing pre-1.4.0 players keep
/// all previously open systems immediately unlocked.
struct MenuUnlockRecord: Codable, Equatable, Sendable {
    static let roundsForCareerAndWeekly = 3

    var initialized = false
    var unlocked: Set<MenuFeature> = []
    var announced: Set<MenuFeature> = []

    func isUnlocked(_ feature: MenuFeature) -> Bool {
        feature == .career || unlocked.contains(feature)
    }

    func hasNewPill(_ feature: MenuFeature) -> Bool {
        feature != .career && unlocked.contains(feature) && !announced.contains(feature)
    }

    var pendingAnnouncements: [MenuFeature] {
        [MenuFeature.collection, .career, .weekly].filter { hasNewPill($0) }
    }

    mutating func bootstrapIfNeeded(existingPlayer: Bool, completedRounds: Int,
                                    collection: CollectionProgress) {
        guard !initialized else {
            evaluate(completedRounds: completedRounds, collection: collection)
            return
        }
        initialized = true
        if existingPlayer {
            unlocked = Set(MenuFeature.allCases)
            announced = Set(MenuFeature.allCases)
            return
        }
        evaluate(completedRounds: completedRounds, collection: collection)
    }

    mutating func evaluate(completedRounds: Int, collection: CollectionProgress) {
        // Collection unlocks after earning the first star; never depend solely
        // on current spendable balance because spent stars still count.
        if collection.stars > 0 || collection.balance > 0 || collection.ownedCount > 0 ||
            collection.missionCount > 0 || collection.bestStreak > 0 {
            unlocked.insert(.collection)
        }
        // Career is always available. Weekly still needs three rounds.
        if completedRounds >= Self.roundsForCareerAndWeekly {
            unlocked.insert(.weekly)
        }
    }

    /// Applies cloud-merged progress after iCloud sync without bypassing the
    /// 3-round Weekly threshold or dismissing pending "New!" intros.
    /// Pass `completedRounds` as the combined local + synced completed round
    /// count once exposed by the career model.
    mutating func unlockFromCloud(completedRounds: Int, collection: CollectionProgress,
                                  suppressNewAnnouncements: Bool = false) {
        let previouslyUnlocked = unlocked
        evaluate(completedRounds: completedRounds, collection: collection)
        if suppressNewAnnouncements {
            let newlyUnlocked = unlocked.subtracting(previouslyUnlocked)
            announced.formUnion(newlyUnlocked)
        }
    }

    mutating func markAnnounced(_ features: [MenuFeature]) {
        announced.formUnion(features)
    }
}

