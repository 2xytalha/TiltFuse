import Foundation

struct EndlessRescue: Codable, Sendable {
    private var armed = true
    private(set) var remainingSpawns = 0
    private var favoredColors: Set<BlockColor> = []

    mutating func observe(fill: Double, pairColors: Set<BlockColor>) {
        if fill <= 0.65 { armed = true }
        guard armed, fill >= 0.70 else { return }
        armed = false
        guard remainingSpawns == 0, !pairColors.isEmpty else { return }
        favoredColors = pairColors
        remainingSpawns = 2
    }

    mutating func color(forSuccessfulSpawn palette: [BlockColor], roll: Double) -> BlockColor {
        let weights = palette.map { remainingSpawns > 0 && favoredColors.contains($0) ? 1.275 : 1.0 }
        var threshold = roll * weights.reduce(0, +)
        if remainingSpawns > 0 { remainingSpawns -= 1 }
        for (color, weight) in zip(palette, weights) {
            threshold -= weight
            if threshold < 0 { return color }
        }
        return palette.last ?? .mint
    }

    static func areaBelow(_ polygon: [PlayVector], line: Double) -> Double {
        guard var previous = polygon.last else { return 0 }
        var clipped: [PlayVector] = []
        for point in polygon {
            if (previous.y <= line) != (point.y <= line) {
                let fraction = (line - previous.y) / (point.y - previous.y)
                clipped.append(.init(x: previous.x + fraction * (point.x - previous.x), y: line))
            }
            if point.y <= line { clipped.append(point) }
            previous = point
        }
        guard var last = clipped.last else { return 0 }
        var twiceArea = 0.0
        for point in clipped {
            twiceArea += last.x * point.y - last.y * point.x
            last = point
        }
        return abs(twiceArea) / 2
    }
}

/// Only advance after a free spawn lane has been secured.
struct BlockPreview {
    private(set) var color: BlockColor

    mutating func consume(next: BlockColor) -> BlockColor {
        let shown = color
        color = next
        return shown
    }
}
