// Stable within a run. A recycled node always receives a new ID.
struct BlockID: Hashable, Comparable, Sendable, Codable {
    let rawValue: UInt64

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

enum BlockColor: UInt8, CaseIterable, Hashable, Sendable, Codable {
    case mint, coral, violet, honey, blue, rose, green, orange, lime, indigo, ice
}

struct ContactEdge: Hashable, Sendable, Codable {
    let low: BlockID
    let high: BlockID

    init(_ a: BlockID, _ b: BlockID) {
        low = min(a, b)
        high = max(a, b)
    }
}

struct BoardSnapshot: Sendable {
    // Only eligible blocks appear here. Fusing members remain eligible for growth.
    let colors: [BlockID: BlockColor]
    let contacts: Set<ContactEdge>
}

extension BlockColor {
    var symbolName: String {
        switch self {
        case .mint: "drop.fill"
        case .coral: "heart.fill"
        case .violet: "moon.fill"
        case .honey: "star.fill"
        case .blue: "diamond.fill"
        case .rose: "sparkle"
        case .green: "leaf.fill"
        case .orange: "sun.max.fill"
        case .lime: "bolt.fill"
        case .indigo: "hexagon.fill"
        case .ice: "snowflake"
        }
    }

    var darkSymbol: Bool {
        switch self {
        case .mint, .honey, .green, .orange, .lime, .ice: true
        default: false
        }
    }
}
