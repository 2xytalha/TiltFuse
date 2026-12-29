import SpriteKit

@MainActor
final class BlockNode: SKNode {
    static let side = CGFloat(BlockLayout.side)
    let id: BlockID
    private(set) var blockColor: BlockColor
    let face: SKSpriteNode
    private let fuseOutline: SKSpriteNode
    private let theme: BlockTheme
    private var symbols: Bool

    init(id: BlockID, color: BlockColor, theme: BlockTheme, symbols: Bool = false) {
        self.id = id
        blockColor = color
        self.theme = theme
        self.symbols = symbols
        let size = CGSize(width: ArcadeTextures.tileSide, height: ArcadeTextures.tileSide)
        face = SKSpriteNode(texture: ArcadeTextures.tile(color, theme: theme, symbols: symbols), color: .white, size: size)
        fuseOutline = SKSpriteNode(texture: ArcadeTextures.fuseRing, color: .white, size: size)
        super.init()
        physicsBody = BodyFactory.block(side: Self.side)
        addChild(face)
        fuseOutline.isHidden = true
        fuseOutline.zPosition = 1
        face.addChild(fuseOutline)
    }

    required init?(coder: NSCoder) { return nil }

    static func tint(_ color: BlockColor) -> SKColor {
        switch color {
        case .mint: SKColor(red: 0.02, green: 0.85, blue: 0.83, alpha: 1)
        case .coral: SKColor(red: 1.00, green: 0.20, blue: 0.28, alpha: 1)
        case .violet: SKColor(red: 0.58, green: 0.28, blue: 1.00, alpha: 1)
        case .honey: SKColor(red: 1.00, green: 0.83, blue: 0.07, alpha: 1)
        case .blue: SKColor(red: 0.13, green: 0.48, blue: 1.00, alpha: 1)
        case .rose: SKColor(red: 1.00, green: 0.19, blue: 0.72, alpha: 1)
        case .green: SKColor(red: 0.24, green: 0.86, blue: 0.28, alpha: 1)
        case .orange: SKColor(red: 1.00, green: 0.46, blue: 0.045, alpha: 1)
        case .lime: SKColor(red: 0.74, green: 0.95, blue: 0.04, alpha: 1)
        case .indigo: SKColor(red: 0.21, green: 0.13, blue: 0.73, alpha: 1)
        case .ice: SKColor(red: 0.26, green: 0.79, blue: 1.00, alpha: 1)
        }
    }

    func recolor(to color: BlockColor) {
        blockColor = color
        if let trail = childNode(withName: "descent") as? SKSpriteNode {
            trail.color = Self.tint(color)
            for case let emitter as SKEmitterNode in trail.children { emitter.particleColor = trail.color }
        }
        face.texture = ArcadeTextures.tile(color, theme: theme, symbols: symbols)
    }


    func setSymbols(_ enabled: Bool) {
        guard symbols != enabled else { return }
        symbols = enabled
        face.texture = ArcadeTextures.tile(blockColor, theme: theme, symbols: enabled)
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

extension BlockColor {
    var title: GameText {
        switch self {
        case .mint: .mint
        case .coral: .coral
        case .violet: .violet
        case .honey: .honey
        case .blue: .blue
        case .rose: .rose
        case .green: .green
        case .orange: .orange
        case .lime: .lime
        case .indigo: .indigo
        case .ice: .ice
        }
    }
}
