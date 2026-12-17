import SpriteKit

@MainActor
final class BlockNode: SKNode {
    static let side = CGFloat(BlockLayout.side)
    let id: BlockID
    let blockColor: BlockColor
    let face: SKSpriteNode
    private let fuseOutline = SKShapeNode()

    init(id: BlockID, color: BlockColor) {
        self.id = id
        blockColor = color
        face = SKSpriteNode(color: Self.tint(color), size: CGSize(width: Self.side-2*CGFloat(BlockLayout.faceInset), height: Self.side-2*CGFloat(BlockLayout.faceInset)))
        super.init()
        physicsBody = BodyFactory.block(side: Self.side)
        addChild(face)
        // Small highlight gives the face depth without allocating textures.
        let shine = SKSpriteNode(color: .white.withAlphaComponent(0.18), size: CGSize(width: Self.side*0.725, height: 2))
        shine.position.y = Self.side*0.375
        face.addChild(shine)
        let inset = Self.side/2 - 3
        fuseOutline.path = CGPath(rect: CGRect(x: -inset, y: -inset, width: inset*2, height: inset*2), transform: nil)
        fuseOutline.strokeColor = .white.withAlphaComponent(0.9)
        fuseOutline.lineWidth = 2
        fuseOutline.glowWidth = 1
        fuseOutline.fillColor = .clear
        fuseOutline.isHidden = true
        fuseOutline.zPosition = 1
        face.addChild(fuseOutline)
    }

    required init?(coder: NSCoder) { return nil }

    static func tint(_ color: BlockColor) -> SKColor {
        switch color {
        case .mint: SKColor(red: 0.15, green: 0.88, blue: 0.84, alpha: 1)
        case .coral: SKColor(red: 0.97, green: 0.26, blue: 0.32, alpha: 1)
        case .violet: SKColor(red: 0.61, green: 0.36, blue: 0.99, alpha: 1)
        case .honey: SKColor(red: 1.0, green: 0.83, blue: 0.18, alpha: 1)
        case .blue: SKColor(red: 0.21, green: 0.46, blue: 1.0, alpha: 1)
        case .rose: SKColor(red: 1.0, green: 0.24, blue: 0.67, alpha: 1)
        case .green: SKColor(red: 0.12, green: 0.82, blue: 0.37, alpha: 1)
        case .orange: SKColor(red: 1.0, green: 0.51, blue: 0.12, alpha: 1)
        }
    }

    func setFusing(_ active: Bool) {
        fuseOutline.isHidden = !active
    }

    func highlight(_ active: Bool) {
        zPosition = active ? 10 : 1
        face.setScale(active ? 1.12 : 1)
        face.alpha = active ? 0.95 : 1
    }
}
