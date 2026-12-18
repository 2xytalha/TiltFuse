import SpriteKit
import UIKit

@MainActor
enum FlyByVisuals {
    static let radius: CGFloat = 26
    static let hitRadius: CGFloat = 34

    static func color(_ kind: FlyByBonus) -> SKColor {
        switch kind {
        case .wipeout: SKColor(red: 0.65, green: 0.22, blue: 0.83, alpha: 1)
        case .freeze: SKColor(red: 0.03, green: 0.48, blue: 0.83, alpha: 1)
        case .antiGravity: SKColor(red: 0.02, green: 0.59, blue: 0.47, alpha: 1)
        case .extraTime: SKColor(red: 0.89, green: 0.38, blue: 0.05, alpha: 1)
        case .frenzy: SKColor(red: 0.87, green: 0.15, blue: 0.38, alpha: 1)
        }
    }

    static func token(for kind: FlyByBonus) -> SKNode {
        let node = SKNode()
        let tint = color(kind)
        let rim = SKShapeNode(circleOfRadius: radius + 3)
        rim.fillColor = .white
        rim.strokeColor = tint
        rim.lineWidth = 2
        node.addChild(rim)
        let face = SKShapeNode(circleOfRadius: radius - 2)
        face.fillColor = tint
        face.strokeColor = .white
        face.lineWidth = 1.5
        face.zPosition = 1
        node.addChild(face)
        let highlight = SKShapeNode(rectOf: CGSize(width: 19, height: 3.5), cornerRadius: 2)
        highlight.fillColor = .white
        highlight.strokeColor = .clear
        highlight.position = CGPoint(x: 0, y: 17)
        highlight.zPosition = 2
        node.addChild(highlight)

        if kind == .extraTime || kind == .frenzy {
            let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            label.text = kind == .extraTime ? "+5" : "×3"
            label.fontSize = 23
            label.fontColor = .white
            label.verticalAlignmentMode = .center
            label.zPosition = 2
            node.addChild(label)
        } else {
            let symbol: String = switch kind {
            case .wipeout: "sparkles"
            case .freeze: "snowflake"
            case .antiGravity: "arrow.up.circle.fill"
            default: "star.fill"
            }
            let configuration = UIImage.SymbolConfiguration(pointSize: 26, weight: .bold)
            if let image = UIImage(systemName: symbol, withConfiguration: configuration)?
                .withTintColor(.white, renderingMode: .alwaysOriginal) {
                let icon = SKSpriteNode(texture: SKTexture(image: image))
                icon.size = CGSize(width: 27, height: 27)
                icon.zPosition = 2
                node.addChild(icon)
            } else {
                let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                label.text = "★"
                label.fontSize = 25
                label.fontColor = .white
                label.verticalAlignmentMode = .center
                label.zPosition = 2
                node.addChild(label)
            }
        }
        for sign in [-1.0, 1.0] {
            let star = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            star.text = "✦"
            star.fontSize = 12
            star.fontColor = tint
            star.position = CGPoint(x: CGFloat(sign) * 23, y: CGFloat(sign) * 23)
            star.zPosition = 3
            node.addChild(star)
        }
        node.zPosition = 108
        return node
    }
}
