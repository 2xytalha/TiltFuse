import SpriteKit
import UIKit

/// Camera-space accents. The active frame belongs to the round, so a paused
/// SKView stops its animation and a restored save can rebuild it without audio.
@MainActor
final class PowerEffects {
    private var frame: SKNode?
    private let transient = SKNode()
    private static let frost = edgeTexture(frozen: true)
    private static let flame = edgeTexture(frozen: false)

    private static let clearPixel = SKTexture(data: Data([0, 0, 0, 0]), size: CGSize(width: 1, height: 1))

    private static func makeTexture(size: CGSize, draw: (CGContext) -> Void) -> SKTexture {
        let scale: CGFloat = 2
        guard let context = CGContext(data: nil, width: Int(ceil(size.width * scale)),
                                      height: Int(ceil(size.height * scale)), bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return clearPixel }
        context.scaleBy(x: scale, y: scale)
        context.clear(CGRect(origin: .zero, size: size))
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1, y: -1)
        draw(context)
        guard let cgImage = context.makeImage() else { return clearPixel }
        let texture = SKTexture(cgImage: cgImage)
        texture.filteringMode = .linear
        return texture
    }

    private static func edgeTexture(frozen: Bool) -> SKTexture {
        // A narrow strip is repeated on all four sides. Its alpha falls off
        // toward the field, leaving the tiles and the hazard stripe readable.
        return makeTexture(size: CGSize(width: 36, height: 640)) { c in
            let base = FlyByVisuals.color(frozen ? .freeze : .frenzy)
            let light: SKColor = frozen ? .cyan : .orange
            let tones = [base.withAlphaComponent(0.85), light.withAlphaComponent(0.24),
                         light.withAlphaComponent(0)]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                         colors: tones.map { $0.cgColor } as CFArray, locations: nil) {
                c.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 33, y: 0), options: [])
            }
            c.setLineCap(.round)
            for i in 0..<24 {
                let y = CGFloat(i * 28 - 4)
                let reach = CGFloat(8 + (i * 11 + i * i) % 19)
                let tip = CGPoint(x: reach, y: y + (frozen ? 17 : -19))
                c.move(to: CGPoint(x: 0, y: y))
                if frozen {
                    c.addLine(to: tip)
                    c.addLine(to: CGPoint(x: 3, y: y + 23))
                } else {
                    c.addQuadCurve(to: tip, control: CGPoint(x: 6, y: y - 20))
                    c.addQuadCurve(to: CGPoint(x: 0, y: y + 34),
                                   control: CGPoint(x: reach * 0.3, y: y + 9))
                }
                c.closePath()
                c.setFillColor(SKColor.white.withAlphaComponent(frozen ? 0.53 : 0.28).cgColor)
                c.fillPath()
                if frozen {
                    c.setStrokeColor(SKColor.white.withAlphaComponent(0.94).cgColor)
                    c.setLineWidth(0.95)
                    c.move(to: CGPoint(x: 0, y: y + 7))
                    c.addLine(to: tip)
                    c.addLine(to: CGPoint(x: 3, y: y + 23))
                    c.strokePath()
                }
            }
        }
    }

    private static func stopActions(_ node: SKNode) {
        node.removeAllActions()
        for child in node.children { stopActions(child) }
    }

    private static func tearDown(_ node: SKNode) {
        stopActions(node)
        node.removeAllChildren()
        node.removeFromParent()
    }

    func show(_ power: FlyByBonus, camera: SKCameraNode, size: CGSize, animated: Bool) {
        if let existing = frame {
            Self.tearDown(existing)
            frame = nil
        }
        let rim = SKNode()
        rim.zPosition = 24
        camera.addChild(rim)
        frame = rim
        let frozen = power == .freeze
        for i in 0..<4 {
            let vertical = i.isMultiple(of: 2)
            let half = (vertical ? size.width : size.height) / 2
            let edge = SKSpriteNode(texture: frozen ? Self.frost : Self.flame)
            edge.size = CGSize(width: animated ? 34 : 18, height: vertical ? size.height : size.width)
            edge.anchorPoint = CGPoint(x: 0, y: 0.5)
            edge.zRotation = CGFloat(i) * .pi / 2
            edge.position = CGPoint(x: vertical ? (i == 0 ? -half : half) : 0,
                                    y: vertical ? 0 : (i == 1 ? -half : half))
            rim.addChild(edge)
            guard animated else { continue }
            edge.xScale = 0.05
            edge.run(.scaleX(to: 1, duration: 0.27))
            if !frozen {
                edge.run(.repeatForever(.sequence([.fadeAlpha(to: 0.68, duration: 0.46),
                                                   .fadeAlpha(to: 1, duration: 0.46)])))
            }
        }
        guard animated else { return }
        for i in 0..<8 {
            let fleck = SKSpriteNode(texture: ArcadeTextures.sparkle)
            let direction: CGFloat = i.isMultiple(of: 2) ? 1 : -1
            let x = direction * (size.width / 2 - 7)
            let y = CGFloat(i / 2) * 140 - 226 + (direction < 0 ? 38 : 0)
            fleck.position = CGPoint(x: x, y: y)
            fleck.size = CGSize(width: 6, height: frozen ? 6 : 11)
            fleck.color = frozen ? .white : .yellow
            fleck.colorBlendFactor = 0.8
            fleck.alpha = 0
            rim.addChild(fleck)
            let drift = SKAction.moveBy(x: -direction * 20, y: frozen ? -35 : 48, duration: 1.1)
            let glint = SKAction.sequence([.fadeIn(withDuration: 0.24), .fadeOut(withDuration: 0.86)])
            fleck.run(.repeatForever(.sequence([.wait(forDuration: Double(i % 6) * 0.19),
                                                .group([drift, glint]),
                                                .move(to: CGPoint(x: x, y: y), duration: 0)])))
        }
    }

    private static let fractures: SKTexture = makeTexture(size: CGSize(width: 34, height: 340)) { context in
        context.setStrokeColor(UIColor.white.cgColor)
        context.setLineWidth(1.5)
        for i in -2...2 {
            let y = CGFloat(170 + i * 66)
            context.move(to: CGPoint(x: 0, y: y))
            context.addLine(to: CGPoint(x: 12, y: y - 13))
            context.addLine(to: CGPoint(x: 9, y: y - 21))
            context.addLine(to: CGPoint(x: 29, y: y - 32))
        }
        context.strokePath()
    }

    func lastSecond() {
        frame?.run(.sequence([.fadeAlpha(to: 0.4, duration: 0.18), .fadeIn(withDuration: 0.16)]))
    }

    func end(frozen: Bool, animated: Bool) {
        guard let rim = frame else { return }
        frame = nil
        guard animated else { Self.tearDown(rim); return }
        // Stop repeating pulse/drift actions on children before fading the rim out.
        Self.stopActions(rim)
        transientLayer(on: rim.parent)
        rim.removeFromParent()
        transient.addChild(rim)
        if frozen {
            for edge in rim.children.prefix(4) {
                let crack = SKSpriteNode(texture: Self.fractures)
                crack.anchorPoint = CGPoint(x: 0, y: 0.5)
                edge.addChild(crack)
            }
        }
        rim.run(.sequence([.wait(forDuration: 0.08),
                           .group([.scale(to: frozen ? 0.94 : 1.05, duration: 0.24),
                                   .fadeOut(withDuration: 0.24)]), .removeFromParent()]))
    }

    private func transientLayer(on parent: SKNode?) {
        if transient.parent == nil { parent?.addChild(transient) }
    }

    func addTime(from start: CGPoint, camera: SKCameraNode, size: CGSize) {
        transientLayer(on: camera)
        let target = CGPoint(x: size.width * 0.21, y: size.height / 2)
        for i in 0..<6 {
            let star = SKSpriteNode(texture: ArcadeTextures.sparkle)
            star.color = i.isMultiple(of: 2) ? .systemOrange : .systemYellow
            star.colorBlendFactor = 1
            star.position = start
            star.zPosition = 115
            star.setScale(1.25 - CGFloat(i) * 0.12)
            transient.addChild(star)
            let travel = SKAction.move(to: target, duration: 0.37)
            travel.timingMode = .easeIn
            star.run(.sequence([.wait(forDuration: Double(i) * 0.024), travel, .removeFromParent()]))
        }
    }

    func paint(from center: CGPoint, color: BlockColor, camera: SKCameraNode, size: CGSize) {
        transientLayer(on: camera)
        let wave = SKShapeNode(circleOfRadius: 48)
        wave.lineWidth = 2.2
        wave.strokeColor = BlockNode.tint(color)
        wave.fillColor = .clear
        wave.zPosition = 12
        wave.position = center
        transient.addChild(wave)
        let reach = hypot(size.width / 2 + abs(center.x), size.height / 2 + abs(center.y))
        wave.run(.sequence([.group([.scale(to: reach / 48, duration: 0.46),
                                    .fadeOut(withDuration: 0.46)]), .removeFromParent()]))
    }

    func clear() {
        if let existing = frame {
            Self.tearDown(existing)
            frame = nil
        }
        Self.tearDown(transient)
    }
}
