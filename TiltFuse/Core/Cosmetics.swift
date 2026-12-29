import Foundation

// Stable identifiers are part of the save format. They never affect the board's
// palette, geometry, timers or randomness.
enum BlockTheme: String, CaseIterable, Codable, Hashable, Sendable {
    case classic, satin, crystal, neon, jelly, aurora
    case obsidian, pearl, hologram, opal, prism, crown

    var starsRequired: Int? {
        if case let .earned(value) = Cosmetic.block(self).gate { return value }
        return nil
    }
}

enum TrailStyle: String, CaseIterable, Codable, Hashable, Sendable {
    case classic, rainbow, comet, electric, borealis, pulse, slipstream, solar
}

enum BurstStyle: String, CaseIterable, Codable, Hashable, Sendable {
    case classic, confetti, supernova, crystal, lotus, fireworks, corona
}

enum FieldStyle: String, CaseIterable, Codable, Hashable, Sendable {
    case classic, ocean, sunset, sakura, orbit, twilight, palace
}

enum MusicPack: String, CaseIterable, Codable, Sendable {
    case classic, marimba, orbit
    var resource: String { self == .classic ? "bgm-32s" : rawValue }
}

enum SoundPack: String, CaseIterable, Codable, Sendable {
    case classic, bubble, wood
    var resource: String { self == .classic ? "glass" : rawValue }
}

enum CosmeticCategory: CaseIterable, Hashable, Sendable {
    case blocks, trails, bursts, fields, music, sounds
    // The retired audio cases can still occur in pre-release purchase receipts.
    static let allCases: [Self] = [.blocks, .trails, .bursts, .fields]

    var symbol: String {
        switch self {
        case .blocks: "square.grid.2x2.fill"
        case .trails: "wind"
        case .bursts: "sparkles"
        case .fields: "mountain.2.fill"
        case .music: "music.note"
        case .sounds: "waveform"
        }
    }

    var items: [Cosmetic] {
        switch self {
        case .blocks: BlockTheme.allCases.map(Cosmetic.block)
        case .trails: TrailStyle.allCases.map(Cosmetic.trail)
        case .bursts: BurstStyle.allCases.map(Cosmetic.burst)
        case .music: MusicPack.allCases.map(Cosmetic.music)
        case .sounds: SoundPack.allCases.map(Cosmetic.sound)
        case .fields: FieldStyle.allCases.map(Cosmetic.field)
        }
    }
}

enum Cosmetic: Hashable, Codable, Sendable {
    case block(BlockTheme)
    case trail(TrailStyle)
    case burst(BurstStyle)
    case field(FieldStyle)
    case music(MusicPack)
    case sound(SoundPack)

    enum Gate: Equatable, Sendable {
        case earned(Int), price(Int), streak(Int), event(Int)
    }

    static let all = CosmeticCategory.allCases.flatMap(\.items)
    static let weeklyRewards: [Cosmetic] = [
        .field(.orbit), .block(.prism), .trail(.pulse),
        .field(.twilight), .trail(.slipstream), .burst(.fireworks)
    ]
    static func weekly(_ index: Int) -> Cosmetic {
        weeklyRewards[weeklyRewards.indices.contains(index) ? index : 0]
    }

    var category: CosmeticCategory {
        switch self {
        case .block: .blocks
        case .trail: .trails
        case .burst: .bursts
        case .field: .fields
        case .music: .music
        case .sound: .sounds
        }
    }

    // Store prices in the journal at purchase time. Rebalancing the catalog
    // in a later version must never change an existing player's balance.
    var gate: Gate {
        switch self {
        case .block(.classic), .trail(.classic), .burst(.classic), .field(.classic): .earned(0)
        case .music(.classic), .sound(.classic): .earned(0)
        case .music(.marimba), .music(.orbit): .price(25)
        case .sound(.bubble), .sound(.wood): .price(12)
        case .block(.satin): .earned(2)
        case .block(.crystal): .earned(5)
        case .block(.neon): .earned(9)
        case .block(.jelly): .earned(15)
        case .block(.aurora): .streak(7)
        case .trail(.borealis): .streak(14)
        case .block(.opal): .streak(30)
        case .burst(.lotus): .streak(60)
        case .block(.crown), .trail(.solar), .burst(.corona), .field(.palace): .streak(100)
        case .trail(.rainbow), .burst(.confetti), .field(.ocean): .price(20)
        case .block(.obsidian), .trail(.comet), .field(.sunset): .price(35)
        case .block(.pearl), .trail(.electric), .burst(.crystal): .price(60)
        case .block(.hologram), .burst(.supernova), .field(.sakura): .price(100)
        case .field(.orbit): .event(0)
        case .block(.prism): .event(1)
        case .trail(.pulse): .event(2)
        case .field(.twilight): .event(3)
        case .trail(.slipstream): .event(4)
        case .burst(.fireworks): .event(5)
        }
    }
}
