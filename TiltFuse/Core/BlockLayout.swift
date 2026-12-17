import Foundation

/// Single source of truth for visual size, collision shape, and match padding.
enum BlockLayout {
    static let side = 47.0
    static let chamferFraction = 0.12
    static let faceInset = 1.0
    static let matchPadding = 4.5
    static let scanInterval = 0.05
    static let confirmationTime = 0.045

    // Conservative radius for any rotation, including the visible square.
    static let radius = side / sqrt(2)
    static let dragMargin = ceil(radius) + 2
    static let spawnClearance = 2 * radius + 2

    static func initialPairPosition(column: Int, member: Int) -> PlayVector {
        let center = 60 + Double(column)*80
        let offset = (side+2)/2 * (member == 0 ? -1.0 : 1.0)
        return .init(x: center+offset, y: 100+Double(column%2)*65)
    }
}
