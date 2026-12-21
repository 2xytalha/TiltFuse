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
    }
    private struct TileArt {
        let texture: SKTexture
        let image: UIImage
    }
    // At most six themes × eleven colors. Preview and scene share the same raster.
    private static var tiles: [TileKey: TileArt] = [:]
    private static var backdrop: (size: CGSize, texture: SKTexture)?

    static func tile(_ color: BlockColor, theme: BlockTheme) -> SKTexture {
        artwork(color, theme: theme).texture
    }

    static func tileImage(_ color: BlockColor, theme: BlockTheme) -> UIImage {
        artwork(color, theme: theme).image
    }

    private static func artwork(_ color: BlockColor, theme: BlockTheme) -> TileArt {
        let key = TileKey(color: color, theme: theme)
        if let cached = tiles[key] { return cached }
        let tint = BlockNode.tint(color)
        let image = raster(size: tileSize, scale: 3) { context in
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

    private static func drawAlternate(_ context: CGContext, tint: SKColor, theme: BlockTheme) {
        let radius: CGFloat
        switch theme {
        case .classic, .satin, .aurora: radius = 12
        case .crystal: radius = 7
        case .neon: radius = 11
        case .jelly: radius = 17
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

    // UIKit image coordinates keep the narrow, transparent tip at the top.
    static let ribbon: SKTexture = {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 64, height: 320))
        let image = renderer.image { output in
            let context = output.cgContext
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
        return SKTexture(image: image)
    }()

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

    static func board(size: CGSize) -> SKTexture {
        if let backdrop, backdrop.size == size { return backdrop.texture }
        let texture = render(size: size, scale: 2) { context in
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
        backdrop = (size, texture)
        return texture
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
