import CoreGraphics
import Foundation
import SpriteKit

/// Rasterize artwork once at display resolution. The transparent apron lets
/// the rim glow extend past the face without changing its collision geometry.
@MainActor
enum ArcadeTextures {
    private static let padding: CGFloat = 5
    private static let faceSide = CGFloat(BlockLayout.side - 2 * BlockLayout.faceInset)
    static let tileSide = faceSide + 2 * padding
    private static let tileSize = CGSize(width: tileSide, height: tileSide)
    private static let tileRect = CGRect(origin: .zero, size: tileSize).insetBy(dx: padding, dy: padding)
    private static var tiles: [BlockColor: SKTexture] = [:]
    private static var backdrop: (size: CGSize, texture: SKTexture)?

    static func tile(_ color: BlockColor) -> SKTexture {
        if let cached = tiles[color] { return cached }
        let tint = BlockNode.tint(color)
        let texture = render(size: tileSize, scale: 3) { context in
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
        tiles[color] = texture
        return texture
    }

    static let fuseRing: SKTexture = render(size: tileSize, scale: 3) { context in
        context.setShadow(offset: .zero, blur: 7, color: SKColor.white.cgColor)
        stroke(context, rounded(tileRect.insetBy(dx: 1, dy: 1), radius: 11),
               color: .white, width: 2.1)
    }

    static let pulse = radialTexture(colors: [
        .white.withAlphaComponent(0.14), .cyan.withAlphaComponent(0.12),
        .white.withAlphaComponent(0.22), .white, .cyan.withAlphaComponent(0.33), .clear
    ], locations: [0, 0.5, 0.74, 0.79, 0.82, 1])

    static let scoreGlow = radialTexture(colors: [
        SKColor(red: 0.07, green: 0.12, blue: 0.40, alpha: 0.88),
        SKColor(red: 0.10, green: 0.20, blue: 0.54, alpha: 0.72),
        .cyan.withAlphaComponent(0.2), .clear
    ], locations: [0, 0.48, 0.78, 1])

    private static func radialTexture(colors: [SKColor], locations: [CGFloat]) -> SKTexture {
        render(size: CGSize(width: 256, height: 256), scale: 2) { context in
            let center = CGPoint(x: 128, y: 128)
            guard let ramp = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                        colors: colors.map { $0.cgColor } as CFArray,
                                        locations: locations) else { return }
            context.drawRadialGradient(ramp, startCenter: center, startRadius: 0,
                                       endCenter: center, endRadius: 128, options: [])
        }
    }

    static func board(size: CGSize) -> SKTexture {
        if let backdrop, backdrop.size == size { return backdrop.texture }
        let texture = render(size: size, scale: 2) { context in
            let center = CGPoint(x: size.width * 0.46, y: size.height * 0.60)
            let colors = [
                SKColor(red: 0.24, green: 0.79, blue: 0.95, alpha: 1),
                SKColor(red: 0.18, green: 0.51, blue: 0.91, alpha: 1),
                SKColor(red: 0.32, green: 0.29, blue: 0.78, alpha: 1)
            ]
            if let gradient = gradient(colors) {
                context.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                    endCenter: center, endRadius: max(size.height, size.width) * 0.71,
                    options: .drawsAfterEndLocation)
            }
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
            stroke(context, lines, color: .white.withAlphaComponent(0.14), width: 0.65)
        }
        backdrop = (size, texture)
        return texture
    }

    private static let clearPixel = SKTexture(data: Data([0, 0, 0, 0]), size: CGSize(width: 1, height: 1))

    private static func render(size: CGSize, scale: CGFloat, draw: (CGContext) -> Void) -> SKTexture {
        guard let context = CGContext(data: nil, width: Int(ceil(size.width * scale)),
                                      height: Int(ceil(size.height * scale)), bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return clearPixel
        }
        context.scaleBy(x: scale, y: scale)
        context.clear(CGRect(origin: .zero, size: size))
        draw(context)
        guard let image = context.makeImage() else { return clearPixel }
        let texture = SKTexture(cgImage: image)
        texture.filteringMode = .linear
        return texture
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
