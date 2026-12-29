import CoreGraphics
import Foundation
import SpriteKit
import UIKit

/// Rasterize artwork once at display resolution. The transparent apron lets
/// the rim glow extend past the face without changing its collision geometry.
@MainActor
enum ArcadeTextures {
    private static let padding: CGFloat = 5
    private static let faceSide = CGFloat(BlockLayout.side - 2 * BlockLayout.faceInset)
    static let tileSide = faceSide + 2 * padding
    private static let tileSize = CGSize(width: tileSide, height: tileSide)
    private static let tileRect = CGRect(origin: .zero, size: tileSize).insetBy(dx: padding, dy: padding)
    private struct TileKey: Hashable {
        let color: BlockColor
        let theme: BlockTheme
        let symbols: Bool
    }
    private struct TileArt {
        let texture: SKTexture
        let image: UIImage
    }
    // Bounded by the catalog × eleven colors. Preview and scene share the same raster.
    private static var tiles: [TileKey: TileArt] = [:]
    private static var backdrop: (size: CGSize, style: FieldStyle, texture: SKTexture)?

    static func tile(_ color: BlockColor, theme: BlockTheme, symbols: Bool = false) -> SKTexture {
        artwork(color, theme: theme, symbols: symbols).texture
    }

    static func tileImage(_ color: BlockColor, theme: BlockTheme, symbols: Bool = false) -> UIImage {
        artwork(color, theme: theme, symbols: symbols).image
    }

    private static func artwork(_ color: BlockColor, theme: BlockTheme, symbols: Bool) -> TileArt {
        let key = TileKey(color: color, theme: theme, symbols: symbols)
        if let cached = tiles[key] { return cached }
        let tint = BlockNode.tint(color)
        let image = raster(size: tileSize, scale: 3) { context in
            if symbols, let base = artwork(color, theme: theme, symbols: false).image.cgImage {
                context.draw(base, in: CGRect(origin: .zero, size: tileSize))
                drawSymbol(context, color: color)
                return
            }
            if let assetName = GlossyAssets.blockAsset(theme: theme, color: color) {
                if let source = UIImage(named: assetName)?.cgImage {
                    let trimmed = trimmedBlock(source)
                    let dest = GlossyRasterLayout.blockDestination(
                        trimmedWidth: Double(trimmed.width),
                        trimmedHeight: Double(trimmed.height),
                        tileSide: Double(tileSide),
                        padding: Double(padding)
                    )
                    context.interpolationQuality = .high
                    context.draw(trimmed, in: CGRect(x: dest.x, y: dest.y,
                                                     width: dest.width, height: dest.height))
                    return
                }
                #if DEBUG
                assertionFailure("Missing Glossy Arcade block asset: \(assetName)")
                #endif
            }
            if theme != .classic {
                drawAlternate(context, tint: tint, theme: theme)
                return
            }
            let rim = rounded(tileRect, radius: 12)
            context.saveGState()
            context.setShadow(offset: .zero, blur: 9, color: tint.withAlphaComponent(0.45).cgColor)
            context.addPath(rim)
            context.setFillColor(tint.cgColor)
            context.fillPath()
            context.restoreGState()

            // Light catches the upper bevel. The recessed lower lip stays saturated.
            context.saveGState()
            context.addPath(rim)
            context.clip()
            shade(context, in: tileRect, colors: [
                .white.withAlphaComponent(0.72), .white.withAlphaComponent(0.08),
                .black.withAlphaComponent(0.13), .black.withAlphaComponent(0.46)
            ])
            context.restoreGState()
            stroke(context, rim, color: .white.withAlphaComponent(0.28), width: 0.8)

            let top = tileRect.insetBy(dx: 4, dy: 5).offsetBy(dx: 0, dy: 1.5)
            let face = rounded(top, radius: 8.5)
            context.saveGState()
            context.addPath(face)
            context.clip()
            context.setFillColor(tint.cgColor)
            context.fill(top)
            shade(context, in: top, colors: [
                .white.withAlphaComponent(0.30), .white.withAlphaComponent(0.03),
                .black.withAlphaComponent(0.10)
            ])

            // Curved reflection on the upper face, plus a small specular glint.
            let gloss = CGMutablePath()
            gloss.move(to: CGPoint(x: top.minX, y: top.midY))
            gloss.addQuadCurve(to: CGPoint(x: top.maxX, y: top.maxY - 12),
                               control: CGPoint(x: top.midX + 4, y: top.midY - 3))
            gloss.addLine(to: CGPoint(x: top.maxX, y: top.maxY))
            gloss.addLine(to: CGPoint(x: top.minX, y: top.maxY))
            gloss.closeSubpath()
            context.addPath(gloss)
            context.setFillColor(SKColor.white.withAlphaComponent(0.105).cgColor)
            context.fillPath()
            let glint = CGRect(x: top.minX + 6, y: top.maxY - 6, width: 15, height: 2.3)
            context.addPath(rounded(glint, radius: 1.15))
            context.setFillColor(SKColor.white.withAlphaComponent(0.68).cgColor)
            context.fillPath()
            context.restoreGState()
            stroke(context, face, color: .white.withAlphaComponent(0.32), width: 0.9)
        }
        guard let image else { return TileArt(texture: clearPixel, image: UIImage()) }
        let texture = SKTexture(cgImage: image)
        texture.filteringMode = .linear
        let artwork = TileArt(texture: texture, image: UIImage(cgImage: image, scale: 3, orientation: .up))
        tiles[key] = artwork
        return artwork
    }

    static func clearCache(keeping theme: BlockTheme, symbols: Bool) {
        tiles = tiles.filter { $0.key.theme == theme && $0.key.symbols == symbols }
        backdrop = nil
    }

    // Opposite-colored outlines keep every mark readable on every material.
    private static func drawSymbol(_ c: CGContext, color: BlockColor) {
        let path = CGMutablePath()
        let center = CGPoint(x: tileRect.midX, y: tileRect.midY)
        let r = tileRect.width * 0.22
        func polygon(_ sides: Int, rotation: CGFloat = .pi / 2, inner: CGFloat? = nil) {
            let count = inner == nil ? sides : sides * 2
            for i in 0..<count {
                let a = rotation + CGFloat(i) * 2 * .pi / CGFloat(count)
                let radius = i.isMultiple(of: 2) ? r : inner ?? r
                let point = CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius)
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.closeSubpath()
        }
        func line(_ x: CGFloat, _ y: CGFloat, _ x2: CGFloat, _ y2: CGFloat) {
            path.move(to: .init(x: center.x + x*r, y: center.y + y*r))
            path.addLine(to: .init(x: center.x + x2*r, y: center.y + y2*r))
        }
        switch color {
        case .mint: path.addEllipse(in: CGRect(x: center.x-r, y: center.y-r, width: 2*r, height: 2*r))
        case .coral: polygon(3)
        case .violet: polygon(4)
        case .honey: polygon(5)
        case .blue: line(-1, 0, 1, 0); line(0, -1, 0, 1)
        case .rose: polygon(5, inner: r*0.43)
        case .green: polygon(4, rotation: .pi / 4)
        case .orange: line(-0.8, -0.8, 0.8, 0.8); line(-0.8, 0.8, 0.8, -0.8)
        case .lime: line(-0.8, -0.45, 0.8, -0.45); line(-0.8, 0.45, 0.8, 0.45)
        case .indigo: polygon(6)
        case .ice: polygon(3, rotation: -.pi / 2)
        }
        c.saveGState()
        c.setLineCap(.round)
        c.setLineJoin(.round)
        for (width, ink) in [(CGFloat(4.8), UIColor.black), (CGFloat(2.4), UIColor.white)] {
            c.addPath(path)
            c.setStrokeColor(ink.cgColor)
            c.setLineWidth(width)
            c.strokePath()
        }
        c.restoreGState()
    }

    private static func drawAlternate(_ context: CGContext, tint: SKColor, theme: BlockTheme) {
        let radius: CGFloat
        switch theme {
        case .classic, .satin, .aurora: radius = 12
        case .crystal, .obsidian, .prism: radius = 7
        case .neon, .hologram, .crown: radius = 11
        case .jelly, .pearl, .opal: radius = 17
        }
        let rim = rounded(tileRect, radius: radius)
        context.saveGState()
        context.setShadow(offset: .zero, blur: theme == .neon ? 9 : 4,
                          color: tint.withAlphaComponent(theme == .neon ? 0.85 : 0.30).cgColor)
        context.addPath(rim)
        context.setFillColor(tint.cgColor)
        context.fillPath()
        context.restoreGState()
        context.saveGState()
        context.addPath(rim)
        context.clip()
        switch theme {
        case .classic: break
        case .obsidian, .pearl, .hologram, .opal, .prism, .crown:
            drawGem(context, in: tileRect, material: theme, tint: tint)
        case .aurora:
            drawAurora(context, in: tileRect)
        case .satin:
            // Matte ceramic: a broad, soft reflection instead of a glossy inset.
            shade(context, in: tileRect, colors: [.white.withAlphaComponent(0.26), .clear,
                                                  .black.withAlphaComponent(0.20)])
            let inner = rounded(tileRect.insetBy(dx: 3, dy: 3), radius: 10)
            stroke(context, inner, color: .white.withAlphaComponent(0.24), width: 1.2)
        case .crystal:
            // Edge-to-edge triangular facets; no icon or glyph at the center.
            shade(context, in: tileRect, colors: [.white.withAlphaComponent(0.45), .clear,
                                                  .black.withAlphaComponent(0.26)])
            let a = CGPoint(x: tileRect.minX, y: tileRect.maxY)
            let b = CGPoint(x: tileRect.maxX, y: tileRect.maxY)
            let c = CGPoint(x: tileRect.maxX, y: tileRect.minY)
            let d = CGPoint(x: tileRect.minX, y: tileRect.minY)
            let inner = tileRect.insetBy(dx: 10, dy: 10)
            let m = CGPoint(x: inner.midX, y: inner.midY)
            fillPolygon(context, points: [a, b, m], color: .white.withAlphaComponent(0.24))
            fillPolygon(context, points: [b, c, m], color: .black.withAlphaComponent(0.16))
            fillPolygon(context, points: [c, d, m], color: .black.withAlphaComponent(0.30))
            fillPolygon(context, points: [d, a, m], color: .white.withAlphaComponent(0.10))
            stroke(context, rounded(inner, radius: 3), color: .white.withAlphaComponent(0.42), width: 1)
        case .neon:
            // Saturated luminous track surrounding a colored, not black, face.
            shade(context, in: tileRect, colors: [.white.withAlphaComponent(0.10), .clear,
                                                  .black.withAlphaComponent(0.25)])
            let inner = rounded(tileRect.insetBy(dx: 4, dy: 4), radius: 8)
            stroke(context, inner, color: .white.withAlphaComponent(0.82), width: 2.3)
            stroke(context, rounded(tileRect.insetBy(dx: 8, dy: 8), radius: 6),
                   color: .white.withAlphaComponent(0.22), width: 1.1)
        case .jelly:
            shade(context, in: tileRect, colors: [.white.withAlphaComponent(0.53), .white.withAlphaComponent(0.10),
                                                  .clear, .black.withAlphaComponent(0.23)])
            let face = tileRect.insetBy(dx: 5, dy: 5)
            stroke(context, rounded(face, radius: 13), color: .white.withAlphaComponent(0.56), width: 1.3)
            let top = CGRect(x: face.minX + 5, y: face.maxY - 9,
                             width: face.width - 10, height: 6)
            context.addPath(rounded(top, radius: 3))
            context.setFillColor(SKColor.white.withAlphaComponent(0.74).cgColor)
            context.fillPath()
            let lower = CGRect(x: face.minX + 11, y: face.minY + 5,
                               width: face.width - 22, height: 2.6)
            context.addPath(rounded(lower, radius: 1.3))
            context.setFillColor(SKColor.white.withAlphaComponent(0.32).cgColor)
            context.fillPath()
        }
        context.restoreGState()
        stroke(context, rim, color: .white.withAlphaComponent(0.54), width: 0.9)
    }

    private static func drawGem(_ c: CGContext, in rect: CGRect, material: BlockTheme, tint: SKColor) {
        // Keep the center hue readable even in the most reflective finishes.
        c.saveGState()
        defer { c.restoreGState() }
        c.translateBy(x: rect.minX, y: rect.minY)
        c.scaleBy(x: rect.width / 50, y: rect.height / 50)
        let bounds = CGRect(x: 0, y: 0, width: 50, height: 50)
        let white = SKColor.white, black = SKColor.black
        let brass = SKColor(red: 0.80, green: 0.43, blue: 0.04, alpha: 1)
        let gold = SKColor(red: 1, green: 0.85, blue: 0.34, alpha: 1)
        let rose = SKColor(red: 1, green: 0.48, blue: 0.76, alpha: 1)
        let spectrum: [SKColor] = [.cyan, .systemMint, .yellow, rose, .white, .cyan]
        switch material {
        case .obsidian:
            // A dark, sharply cut edge and one long silver reflection.
            shade(c, in: bounds, colors: [black.withAlphaComponent(0.48), .clear, black.withAlphaComponent(0.32)])
            stroke(c, rounded(bounds.insetBy(dx: 2.5, dy: 2.5), radius: 5), color: black.withAlphaComponent(0.76), width: 5)
            stroke(c, rounded(bounds.insetBy(dx: 5, dy: 5), radius: 3), color: white.withAlphaComponent(0.76), width: 0.8)
            fillPolygon(c, points: [.init(x: 0, y: 25), .init(x: 24, y: 50), .init(x: 34, y: 50), .init(x: 0, y: 18)],
                        color: white.withAlphaComponent(0.25))
            fillPolygon(c, points: [.init(x: 44, y: 29), .init(x: 44, y: 6), .init(x: 10, y: 6)],
                        color: black.withAlphaComponent(0.16))
        case .pearl, .opal:
            let pearly = material == .pearl
            let luster = pearly ? white : SKColor.cyan
            if let light = gradient([white.withAlphaComponent(0.84), luster.withAlphaComponent(0.20), .clear,
                                     black.withAlphaComponent(0.17), white.withAlphaComponent(0.55)]) {
                let source = CGPoint(x: 15, y: 38)
                c.drawRadialGradient(light, startCenter: source, startRadius: 0, endCenter: source,
                                     endRadius: 41, options: [.drawsAfterEndLocation])
            }
            let bevel = rounded(bounds.insetBy(dx: 3, dy: 3), radius: 15)
            stroke(c, bevel, color: luster.withAlphaComponent(0.62), width: pearly ? 2.3 : 1.1)
            if !pearly {
                c.setBlendMode(.screen)
                for index in 0..<5 {
                    let inset = CGFloat(index) * 4
                    c.setFillColor(spectrum[index].withAlphaComponent(0.22).cgColor)
                    c.fillEllipse(in: CGRect(x: inset - 2, y: 36 - 2 * inset, width: 14, height: 9))
                }
            }
            c.setFillColor(white.withAlphaComponent(0.80).cgColor)
            c.fillEllipse(in: CGRect(x: 11, y: 35, width: 9, height: 4))
        case .hologram:
            shade(c, in: bounds, colors: [white.withAlphaComponent(0.24), .clear, black.withAlphaComponent(0.18)])
            stroke(c, rounded(bounds.insetBy(dx: 3, dy: 3), radius: 8), color: white.withAlphaComponent(0.65), width: 1.1)
            c.setFillColor(white.withAlphaComponent(0.18).cgColor)
            for line in 0..<17 { c.fill(CGRect(x: 0, y: CGFloat(line) * 3, width: 50, height: 0.65)) }
            c.setBlendMode(.screen)
            for index in spectrum.indices {
                let x = CGFloat(index) * 2.5
                fillPolygon(c, points: [.init(x: x, y: 0), .init(x: 40 + x, y: 50),
                                        .init(x: 42.5 + x, y: 50), .init(x: x + 2.5, y: 0)],
                            color: spectrum[index].withAlphaComponent(0.45))
            }
        case .prism:
            for side in 0..<4 {
                let color: SKColor = side == 0 ? black.withAlphaComponent(0.29) : white.withAlphaComponent(0.27)
                fillPolygon(c, points: [.zero, .init(x: 50, y: 0), .init(x: 39, y: 10), .init(x: 11, y: 10)], color: color)
                fillPolygon(c, points: [.zero, .init(x: 17, y: 0), .init(x: 11, y: 10)],
                            color: spectrum[side].withAlphaComponent(0.58))
                c.translateBy(x: 50, y: 0)
                c.rotate(by: .pi / 2)
            }
            stroke(c, rounded(bounds.insetBy(dx: 9, dy: 9), radius: 3), color: white.withAlphaComponent(0.85), width: 1)
        case .crown:
            shade(c, in: bounds, colors: [white, gold, brass, gold, brass])
            let face = bounds.insetBy(dx: 5.5, dy: 5.5)
            let inner = rounded(face, radius: 6)
            c.addPath(inner)
            c.setFillColor(tint.cgColor)
            c.fillPath()
            stroke(c, inner, color: white, width: 0.9)
            stroke(c, rounded(bounds.insetBy(dx: 2, dy: 2), radius: 9), color: brass, width: 0.7)
            c.addPath(inner)
            c.clip()
            shade(c, in: face, colors: [white.withAlphaComponent(0.44), .clear, black.withAlphaComponent(0.14)])
        default: break
        }
    }

    /// Two curved interference bands in the bevel. Preserve the base hue in the
    /// center so adjacent colors stay legible even in a small preview.
    private static func drawAurora(_ context: CGContext, in rect: CGRect) {
        shade(context, in: rect, colors: [.white.withAlphaComponent(0.36), .clear,
                                          .black.withAlphaComponent(0.27)])
        let inner = rounded(rect.insetBy(dx: 3.3, dy: 3.3), radius: 9)
        context.saveGState()
        context.addPath(inner)
        context.clip()
        context.translateBy(x: rect.minX, y: rect.minY)
        context.scaleBy(x: rect.width, y: rect.height)
        let colors: [SKColor] = [.cyan, .white, SKColor(red: 0.81, green: 0.57, blue: 1, alpha: 1),
                                 SKColor(red: 1, green: 0.74, blue: 0.89, alpha: 1), .cyan]
        if let prism = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: colors.map(\.cgColor) as CFArray, locations: nil) {
            for index in 0..<2 {
                context.saveGState()
                if index == 1 { context.translateBy(x: 0, y: -0.36) }
                context.move(to: CGPoint(x: -0.1, y: 0.22))
                context.addCurve(to: CGPoint(x: 1.1, y: 1.02), control1: CGPoint(x: 0.28, y: 0.99),
                                 control2: CGPoint(x: 0.68, y: 0.24))
                context.addCurve(to: CGPoint(x: -0.1, y: 0.37), control1: CGPoint(x: 0.84, y: 0.43),
                                 control2: CGPoint(x: 0.21, y: 1.12))
                context.closePath()
                context.clip()
                context.setBlendMode(.screen)
                context.setAlpha(index == 0 ? 0.63 : 0.35)
                context.drawLinearGradient(prism, start: CGPoint(x: 0, y: 0.4),
                                           end: CGPoint(x: 1, y: 0.7), options: [])
                context.restoreGState()
            }
        }
        context.restoreGState()
        stroke(context, inner, color: .white.withAlphaComponent(0.68), width: 1.1)
        let glint = CGRect(x: rect.minX + 10, y: rect.maxY - 9, width: 13, height: 2)
        context.addPath(rounded(glint, radius: 1))
        context.setFillColor(SKColor.white.withAlphaComponent(0.86).cgColor)
        context.fillPath()
    }

    private static func fillPolygon(_ context: CGContext, points: [CGPoint], color: SKColor) {
        guard points.count >= 3 else { return }
        context.addLines(between: points)
        context.closePath()
        context.setFillColor(color.cgColor)
        context.fillPath()
    }

    static let fuseRing: SKTexture = render(size: tileSize, scale: 3) { context in
        context.setShadow(offset: .zero, blur: 7, color: SKColor.white.cgColor)
        stroke(context, rounded(tileRect.insetBy(dx: 1, dy: 1), radius: 11),
               color: .white, width: 2.1)
    }

    static let ribbon: SKTexture = render(size: CGSize(width: 64, height: 320), scale: 2) { context in
        // Flip Y to match UIKit top-down path coordinates: narrow transparent
        // tip at the top (y = 0) and wide opaque base at the bottom (y = 320).
        context.translateBy(x: 0, y: 320)
        context.scaleBy(x: 1, y: -1)
        context.move(to: CGPoint(x: 0, y: 320))
        context.addCurve(to: CGPoint(x: 32, y: 0), control1: CGPoint(x: 2, y: 162),
                         control2: CGPoint(x: 22, y: 56))
        context.addCurve(to: CGPoint(x: 64, y: 320), control1: CGPoint(x: 42, y: 56),
                         control2: CGPoint(x: 62, y: 162))
        context.closePath()
        context.clip()
        guard let ramp = gradient([.white.withAlphaComponent(0), .white.withAlphaComponent(0.23),
                                   .white.withAlphaComponent(0.48), .white.withAlphaComponent(0.72)]) else { return }
        context.drawLinearGradient(ramp, start: .zero, end: CGPoint(x: 0, y: 320), options: [])
    }

    static func ribbon(_ style: TrailStyle) -> SKTexture {
        style == .classic ? ribbon : CosmeticArt.ribbon(style).texture
    }

    static let sparkle = render(size: CGSize(width: 16, height: 16), scale: 2) { context in
        context.setFillColor(SKColor.white.cgColor)
        context.move(to: CGPoint(x: 8, y: 0))
        for point in [CGPoint(x: 10, y: 6), CGPoint(x: 16, y: 8), CGPoint(x: 10, y: 10),
                      CGPoint(x: 8, y: 16), CGPoint(x: 6, y: 10), CGPoint(x: 0, y: 8), CGPoint(x: 6, y: 6)] {
            context.addLine(to: point)
        }
        context.closePath()
        context.fillPath()
    }

    static func board(size: CGSize, style: FieldStyle = .classic) -> SKTexture {
        if let backdrop, backdrop.size == size, backdrop.style == style { return backdrop.texture }
        let texture = render(size: size, scale: 2) { context in
            if let field = CosmeticArt.fieldCGImage(style) {
                let dest = GlossyRasterLayout.aspectFill(
                    sourceWidth: Double(field.width),
                    sourceHeight: Double(field.height),
                    targetWidth: Double(size.width),
                    targetHeight: Double(size.height)
                )
                context.interpolationQuality = .high
                context.draw(field, in: CGRect(x: dest.x, y: dest.y,
                                               width: dest.width, height: dest.height))
                return
            }
            // Safe Release fallback if a field asset is unavailable.
            let pitch = CGFloat(BlockLayout.side) * 0.5
            let lines = CGMutablePath()
            for x in stride(from: size.width.truncatingRemainder(dividingBy: pitch) / 2,
                            to: size.width, by: pitch) {
                lines.move(to: CGPoint(x: x, y: 0))
                lines.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: pitch / 2, to: size.height, by: pitch) {
                lines.move(to: CGPoint(x: 0, y: y))
                lines.addLine(to: CGPoint(x: size.width, y: y))
            }
            stroke(context, lines, color: SKColor(red: 0.18, green: 0.49, blue: 0.82, alpha: 0.12), width: 0.65)
        }
        backdrop = (size, style, texture)
        return texture
    }

    private static func trimmedBlock(_ source: CGImage) -> CGImage {
        let width = source.width
        let height = source.height
        guard width > 0, height > 0 else { return source }
        guard let context = CGContext(data: nil, width: width, height: height,
                                      bitsPerComponent: 8, bytesPerRow: width * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return source
        }
        context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let pixels = context.data?.assumingMemoryBound(to: UInt8.self) else { return source }
        var minX = width
        var minY = height
        var maxX = -1
        var maxY = -1
        for y in 0..<height {
            let row = y * width * 4
            for x in 0..<width where pixels[row + x * 4 + 3] > 36 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
        guard maxX >= minX, maxY >= minY else { return source }
        let cropRect = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
        return context.makeImage()?.cropping(to: cropRect) ?? source
    }

    private static let clearPixel = SKTexture(data: Data([0, 0, 0, 0]), size: CGSize(width: 1, height: 1))

    private static func render(size: CGSize, scale: CGFloat, draw: (CGContext) -> Void) -> SKTexture {
        guard let image = raster(size: size, scale: scale, draw: draw) else { return clearPixel }
        let texture = SKTexture(cgImage: image)
        texture.filteringMode = .linear
        return texture
    }

    private static func raster(size: CGSize, scale: CGFloat, draw: (CGContext) -> Void) -> CGImage? {
        guard let context = CGContext(data: nil, width: Int(ceil(size.width * scale)),
                                      height: Int(ceil(size.height * scale)), bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.scaleBy(x: scale, y: scale)
        context.clear(CGRect(origin: .zero, size: size))
        draw(context)
        return context.makeImage()
    }

    private static func rounded(_ rect: CGRect, radius: CGFloat) -> CGPath {
        CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    private static func gradient(_ colors: [SKColor]) -> CGGradient? {
        CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                   colors: colors.map { $0.cgColor } as CFArray, locations: nil)
    }

    private static func shade(_ context: CGContext, in rect: CGRect, colors: [SKColor]) {
        guard let ramp = gradient(colors) else { return }
        context.drawLinearGradient(ramp, start: CGPoint(x: rect.midX, y: rect.maxY),
                                   end: CGPoint(x: rect.midX, y: rect.minY), options: [])
    }

    private static func stroke(_ context: CGContext, _ path: CGPath, color: SKColor, width: CGFloat) {
        context.addPath(path)
        context.setStrokeColor(color.cgColor)
        context.setLineWidth(width)
        context.strokePath()
    }
}
