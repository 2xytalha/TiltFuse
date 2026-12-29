import Foundation

/// Seven columns, six rows. Coordinates are measured from the top left.
enum Lesson: Int, CaseIterable, Sendable {
    case steer, three, four, five, ceiling
    case stars, missions, collection

    static func steps(startingRound: Bool) -> [Self] {
        startingRound ? allCases.filter(\.isInteractive) : allCases
    }

    var isInteractive: Bool {
        switch self {
        case .steer, .three, .four, .five, .ceiling: true
        case .stars, .missions, .collection: false
        }
    }

    var target: CGPoint {
        switch self {
        case .steer: CGPoint(x: 5, y: 5)
        case .ceiling: CGPoint(x: 3, y: 0)
        default: CGPoint(x: 3, y: 5)
        }
    }

    var start: CGPoint {
        CGPoint(x: self == .steer ? 1 : 3, y: self == .ceiling ? 5 : 1)
    }

    var neighbors: [Int] {
        switch self {
        case .three: [2, 4]
        case .four: [2, 4, 5]
        case .five: [1, 2, 4, 5]
        default: []
        }
    }

    func accepts(_ position: CGPoint) -> Bool {
        if self == .ceiling { return position.y <= 0.7 }
        return abs(position.x - target.x) <= 0.65 && position.y >= 4.3
    }

    func message(solved: Bool, tilt: Bool) -> GameText {
        switch self {
        case .steer: solved ? .nice : (tilt ? .steer : .dragOnly)
        case .three: solved ? .chainTip : .matchThree
        case .four: solved ? .crossTip : .matchFour
        case .five: solved ? .clear : .matchFive
        case .ceiling: solved ? .lineTip : .touchLine
        case .stars: solved ? .starsGuideTip : .starsGuide
        case .missions: solved ? .missionsGuideTip : .missionsGuide
        case .collection: solved ? .collectionGuideTip : .collectionGuide
        }
    }
}
