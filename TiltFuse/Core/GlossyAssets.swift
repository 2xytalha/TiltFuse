import Foundation

/// Exhaustive catalog of the 218 pre-baked Glossy Arcade raster assets.
/// Classic and Satin block themes intentionally remain procedural and return nil.
enum GlossyIcon: String, CaseIterable, Hashable, Sendable {
    case blitz = "GlossyIconBlitz"
    case daily = "GlossyIconDaily"
    case endless = "GlossyIconEndless"
    case weeklyButton = "GlossyWeeklyButton"
    case gear = "GlossyIconGear"
    case flame = "GlossyIconFlame"
    case coin = "GlossyIconCoin"
    case controls = "GlossyIconControls"
    case star = "GlossyIconStar"
    case gift = "GlossyIconGift"
    case cloudSync = "GlossyIconCloudSync"
    case stats = "GlossyIconStats"
    case lock = "GlossyIconLock"
    case shield = "GlossyIconShield"
    case trophy = "GlossyIconTrophy"
    case play = "GlossyIconPlay"
    case pause = "GlossyIconPause"
    case check = "GlossyIconCheck"
    case plus = "GlossyIconPlus"
    case home = "GlossyIconHome"
    case refresh = "GlossyIconRefresh"
    case close = "GlossyIconClose"
    case back = "GlossyIconBack"
    case next = "GlossyIconNext"
    case music = "GlossyIconMusic"
    case speaker = "GlossyIconSpeaker"
    case bell = "GlossyIconBell"
    case globe = "GlossyIconGlobe"
    case info = "GlossyIconInfo"
    case tutorial = "GlossyIconTutorial"
    case gyroscope = "GlossyIconGyroscope"
    case heart = "GlossyIconHeart"
    case clock = "GlossyIconClock"
    case collection = "GlossyIconCollection"
    case sparkles = "GlossyIconSparkles"
    case privacy = "GlossyIconPrivacy"
    case scope = "GlossyIconScope"
    case profile = "GlossyIconProfile"
    case friends = "GlossyIconFriends"
    case field = "GlossyIconField"

    var assetName: String { rawValue }
}

enum GlossyAssets {
    static func blockThemeToken(_ theme: BlockTheme) -> String? {
        switch theme {
        case .classic, .satin: nil
        case .crystal: "Crystal"
        case .neon: "Neon"
        case .jelly: "Jelly"
        case .aurora: "Aurora"
        case .obsidian: "Obsidian"
        case .pearl: "Pearl"
        case .hologram: "Hologram"
        case .opal: "Opal"
        case .prism: "Prism"
        case .crown: "Crown"
        }
    }

    // BlockColor uses UInt8 rawValue, so map explicitly to preserve exact asset names.
    static func blockColorToken(_ color: BlockColor) -> String {
        switch color {
        case .mint: "Mint"
        case .coral: "Coral"
        case .violet: "Violet"
        case .honey: "Honey"
        case .blue: "Blue"
        case .rose: "Rose"
        case .green: "Green"
        case .orange: "Orange"
        case .lime: "Lime"
        case .indigo: "Indigo"
        case .ice: "Ice"
        }
    }

    static func blockAsset(theme: BlockTheme, color: BlockColor) -> String? {
        guard let themeToken = blockThemeToken(theme) else { return nil }
        return "GlossyBlock\(themeToken)\(blockColorToken(color))"
    }

    /// Maps legacy SF Symbol names used by shared menu components onto Glossy Arcade artwork.
    /// Returns nil only for rare system-context indicators that intentionally keep a system symbol fallback.
    static func asset(forSystemSymbol symbol: String) -> String? {
        switch symbol {
        case "bolt.fill": GlossyIcon.blitz.assetName
        case "calendar": GlossyIcon.daily.assetName
        case "infinity": GlossyIcon.endless.assetName
        case "gearshape.fill": GlossyIcon.gear.assetName
        case "flame.fill": GlossyIcon.flame.assetName
        case "star.fill", "star.circle.fill": GlossyIcon.star.assetName
        case "gift.fill": GlossyIcon.gift.assetName
        case "icloud.fill": GlossyIcon.cloudSync.assetName
        case "chart.bar.fill": GlossyIcon.stats.assetName
        case "lock.fill": GlossyIcon.lock.assetName
        case "shield.fill", "shield": GlossyIcon.shield.assetName
        case "trophy.fill", "medal.fill", "crown.fill", "flag.checkered", "flag.fill": GlossyIcon.trophy.assetName
        case "play.fill": GlossyIcon.play.assetName
        case "pause.fill": GlossyIcon.pause.assetName
        case "checkmark", "checkmark.circle", "checkmark.circle.fill", "checkmark.seal.fill", "seal.fill":
            GlossyIcon.check.assetName
        case "plus": GlossyIcon.plus.assetName
        case "house.fill": GlossyIcon.home.assetName
        case "arrow.clockwise", "arrow.triangle.2.circlepath": GlossyIcon.refresh.assetName
        case "xmark": GlossyIcon.close.assetName
        case "chevron.backward", "chevron.left", "arrow.left": GlossyIcon.back.assetName
        case "arrow.right": GlossyIcon.next.assetName
        case "music.note": GlossyIcon.music.assetName
        case "speaker.wave.2.fill", "waveform": GlossyIcon.speaker.assetName
        case "bell.fill", "bell.badge.fill": GlossyIcon.bell.assetName
        case "globe": GlossyIcon.globe.assetName
        case "info.circle.fill": GlossyIcon.info.assetName
        case "graduationcap.fill": GlossyIcon.tutorial.assetName
        case "gyroscope": GlossyIcon.gyroscope.assetName
        case "heart.fill", "heart.slash.fill": GlossyIcon.heart.assetName
        case "clock", "timer": GlossyIcon.clock.assetName
        case "square.grid.2x2.fill": GlossyIcon.collection.assetName
        case "checklist": "DockMissions"
        case "sparkles", "sparkle": GlossyIcon.sparkles.assetName
        case "hand.raised.fill": GlossyIcon.privacy.assetName
        case "scope": GlossyIcon.scope.assetName
        case "person.crop.circle.fill", "person.crop.circle.badge.checkmark", "person.fill":
            GlossyIcon.profile.assetName
        case "person.2.fill": GlossyIcon.friends.assetName
        case "mountain.2.fill": GlossyIcon.field.assetName
        case "moon.stars.fill": WeeklyEvent.zeroGravity.glossyAsset
        case "rainbow": WeeklyEvent.rainbowRush.glossyAsset
        case "link": WeeklyEvent.comboMadness.glossyAsset
        case "wind": WeeklyEvent.speedStorm.glossyAsset
        default: nil
        }
    }

    static let allAssetNames: [String] = {
        var names: [String] = []
        var seen: Set<String> = []
        func appendUnique(_ name: String) {
            if seen.insert(name).inserted { names.append(name) }
        }
        for level in CareerSummary.frameLevels { appendUnique("GlossyRank\(level)") }
        for category in CosmeticCategory.allCases { appendUnique(category.glossyAsset) }
        for tier in WeeklyTier.allCases { appendUnique(tier.cupAsset) }
        for icon in GlossyIcon.allCases { appendUnique(icon.assetName) }
        for event in WeeklyEvent.allCases { appendUnique(event.glossyAsset) }
        for badge in CareerBadge.allCases { appendUnique(badge.glossyAsset) }
        for theme in BlockTheme.allCases {
            for color in BlockColor.allCases {
                if let name = blockAsset(theme: theme, color: color) { appendUnique(name) }
            }
        }
        for trail in TrailStyle.allCases { appendUnique(trail.glossyAsset) }
        for burst in BurstStyle.allCases { appendUnique(burst.glossyAsset) }
        for field in FieldStyle.allCases { appendUnique(field.glossyAsset) }
        return names
    }()
}

extension GameMode {
    var glossyIcon: GlossyIcon {
        switch self {
        case .blitz: .blitz
        case .daily: .daily
        case .endless: .endless
        case .weekly: .trophy
        }
    }
}

extension TrailStyle {
    var glossyAsset: String {
        switch self {
        case .classic: "GlossyTrailClassic"
        case .rainbow: "GlossyTrailRainbow"
        case .comet: "GlossyTrailComet"
        case .electric: "GlossyTrailElectric"
        case .borealis: "GlossyTrailBorealis"
        case .pulse: "GlossyTrailPulse"
        case .slipstream: "GlossyTrailSlipstream"
        case .solar: "GlossyTrailSolar"
        }
    }
}

extension BurstStyle {
    var glossyAsset: String {
        switch self {
        case .classic: "GlossyBurstClassic"
        case .confetti: "GlossyBurstConfetti"
        case .supernova: "GlossyBurstSupernova"
        case .crystal: "GlossyBurstCrystal"
        case .lotus: "GlossyBurstLotus"
        case .fireworks: "GlossyBurstFireworks"
        case .corona: "GlossyBurstCorona"
        }
    }
}

extension FieldStyle {
    var glossyAsset: String {
        switch self {
        case .classic: "GlossyFieldClassic"
        case .ocean: "GlossyFieldOcean"
        case .sunset: "GlossyFieldSunset"
        case .sakura: "GlossyFieldSakura"
        case .orbit: "GlossyFieldOrbit"
        case .twilight: "GlossyFieldTwilight"
        case .palace: "GlossyFieldPalace"
        }
    }
}

extension CosmeticCategory {
    var glossyAsset: String {
        switch self {
        case .blocks: "GlossyCategoryBlocks"
        case .trails: "GlossyCategoryTrails"
        case .bursts: "GlossyCategoryBursts"
        case .music: GlossyIcon.music.assetName
        case .sounds: GlossyIcon.speaker.assetName
        case .fields: GlossyIcon.field.assetName
        }
    }
}

extension WeeklyEvent {
    var glossyAsset: String {
        switch self {
        case .zeroGravity: "GlossyEventZeroGravity"
        case .rainbowRush: "GlossyEventRainbowRush"
        case .comboMadness: "GlossyEventComboMadness"
        case .oneLife: GlossyIcon.heart.assetName
        case .speedStorm: "GlossyEventSpeedStorm"
        case .bombFestival: "GlossyEventBombFestival"
        }
    }
}

extension CareerBadge {
    var glossyAsset: String {
        switch self {
        case .firstRush: "GlossyBadgeFirstRush"
        case .chainReaction: "GlossyBadgeChainReaction"
        case .unstoppable: "GlossyBadgeUnstoppable"
        case .blastOff: "GlossyBadgeBlastOff"
        case .crossfire: "GlossyBadgeCrossfire"
        case .cleanSweep: "GlossyBadgeCleanSweep"
        case .starfall: "GlossyBadgeStarfall"
        case .breaker: "GlossyBadgeBreaker"
        case .demolition: "GlossyBadgeDemolition"
        case .highRoller: "GlossyBadgeHighRoller"
        case .millionaire: "GlossyBadgeMillionaire"
        case .survivor: "GlossyBadgeSurvivor"
        case .overdrive: "GlossyBadgeOverdrive"
        case .speedDemon: "GlossyBadgeSpeedDemon"
        case .extraTime: "GlossyBadgeExtraTime"
        case .perfectDay: "GlossyBadgePerfectDay"
        case .dedicated: "GlossyBadgeDedicated"
        case .allRounder: "GlossyBadgeAllRounder"
        case .collector: "GlossyBadgeCollector"
        case .trendsetter: "GlossyBadgeTrendsetter"
        case .regular: "GlossyBadgeRegular"
        case .taskmaster: "GlossyBadgeTaskmaster"
        case .sevenStars: "GlossyBadgeSevenStars"
        case .personalBest: "GlossyBadgePersonalBest"
        case .chainTen: "GlossyBadgeChainTen"
        case .chainMaster: "GlossyBadgeChainMaster"
        case .beatThousand: "GlossyBadgeBeatThousand"
        case .beatMaster: "GlossyBadgeBeatMaster"
        case .mergeRank: "GlossyBadgeMergeRank"
        case .mergeCrown: "GlossyBadgeMergeCrown"
        case .rushLegend: "GlossyBadgeRushLegend"
        }
    }
}

/// Pure geometry helpers for aligning trimmed pre-baked block rasters inside
/// the transparent apron and aspect-filling field backdrops across iPhone/iPad.
enum GlossyRasterLayout {
    struct Rect: Equatable, Sendable {
        let x: Double
        let y: Double
        let width: Double
        let height: Double
    }

    /// Fits a trimmed artwork bounding box centered inside the tile face rect
    /// (`tileSide - 2 * padding`) so every theme aligns identically with the
    /// physical collision body and fuse outline.
    static func blockDestination(trimmedWidth: Double, trimmedHeight: Double,
                                 tileSide: Double, padding: Double) -> Rect {
        let face = max(1, tileSide - 2 * padding)
        guard trimmedWidth > 0, trimmedHeight > 0 else {
            return Rect(x: padding, y: padding, width: face, height: face)
        }
        // Minor deviations in baked square faces should not shrink the collision edge.
        if min(trimmedWidth, trimmedHeight) >= max(trimmedWidth, trimmedHeight) * 0.94 {
            return Rect(x: padding, y: padding, width: face, height: face)
        }
        let scale = face / max(trimmedWidth, trimmedHeight)
        let width = trimmedWidth * scale
        let height = trimmedHeight * scale
        return Rect(x: (tileSide - width) / 2, y: (tileSide - height) / 2,
                    width: width, height: height)
    }

    /// Computes a centered aspect-fill destination rect so field artwork fills
    /// any target canvas without stretching or letterboxing.
    static func aspectFill(sourceWidth: Double, sourceHeight: Double,
                           targetWidth: Double, targetHeight: Double) -> Rect {
        guard sourceWidth > 0, sourceHeight > 0, targetWidth > 0, targetHeight > 0 else {
            return Rect(x: 0, y: 0, width: max(0, targetWidth), height: max(0, targetHeight))
        }
        let scale = max(targetWidth / sourceWidth, targetHeight / sourceHeight)
        let width = sourceWidth * scale
        let height = sourceHeight * scale
        return Rect(x: (targetWidth - width) / 2, y: (targetHeight - height) / 2,
                    width: width, height: height)
    }
}

/// Pure vertical placement helper for the main lobby composition. Preserves the
/// existing wordmark and ModeStack proportions while nudging portrait layouts
/// gently downward and keeping an 8–12 pt gap above LobbyDock when Endless save
/// actions expand.
struct HomeMenuPlacement: Equatable, Sendable {
    let wide: Bool
    let originalSide: Double
    let expandedFit: Double
    let side: Double
    let topShift: Double
    let expandedBottomGap: Double

    static func compute(width: Double, height: Double,
                        accessibility: Bool, optionsVisible: Bool,
                        hasAnnouncement: Bool) -> Self {
        let w = max(0, width)
        let h = max(0, height)
        let wide = w > h * 1.25 && w > 610 && !accessibility
        let availableWidth = w * (wide ? 0.49 : 0.98)
        let originalSide = min(availableWidth,
                               max(min(availableWidth, 305), h * (wide ? 0.94 : 0.68)),
                               570)
        let expandedFit = max(min(availableWidth, 270),
                              (h - 68) / (wide ? 1.0 : 1.47))
        let side = optionsVisible ? min(originalSide, expandedFit) : originalSide
        let expandedBottomGap = optionsVisible ? 10.0 : 0.0

        guard !wide, !accessibility, !hasAnnouncement else {
            return Self(wide: wide, originalSide: originalSide, expandedFit: expandedFit,
                        side: side, topShift: 0, expandedBottomGap: expandedBottomGap)
        }
        let contentHeight = side * 1.47 + (optionsVisible ? 58.0 : 0.0)
        let slack = max(0, h - contentHeight)
        let desired = min(28.0, slack * 0.34)
        // Never push content below the safe bottom clearance when expanded.
        let maxShift = optionsVisible ? max(0, slack / 2.0) : max(0, slack * 0.42)
        let topShift = min(desired, maxShift)
        return Self(wide: wide, originalSide: originalSide, expandedFit: expandedFit,
                    side: side, topShift: topShift, expandedBottomGap: expandedBottomGap)
    }
}

extension WeeklyTier {
    var cupAsset: String {
        switch self {
        case .bronze: "GlossyCupBronze"
        case .silver: "GlossyCupSilver"
        case .gold: "GlossyCupGold"
        }
    }
}
