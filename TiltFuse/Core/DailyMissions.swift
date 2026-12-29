import Foundation

enum MissionMetric: String, Codable, Hashable, Sendable {
    case matches, blocks, specials, combos, rounds
    case crosses, peak, endlessBlocks, blitzCombos, dailyMatches, clears
}

struct DailyMission: Identifiable, Equatable, Sendable {
    let metric: MissionMetric
    let target: Int
    let reward: Int
    var id: MissionMetric { metric }

    // The day controls the goals, separately from the Daily Seed generator.
    static func list(day: UInt64) -> [Self] {
        let index = Int(day % 6)
        let easy: [(MissionMetric, Int)] = [(.blocks, 30), (.matches, 10), (.rounds, 1)]
        let medium: [(MissionMetric, Int)] = [(.crosses, 5), (.blitzCombos, 6), (.endlessBlocks, 85),
                                             (.dailyMatches, 8), (.specials, 5), (.combos, 12)]
        let hard: [(MissionMetric, Int)] = [(.peak, 6), (.clears, 2), (.peak, 6), (.clears, 3)]
        let goals = [easy[index % easy.count], medium[index], hard[Int(day % UInt64(hard.count))]]
        return goals.enumerated().map { offset, goal in
            Self(metric: goal.0, target: goal.1, reward: offset + 1)
        }
    }

    // Translate partial v1 counters to the same difficulty slot on upgrade.
    // Completed slots remain complete, including when the metric has changed.
    static func original(day: UInt64) -> [Self] {
        let rotation = Int(day % 6)
        return [
            rotation.isMultiple(of: 2)
                ? Self(metric: .matches, target: 12 + rotation, reward: 1)
                : Self(metric: .blocks, target: 45 + rotation * 5, reward: 1),
            rotation < 3
                ? Self(metric: .specials, target: 2 + rotation, reward: 1)
                : Self(metric: .combos, target: 5 + rotation, reward: 1),
            Self(metric: .rounds, target: rotation.isMultiple(of: 2) ? 1 : 2, reward: 1)
        ]
    }
}

struct MissionEvent: Sendable {
    let matches: Int
    let blocks: Int
    let specials: Int
    let combos: Int
    let rounds: Int
    let crosses: Int
    let clears: Int
    let peak: Int
    let mode: GameMode

    static func resolution(sizes: [Int], extra: Int, chain: Int, mode: GameMode = .endless) -> Self {
        var matches = 0, blocks = 0, crosses = 0, clears = 0
        for size in sizes where size >= 3 {
            matches = min(10_000, matches + 1)
            blocks = min(10_000, blocks + min(10_000, size))
            if size == 4 { crosses = min(10_000, crosses + 1) }
            if size >= 5 { clears = 1 }
        }
        if matches > 0 { blocks = min(10_000, blocks + min(10_000, max(0, extra))) }
        return Self(matches: matches, blocks: blocks, specials: crosses + clears > 0 ? 1 : 0,
                    combos: matches > 0 && chain >= 2 ? 1 : 0, rounds: 0, crosses: crosses,
                    clears: clears, peak: matches > 0 ? max(0, chain) : 0, mode: mode)
    }

    static let finished = Self(matches: 0, blocks: 0, specials: 0, combos: 0, rounds: 1,
                               crosses: 0, clears: 0, peak: 0, mode: .endless)

    func amount(for metric: MissionMetric) -> Int {
        switch metric {
        case .matches: matches
        case .blocks: blocks
        case .specials: specials
        case .combos: combos
        case .rounds: rounds
        case .crosses: crosses
        case .clears: clears
        case .peak: peak
        case .endlessBlocks: mode == .endless ? blocks : 0
        case .blitzCombos: mode == .blitz ? combos : 0
        case .dailyMatches: mode == .daily ? matches : 0
        }
    }
}

/// Additional coin goals have independent receipts. The three legacy slots keep their original meaning.
enum ArcadeMission: Int, CaseIterable, Identifiable, Sendable {
    case chain, beat, merge
    var id: Int { rawValue }
    var mask: UInt8 { 1 << rawValue }
    func target(_ day: UInt64) -> Int {
        let rotation = Int(day % 3)
        switch self {
        case .chain: return [1,2,1][rotation]
        case .beat: return [3,4,5][rotation]
        case .merge: return [16,20,24][rotation]
        }
    }

    func label(_ l: GameLanguage) -> String {
        switch self {
        case .chain: l.localizedArcade("Win levels","Bölüm kazan","Gana niveles","Level gewinnen","Gagne des niveaux","ステージをクリア","Vença fases")
        case .beat: l.localizedArcade("Clear rows or columns","Satır veya sütun temizle","Elimina filas o columnas","Reihen oder Spalten räumen","Efface des lignes ou colonnes","行か列を消す","Limpe linhas ou colunas")
        case .merge: l.localizedArcade("Merge pairs","Sayı çiftlerini birleştir","Fusiona parejas","Paare verbinden","Fusionne des paires","ペアを合体","Junte pares")
        }
    }
}
