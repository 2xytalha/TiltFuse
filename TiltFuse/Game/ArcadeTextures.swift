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

    private static var symbols: [BlockColor: SKTexture] = [:]

    static func symbol(_ color: BlockColor) -> SKTexture {
        if let cached = symbols[color] { return cached }
        let configuration = UIImage.SymbolConfiguration(pointSize: 26, weight: .heavy)
        let tint = color.darkSymbol ? UIColor(red: 0.10, green: 0.16, blue: 0.31, alpha: 1) : .white
        guard let image = UIImage(systemName: color.symbolName, withConfiguration: configuration)?
            .withTintColor(tint, renderingMode: .alwaysOriginal) else { return clearPixel }
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 32, height: 32))
        let square = renderer.image { _ in
            let factor = min(28 / image.size.width, 28 / image.size.height)
            let size = CGSize(width: image.size.width * factor, height: image.size.height * factor)
            image.draw(in: CGRect(x: (32 - size.width) / 2, y: (32 - size.height) / 2,
                                  width: size.width, height: size.height))
        }
        // Transparent canvas; no opaque patch over the tile's bevel.
        let texture = SKTexture(image: square)
        texture.filteringMode = .linear
        symbols[color] = texture
        return texture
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
