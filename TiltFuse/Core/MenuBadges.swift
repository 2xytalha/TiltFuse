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
