import SwiftUI
import UIKit

/// Centralized SwiftUI component for pre-baked Glossy Arcade raster icons.
/// Always preserves original colored artwork without template tinting, and falls
/// back safely to an SF Symbol only when a rare system indicator has no raster asset.
struct GlossyArtImage: View {
    private let assetName: String?
    private let fallbackSymbol: String?
    let size: CGFloat

    init(_ icon: GlossyIcon, size: CGFloat = 24, fallbackSymbol: String? = nil) {
        self.assetName = icon.assetName
        self.fallbackSymbol = fallbackSymbol
        self.size = size
    }

    init(asset: String, size: CGFloat = 24, fallbackSymbol: String? = nil) {
        self.assetName = asset
        self.fallbackSymbol = fallbackSymbol
        self.size = size
    }

    init(symbol: String, size: CGFloat = 24) {
        self.assetName = GlossyAssets.asset(forSystemSymbol: symbol)
        self.fallbackSymbol = symbol
        self.size = size
    }

    var body: some View {
        if let assetName, Self.hasAsset(named: assetName) {
            Image(assetName)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
        } else if let fallbackSymbol {
            Image(systemName: fallbackSymbol)
                .font(.system(size: max(12, size * 0.76), weight: .bold, design: .rounded))
                .frame(width: size, height: size)
        }
    }

    private static func hasAsset(named name: String) -> Bool {
        if UIImage(named: name) != nil { return true }
        #if DEBUG
        assertionFailure("Missing Glossy Arcade UI asset: \(name)")
        #endif
        return false
    }
}

/// Inline Glossy Arcade artwork paired with crisp rounded text, replacing
/// monochrome SF Symbol labels across menus, cards, and HUD pills.
struct GlossyLabel: View {
    let title: String
    private let assetName: String?
    private let fallbackSymbol: String?
    let iconSize: CGFloat
    let spacing: CGFloat

    init(_ title: String, icon: GlossyIcon, iconSize: CGFloat = 18, spacing: CGFloat = 6) {
        self.title = title
        self.assetName = icon.assetName
        self.fallbackSymbol = nil
        self.iconSize = iconSize
        self.spacing = spacing
    }

    init(_ title: String, asset: String, fallbackSymbol: String? = nil,
         iconSize: CGFloat = 18, spacing: CGFloat = 6) {
        self.title = title
        self.assetName = asset
        self.fallbackSymbol = fallbackSymbol
        self.iconSize = iconSize
        self.spacing = spacing
    }

    init(_ title: String, symbol: String, iconSize: CGFloat = 18, spacing: CGFloat = 6) {
        self.title = title
        self.assetName = GlossyAssets.asset(forSystemSymbol: symbol)
        self.fallbackSymbol = symbol
        self.iconSize = iconSize
        self.spacing = spacing
    }

    var body: some View {
        HStack(spacing: spacing) {
            if let assetName {
                GlossyArtImage(asset: assetName, size: iconSize, fallbackSymbol: fallbackSymbol)
                    .accessibilityHidden(true)
            } else if let fallbackSymbol {
                GlossyArtImage(symbol: fallbackSymbol, size: iconSize)
                    .accessibilityHidden(true)
            }
            Text(title)
        }
    }
}
