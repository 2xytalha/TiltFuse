import Foundation

/// Purely cosmetic; never changes BlockColor, collision dimensions or score rules.
enum BlockTheme: String, CaseIterable, Codable, Hashable, Sendable {
    case classic, satin, crystal, neon, jelly

    var starsRequired: Int {
        switch self {
        case .classic: 0
        case .satin: 2
        case .crystal: 5
        case .neon: 9
        case .jelly: 15
        }
    }

    var title: GameText {
        switch self {
        case .classic: .themeClassic
        case .satin: .themeSatin
        case .crystal: .themeCrystal
        case .neon: .themeNeon
        case .jelly: .themeJelly
        }
    }
}

enum MissionMetric: String, Codable, Hashable, Sendable {
    case matches, blocks, specials, combos, rounds

    var title: GameText {
        switch self {
        case .matches: .missionMatches
        case .blocks: .missionBlocks
        case .specials: .missionSpecials
        case .combos: .missionCombos
        case .rounds: .missionRounds
        }
    }
}

struct DailyMission: Identifiable, Equatable, Sendable {
    let metric: MissionMetric
    let target: Int
    var id: MissionMetric { metric }

    /// Three achievable goals, varying by UTC day without affecting the game's RNG.
    static func list(day: UInt64) -> [Self] {
        let rotation = Int(day % 6)
        return [
            rotation.isMultiple(of: 2)
                ? Self(metric: .matches, target: 12 + rotation)
                : Self(metric: .blocks, target: 45 + rotation * 5),
            rotation < 3
                ? Self(metric: .specials, target: 2 + rotation)
                : Self(metric: .combos, target: 5 + rotation),
            Self(metric: .rounds, target: rotation.isMultiple(of: 2) ? 1 : 2)
        ]
    }
}

struct MissionEvent: Sendable {
    let matches: Int
    let blocks: Int
    let specials: Int
    let combos: Int
    let rounds: Int

    static func resolution(sizes: [Int], extra: Int, chain: Int) -> Self {
        let valid = sizes.filter { $0 >= 3 }
        guard !valid.isEmpty else { return Self(matches: 0, blocks: 0, specials: 0, combos: 0, rounds: 0) }
        // Cap the input before adding: the real board contains far fewer nodes.
        let count = valid.reduce(0) { min(10_000, $0 + min(10_000, $1)) }
        return Self(matches: min(10_000, valid.count), blocks: min(10_000, count + min(10_000, max(0, extra))),
                    specials: valid.contains(where: { $0 >= 4 }) ? 1 : 0,
                    combos: chain >= 2 ? 1 : 0, rounds: 0)
    }

    static let finished = Self(matches: 0, blocks: 0, specials: 0, combos: 0, rounds: 1)

    func amount(for metric: MissionMetric) -> Int {
        switch metric {
        case .matches: matches
        case .blocks: blocks
        case .specials: specials
        case .combos: combos
        case .rounds: rounds
        }
    }
}

/// Local-only cosmetic progression. Stars, selected theme and capped mission
/// counters share one Codable record; completing a goal credits exactly once.
struct CollectionProgress: Codable, Equatable, Sendable {
    private(set) var day: UInt64
    private(set) var stars = 0
    private(set) var selected = BlockTheme.classic
    private(set) var counters: [MissionMetric: Int] = [:]

    init(date: Date) { day = DailyChallenge(date: date).dayUTC }

    var missions: [DailyMission] { DailyMission.list(day: day) }
    var theme: BlockTheme { isUnlocked(selected) ? selected : .classic }

    func isUnlocked(_ theme: BlockTheme) -> Bool {
        stars >= theme.starsRequired
    }

    func progress(for mission: DailyMission) -> Int {
        min(mission.target, max(0, counters[mission.metric, default: 0]))
    }

    @discardableResult
    mutating func select(_ theme: BlockTheme) -> Bool {
        guard isUnlocked(theme) else { return false }
        selected = theme
        return true
    }

    mutating func refresh(date: Date) {
        let today = DailyChallenge(date: date).dayUTC
        // Never grant a second set of rewards by rewinding the device date.
        guard today > day else { return }
        day = today
        counters.removeAll()
    }

    @discardableResult
    mutating func record(_ event: MissionEvent, date: Date) -> Int {
        refresh(date: date)
        guard DailyChallenge(date: date).dayUTC == day else { return 0 }
        var earned = 0
        for mission in missions {
            let old = progress(for: mission)
            guard old < mission.target else { continue }
            let next = min(mission.target, old + min(mission.target, max(0, event.amount(for: mission.metric))))
            guard next > old else { continue }
            counters[mission.metric] = next
            if next == mission.target {
                stars = min(1_000_000, max(0, stars) + 1)
                earned += 1
            }
        }
        return earned
    }

    /// Treat incompatible local data as absent; preserve all other save keys.
    static func decode(_ data: Data?, date: Date) -> Self {
        guard let data, var decoded = try? JSONDecoder().decode(Self.self, from: data),
              (0...1_000_000).contains(decoded.stars),
              decoded.day >= 10_000_101, decoded.day <= 99_991_231 else { return Self(date: date) }
        let goals = Dictionary(uniqueKeysWithValues: decoded.missions.map { ($0.metric, $0.target) })
        guard decoded.counters.allSatisfy({ key, value in
            guard let target = goals[key] else { return false }
            return (0...target).contains(value)
        }) else { return Self(date: date) }
        decoded.selected = decoded.theme
        decoded.refresh(date: date)
        return decoded
    }
}
