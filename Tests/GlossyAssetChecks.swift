import Foundation

enum GlossyAssetChecks {
    static func run() {
        let catalog = Set(GlossyAssets.allAssetNames)
        precondition(GlossyAssets.allAssetNames.count == 218,
                     "Expected 218 glossy assets, got \(GlossyAssets.allAssetNames.count)")
        precondition(catalog.count == 218, "Duplicate glossy asset names found")
        precondition(GlossyAssets.allAssetNames.allSatisfy { $0.hasPrefix("Glossy") },
                     "Every glossy asset must start with Glossy")

        for level in 1...100 {
            let expected = [25, 50, 75, 100].last { $0 <= level }
            precondition(CareerSummary.rankLevel(for: level) == expected)
            if let expected { precondition(catalog.contains("GlossyRank\(expected)")) }
            let fraction = CareerSummary.rankFraction(level: level, progress: 0)
            precondition(abs(fraction - Double(level) / 100) < 0.0001)
        }
        precondition(CareerSummary.rankFraction(level: 100, progress: 1) == 1)
        precondition(CareerSummary.rankFraction(level: 49, progress: 0.5) == 0.495)

        // Classic and Satin remain procedural; the other 10 themes × 11 colors = 110 rasters.
        precondition(BlockColor.allCases.count == 11, "Expected 11 block colors")
        var blockNames: Set<String> = []
        for theme in BlockTheme.allCases {
            for color in BlockColor.allCases {
                let asset = GlossyAssets.blockAsset(theme: theme, color: color)
                if theme == .classic || theme == .satin {
                    precondition(asset == nil, "\(theme) must remain procedural, got \(String(describing: asset))")
                } else {
                    guard let name = asset else {
                        preconditionFailure("Missing glossy block asset for \(theme).\(color)")
                    }
                    precondition(catalog.contains(name), "Block asset \(name) missing from catalog")
                    precondition(blockNames.insert(name).inserted, "Duplicate block asset \(name)")
                }
            }
        }
        precondition(blockNames.count == 110, "Expected 110 glossy block assets, got \(blockNames.count)")

        // Every trail, burst, field, achievement badge, weekly event, category, mode, and icon maps cleanly.
        precondition(Set(TrailStyle.allCases.map(\.glossyAsset)).count == 8, "Expected 8 unique trail assets")
        for trail in TrailStyle.allCases {
            precondition(catalog.contains(trail.glossyAsset), "Missing trail asset \(trail.glossyAsset)")
        }

        precondition(Set(BurstStyle.allCases.map(\.glossyAsset)).count == 7, "Expected 7 unique burst assets")
        for burst in BurstStyle.allCases {
            precondition(catalog.contains(burst.glossyAsset), "Missing burst asset \(burst.glossyAsset)")
        }

        precondition(Set(FieldStyle.allCases.map(\.glossyAsset)).count == 7, "Expected 7 unique field assets")
        for field in FieldStyle.allCases {
            precondition(catalog.contains(field.glossyAsset), "Missing field asset \(field.glossyAsset)")
        }

        precondition(CareerBadge.allCases.count == 31, "Expected 31 career badges")
        precondition(Set(CareerBadge.allCases.map(\.glossyAsset)).count == 31, "Expected 31 unique badge assets")
        for badge in CareerBadge.allCases {
            precondition(catalog.contains(badge.glossyAsset), "Missing badge asset \(badge.glossyAsset)")
        }

        for event in WeeklyEvent.allCases {
            precondition(catalog.contains(event.glossyAsset), "Missing event asset \(event.glossyAsset)")
        }
        precondition(Set(WeeklyTier.allCases.map(\.cupAsset)).count == 3)
        precondition(Set(CosmeticCategory.allCases.map(\.glossyAsset)).count == 4)
        for category in CosmeticCategory.allCases {
            precondition(catalog.contains(category.glossyAsset), "Missing category asset \(category.glossyAsset)")
        }
        for mode in GameMode.allCases {
            precondition(catalog.contains(mode.glossyIcon.assetName), "Missing mode asset \(mode.glossyIcon.assetName)")
        }
        precondition(GlossyIcon.allCases.count == 40, "Expected 40 glossy icon cases")

        // Verify shared symbol mapping and intentional system-indicator fallbacks.
        let mappedSymbols = [
            "bolt.fill", "calendar", "infinity", "gearshape.fill", "flame.fill", "star.fill",
            "gift.fill", "icloud.fill", "chart.bar.fill", "lock.fill", "shield.fill", "trophy.fill",
            "play.fill", "pause.fill", "checkmark.circle.fill", "plus", "house.fill", "arrow.clockwise",
            "xmark", "chevron.backward", "arrow.right", "music.note", "speaker.wave.2.fill",
            "bell.fill", "globe", "info.circle.fill", "graduationcap.fill", "gyroscope", "heart.fill",
            "clock", "square.grid.2x2.fill", "sparkles", "hand.raised.fill", "scope",
            "person.crop.circle.fill", "person.2.fill", "mountain.2.fill"
        ]
        for symbol in mappedSymbols {
            guard let resolved = GlossyAssets.asset(forSystemSymbol: symbol) else {
                preconditionFailure("Expected glossy mapping for SF Symbol \(symbol)")
            }
            precondition(catalog.contains(resolved), "Mapped symbol \(symbol) -> \(resolved) not in catalog")
        }
        for fallback in ["iphone", "chevron.up", "chevron.down", "square.and.arrow.up", "exclamationmark.triangle.fill"] {
            precondition(GlossyAssets.asset(forSystemSymbol: fallback) == nil,
                         "System indicator \(fallback) should fall back to SF Symbol")
        }

        // Trimmed block placement inside the 72×72 tile apron (padding = 5 -> face = 62).
        let squareDest = GlossyRasterLayout.blockDestination(trimmedWidth: 130, trimmedHeight: 130,
                                                             tileSide: 72, padding: 5)
        precondition(abs(squareDest.x - 5) < 0.001 && abs(squareDest.y - 5) < 0.001 &&
                     abs(squareDest.width - 62) < 0.001 && abs(squareDest.height - 62) < 0.001,
                     "Square block destination mismatch: \(squareDest)")
        let nearSquare = GlossyRasterLayout.blockDestination(trimmedWidth: 136, trimmedHeight: 130,
                                                             tileSide: 72, padding: 5)
        precondition(nearSquare == squareDest, "Near-square faces should fill the collision area")
        let rectDest = GlossyRasterLayout.blockDestination(trimmedWidth: 140, trimmedHeight: 112,
                                                           tileSide: 72, padding: 5)
        precondition(abs(rectDest.width - 62) < 0.001 && abs(rectDest.height - 49.6) < 0.01 &&
                     abs(rectDest.x - 5) < 0.001 && abs(rectDest.y - 11.2) < 0.01,
                     "Rectangular block destination mismatch: \(rectDest)")
        let fallbackDest = GlossyRasterLayout.blockDestination(trimmedWidth: 0, trimmedHeight: 0,
                                                               tileSide: 72, padding: 5)
        precondition(fallbackDest == squareDest, "Zero-size fallback destination mismatch")

        // Field aspect-fill geometry across exact 9:16, iPad, and tall iPhone canvases.
        let exact = GlossyRasterLayout.aspectFill(sourceWidth: 540, sourceHeight: 960,
                                                  targetWidth: 360, targetHeight: 640)
        precondition(abs(exact.x) < 0.001 && abs(exact.y) < 0.001 &&
                     abs(exact.width - 360) < 0.001 && abs(exact.height - 640) < 0.001,
                     "Exact 9:16 field aspectFill mismatch: \(exact)")
        let ipad = GlossyRasterLayout.aspectFill(sourceWidth: 540, sourceHeight: 960,
                                                 targetWidth: 768, targetHeight: 1024)
        precondition(abs(ipad.x) < 0.001 && abs(ipad.width - 768) < 0.001 &&
                     ipad.height > 1024 && ipad.y < 0,
                     "iPad field aspectFill should crop vertically: \(ipad)")
        let tallPhone = GlossyRasterLayout.aspectFill(sourceWidth: 540, sourceHeight: 960,
                                                      targetWidth: 390, targetHeight: 844)
        precondition(abs(tallPhone.y) < 0.001 && abs(tallPhone.height - 844) < 0.001 &&
                     tallPhone.width > 390 && tallPhone.x < 0,
                     "Tall phone field aspectFill should crop horizontally: \(tallPhone)")

        // Main menu vertical placement across phone, SE, iPad, landscape, and Accessibility sizes.
        let phone = HomeMenuPlacement.compute(width: 393, height: 660,
                                              accessibility: false, optionsVisible: false, hasAnnouncement: false)
        precondition(!phone.wide && phone.topShift > 10 && phone.topShift <= 28 && phone.expandedBottomGap == 0,
                     "Portrait phone placement out of range: \(phone)")

        let phoneExpanded = HomeMenuPlacement.compute(width: 393, height: 660,
                                                      accessibility: false, optionsVisible: true, hasAnnouncement: false)
        precondition(!phoneExpanded.wide && phoneExpanded.expandedBottomGap >= 8 && phoneExpanded.expandedBottomGap <= 12 &&
                     phoneExpanded.topShift >= 0 && phoneExpanded.side * 1.47 + 58 + phoneExpanded.topShift <= 660.1,
                     "Expanded portrait phone must clear dock without clipping: \(phoneExpanded)")

        let seExpanded = HomeMenuPlacement.compute(width: 375, height: 540,
                                                   accessibility: false, optionsVisible: true, hasAnnouncement: false)
        precondition(!seExpanded.wide && seExpanded.side < seExpanded.originalSide &&
                     seExpanded.expandedBottomGap == 10 && seExpanded.topShift >= 0,
                     "Compact iPhone SE expanded placement mismatch: \(seExpanded)")

        let ipadPortrait = HomeMenuPlacement.compute(width: 820, height: 1040,
                                                     accessibility: false, optionsVisible: false, hasAnnouncement: false)
        precondition(!ipadPortrait.wide && ipadPortrait.side == 570 && ipadPortrait.topShift == 28,
                     "iPad portrait placement mismatch: \(ipadPortrait)")

        let landscape = HomeMenuPlacement.compute(width: 844, height: 330,
                                                  accessibility: false, optionsVisible: false, hasAnnouncement: false)
        precondition(landscape.wide && landscape.topShift == 0, "Landscape must not apply vertical topShift")

        let a11y = HomeMenuPlacement.compute(width: 393, height: 660,
                                             accessibility: true, optionsVisible: false, hasAnnouncement: false)
        precondition(!a11y.wide && a11y.topShift == 0, "Accessibility layout must not apply vertical topShift")

        let announced = HomeMenuPlacement.compute(width: 393, height: 660,
                                                  accessibility: false, optionsVisible: false, hasAnnouncement: true)
        precondition(announced.topShift == 0, "Active announcement banner should disable topShift")

        // When executed from the repository root, also verify all 218 imagesets exist in Assets.xcassets.
        let assetsRoot = "TiltFuse/Resources/Assets.xcassets"
        if FileManager.default.fileExists(atPath: assetsRoot) {
            for name in GlossyAssets.allAssetNames {
                let contents = "\(assetsRoot)/\(name).imageset/Contents.json"
                precondition(FileManager.default.fileExists(atPath: contents),
                             "Missing imageset on disk: \(contents)")
            }
        }

        print("PASS glossy arcade assets, raster layout and menu placement")
    }
}
