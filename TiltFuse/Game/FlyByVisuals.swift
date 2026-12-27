import SpriteKit
import UIKit

/// Original Drop Rush candy-like buttons in the same palette as the blocks
/// and menu cards. Artwork is drawn with native nodes, no external assets.
@MainActor
enum FlyByVisuals {
    static let radius: CGFloat = 29
    static let hitRadius: CGFloat = 36

    static func color(_ kind: FlyByBonus) -> SKColor {
        switch kind {
        case .star: SKColor(red: 0.98, green: 0.61, blue: 0.02, alpha: 1)
        case .wipeout: SKColor(red: 0.58, green: 0.25, blue: 0.88, alpha: 1)
        case .freeze: SKColor(red: 0.04, green: 0.52, blue: 0.91, alpha: 1)
        case .extraTime: SKColor(red: 0.90, green: 0.38, blue: 0.05, alpha: 1)
        case .frenzy: SKColor(red: 0.88, green: 0.13, blue: 0.40, alpha: 1)
        }
    }

    private static var symbolTextures: [String: SKTexture] = [:]

    private static func symbolTexture(_ name: String) -> SKTexture? {
        if let cached = symbolTextures[name] { return cached }
        let configuration = UIImage.SymbolConfiguration(pointSize: 26, weight: .bold)
        guard let image = UIImage(systemName: name, withConfiguration: configuration)?
            .withTintColor(.white, renderingMode: .alwaysOriginal) else { return nil }
        let side: CGFloat = 32
        let scale: CGFloat = 3
        guard let context = CGContext(data: nil, width: Int(side * scale), height: Int(side * scale),
                                      bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.scaleBy(x: scale, y: scale)
        context.clear(CGRect(origin: .zero, size: CGSize(width: side, height: side)))
        context.translateBy(x: 0, y: side)
        context.scaleBy(x: 1, y: -1)
        let maxDim = max(1, max(image.size.width, image.size.height))
        let fitted = CGSize(width: image.size.width / maxDim * (side - 4),
                            height: image.size.height / maxDim * (side - 4))
        let rect = CGRect(x: (side - fitted.width) / 2, y: (side - fitted.height) / 2,
                          width: fitted.width, height: fitted.height)
        UIGraphicsPushContext(context)
        image.draw(in: rect)
        UIGraphicsPopContext()
        guard let cgImage = context.makeImage() else { return nil }
        let texture = SKTexture(cgImage: cgImage)
        texture.filteringMode = .linear
        symbolTextures[name] = texture
        return texture
    }

    static func token(for kind: FlyByBonus) -> SKNode {
        let node = SKNode()
        let tint = color(kind)
        // The same cached tapered texture used on a descending block.
        // It is oriented independently of the upright, readable token face.
        let ribbon = SKSpriteNode(texture: ArcadeTextures.ribbon, color: tint,
                                  size: CGSize(width: 42, height: 154))
        ribbon.name = "flyTrail"
        ribbon.colorBlendFactor = 0.35
        ribbon.anchorPoint = CGPoint(x: 0.5, y: 0)
        ribbon.position = .zero
        ribbon.zPosition = -2
        node.addChild(ribbon)
        let core = SKSpriteNode(texture: ArcadeTextures.ribbon, color: .white,
                                size: CGSize(width: 13, height: 108))
        core.colorBlendFactor = 0
        core.alpha = 0.55
        core.anchorPoint = ribbon.anchorPoint
        core.zPosition = 1
        ribbon.addChild(core)
        for i in 0..<3 {
            let star = SKSpriteNode(texture: ArcadeTextures.sparkle)
            star.color = i.isMultiple(of: 2) ? .white : tint
            star.colorBlendFactor = 1
            star.size = CGSize(width: 8 - CGFloat(i), height: 8 - CGFloat(i))
            star.position = CGPoint(x: (i.isMultiple(of: 2) ? -1 : 1) * CGFloat(10 - i * 2),
                                    y: CGFloat(49 + 32 * i))
            star.alpha = 0.9 - CGFloat(i) * 0.22
            // Keep effective z (107.5) strictly behind the token body (108).
            star.zPosition = 1.5
            ribbon.addChild(star)
        }

        let body = SKShapeNode(rectOf: CGSize(width: radius * 2, height: radius * 2), cornerRadius: 19)
        body.fillColor = tint
        body.strokeColor = .white
        body.lineWidth = 4
        node.addChild(body)
        let lip = SKShapeNode(rectOf: CGSize(width: 47, height: 45), cornerRadius: 15)
        lip.fillColor = tint
        lip.strokeColor = SKColor(white: 0, alpha: 0.20)
        lip.lineWidth = 2.5
        lip.position.y = -3
        lip.zPosition = 1
        node.addChild(lip)

        let face = SKShapeNode(rectOf: CGSize(width: 45, height: 42), cornerRadius: 14)
        face.fillColor = tint
        face.strokeColor = SKColor(white: 1, alpha: 0.84)
        face.lineWidth = 1.5
        face.position.y = 3
        face.zPosition = 2
        node.addChild(face)
        let highlight = SKShapeNode(rectOf: CGSize(width: 19, height: 3.5), cornerRadius: 2)
        highlight.fillColor = .white
        highlight.strokeColor = .clear
        highlight.position = CGPoint(x: -4, y: 18)
        highlight.zPosition = 3
        node.addChild(highlight)

        if kind == .extraTime || kind == .frenzy {
            let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            label.text = kind == .extraTime ? "+5" : "×3"
            label.fontSize = 23
            label.fontColor = .white
            label.verticalAlignmentMode = .center
            label.zPosition = 3
            node.addChild(label)
        } else {
            let symbol: String = switch kind {
            case .star: "star.fill"
            case .wipeout: "paintpalette.fill"
            case .freeze: "snowflake"
            default: "star.fill"
            }
            if let texture = symbolTexture(symbol) {
                let icon = SKSpriteNode(texture: texture)
                icon.size = CGSize(width: 27, height: 27)
                icon.zPosition = 3
                node.addChild(icon)
            } else {
                let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                label.text = "★"
                label.fontSize = 25
                label.fontColor = .white
                label.verticalAlignmentMode = .center
                label.zPosition = 3
                node.addChild(label)
            }
        }
        node.zPosition = 108
        return node
    }

    static func updateTrail(on node: SKNode, flight: FlyByFlight, time: Double,
                            width: Double, height: Double, still: Bool) {
        guard let ribbon = node.childNode(withName: "flyTrail") else { return }
        ribbon.isHidden = still
        guard !still else { return }
        let tangent = flight.tangent(at: time, width: width, height: height)
        ribbon.zRotation = CGFloat(atan2(tangent.x, -tangent.y))
        // Unwind the ribbon before it goes off screen; the node and every
        // child disappear together when the bonus expires or is collected.
        let progress = flight.progress(at: time)
        ribbon.alpha = CGFloat(min(1, max(0, (1 - progress) / 0.12)))
    }
}
