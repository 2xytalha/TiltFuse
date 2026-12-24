import SpriteKit
import UIKit

/// Preview and gameplay share a single small raster per effect. The large
/// backdrop remains a one-entry cache in ArcadeTextures.
@MainActor
enum CosmeticArt {
    struct Sample {
        let image: UIImage
        let texture: SKTexture
    }

    private static var trails: [TrailStyle: Sample] = [:]
    private static var particles: [BurstStyle: Sample] = [:]
    private static var fields: [FieldStyle: UIImage] = [:]

    private static let pink = UIColor(red: 0.99, green: 0.22, blue: 0.45, alpha: 1)
    private static let violet = UIColor(red: 0.46, green: 0.20, blue: 1, alpha: 1)
    private static let amber = UIColor(red: 1, green: 0.69, blue: 0.06, alpha: 1)
    private static let azure = UIColor(red: 0.04, green: 0.53, blue: 1, alpha: 1)
    private static let aqua = UIColor(red: 0.03, green: 0.83, blue: 0.75, alpha: 1)
    private static let spectrum: [UIColor] = [pink, .orange, amber, aqua, azure, violet]

    private static let clearPixel = SKTexture(data: Data([0, 0, 0, 0]), size: CGSize(width: 1, height: 1))

    private static func raster(size: CGSize, draw: (CGContext) -> Void) -> CGImage? {
        let scale: CGFloat = 2
        guard let context = CGContext(data: nil, width: Int(ceil(size.width * scale)),
                                      height: Int(ceil(size.height * scale)), bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.scaleBy(x: scale, y: scale)
        context.clear(CGRect(origin: .zero, size: size))
        // Match UIKit top-down coordinate space for existing cosmetic artwork.
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1, y: -1)
        draw(context)
        return context.makeImage()
    }

    private static func sample(size: CGSize, draw: (CGContext) -> Void) -> Sample {
        guard let cgImage = raster(size: size, draw: draw) else {
            return Sample(image: UIImage(), texture: clearPixel)
        }
        let texture = SKTexture(cgImage: cgImage)
        texture.filteringMode = .linear
        return Sample(image: UIImage(cgImage: cgImage, scale: 2, orientation: .up), texture: texture)
    }

    private static func image(size: CGSize, draw: (CGContext) -> Void) -> UIImage {
        guard let cgImage = raster(size: size, draw: draw) else { return UIImage() }
        return UIImage(cgImage: cgImage, scale: 2, orientation: .up)
    }

    static func ribbon(_ style: TrailStyle) -> Sample {
        if let cached = trails[style] { return cached }
        let result = sample(size: CGSize(width: 36, height: 210)) { c in
            c.setLineCap(.round)
            c.setLineJoin(.round)
            switch style {
            case .electric:
                let points: [CGPoint] = [.init(x: 16, y: 0), .init(x: 29, y: 41), .init(x: 9, y: 72),
                                         .init(x: 25, y: 75), .init(x: 5, y: 121), .init(x: 26, y: 146),
                                         .init(x: 10, y: 163), .init(x: 18, y: 210)]
                for (color, width) in [(violet, 9.0), (azure, 6.0), (UIColor.white, 2.5)] {
                    c.addLines(between: points)
                    c.setLineWidth(width)
                    c.setStrokeColor(color.cgColor)
                    c.strokePath()
                }
            case .pulse:
                for step in 0..<10 {
                    let y = CGFloat(step * 21)
                    let half = CGFloat(4 + step)
                    c.move(to: CGPoint(x: 18 - half, y: y))
                    c.addQuadCurve(to: CGPoint(x: 18 + half, y: y), control: CGPoint(x: 18, y: y + 28))
                    c.setStrokeColor((step.isMultiple(of: 2) ? pink : violet).cgColor)
                    c.setLineWidth(5)
                    c.strokePath()
                }
            case .comet, .slipstream, .solar:
                let colors = style == .slipstream ? [azure, .white, aqua] : [pink, amber, .white]
                for i in 0..<3 {
                    let x = CGFloat(6 + i * 12)
                    let y = CGFloat(i == 1 ? 0 : 48 + i * 22)
                    c.move(to: CGPoint(x: x, y: y))
                    c.addLine(to: CGPoint(x: x, y: 210))
                    c.setLineWidth(style == .slipstream ? 5 : 10)
                    c.setStrokeColor(colors[i].cgColor)
                    c.strokePath()
                }
                if style == .comet {
                    c.setFillColor(UIColor.white.cgColor)
                    for i in 0..<6 { c.fillEllipse(in: CGRect(x: i.isMultiple(of: 2) ? 4 : 25, y: CGFloat(i * 20), width: 6, height: 6)) }
                } else if style == .solar {
                    for i in 0..<5 {
                        let center = CGPoint(x: 18, y: CGFloat(i * 36 + 32))
                        c.addArc(center: center, radius: 14, startAngle: 0, endAngle: .pi, clockwise: false)
                        c.setStrokeColor(UIColor.white.cgColor)
                        c.setLineWidth(3)
                        c.strokePath()
                    }
                }
            case .classic, .rainbow, .borealis:
                let palette: [UIColor] = style == .rainbow ? spectrum : (style == .classic ? [azure] : [violet, aqua, .white, azure])
                let width = CGFloat(36) / CGFloat(palette.count)
                for (i, color) in palette.enumerated() {
                    let x = (CGFloat(i) + 0.5) * width
                    c.move(to: CGPoint(x: 18, y: 0))
                    c.addCurve(to: CGPoint(x: x, y: 210),
                               control1: CGPoint(x: style == .borealis ? 37 : 18, y: 58),
                               control2: CGPoint(x: style == .borealis ? -4 : x, y: 118))
                    c.setStrokeColor(color.cgColor)
                    c.setLineWidth(width + 0.4)
                    c.strokePath()
                }
            }
            if let fade = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                     colors: [UIColor.clear.cgColor, UIColor.white.withAlphaComponent(0.87).cgColor] as CFArray,
                                     locations: nil) {
                c.setBlendMode(.destinationIn)
                c.drawLinearGradient(fade, start: .zero, end: CGPoint(x: 0, y: 210), options: [])
            }
        }
        trails[style] = result
        return result
    }

    static func particle(_ style: BurstStyle) -> Sample {
        if let cached = particles[style] { return cached }
        let result = sample(size: CGSize(width: 16, height: 16)) { c in
            c.translateBy(x: 8, y: 8)
            switch style {
            case .classic, .crystal:
                c.setFillColor((style == .classic ? azure : violet).cgColor)
                c.addLines(between: [CGPoint(x: -5, y: 2), .init(x: 0, y: -8), .init(x: 5, y: 2), .init(x: 0, y: 8)])
                c.fillPath()
                c.setFillColor(UIColor.cyan.cgColor)
                c.addLines(between: [CGPoint(x: -5, y: 2), .init(x: 0, y: -8), .init(x: 0, y: 8)])
                c.fillPath()
            case .confetti, .fireworks:
                c.setLineCap(.round)
                let colors: [UIColor] = [azure, pink, amber]
                for i in 0...2 {
                    let x = CGFloat((i - 1) * 5)
                    c.setStrokeColor(colors[i].cgColor)
                    c.setLineWidth(style == .confetti ? 4 : 2)
                    let y = CGFloat(i == 1 ? -6 : -2)
                    c.move(to: CGPoint(x: x, y: y))
                    c.addLine(to: CGPoint(x: style == .confetti ? x : 0, y: style == .confetti ? y + 7 : 7))
                    c.strokePath()
                }
            case .lotus:
                for i in 0..<5 {
                    c.setFillColor((i.isMultiple(of: 2) ? pink : violet).cgColor)
                    c.fillEllipse(in: CGRect(x: -2.2, y: -8, width: 4.4, height: 9))
                    c.rotate(by: 2 * .pi / 5)
                }
                c.setFillColor(amber.cgColor)
                c.fillEllipse(in: CGRect(x: -2, y: -2, width: 4, height: 4))
            case .supernova, .corona:
                if style == .corona {
                    c.setStrokeColor(amber.cgColor)
                    c.setLineWidth(2)
                    c.strokeEllipse(in: CGRect(x: -6, y: -6, width: 12, height: 12))
                }
                for i in 0..<4 {
                    c.setFillColor((i.isMultiple(of: 2) ? UIColor.orange : amber).cgColor)
                    c.addLines(between: [CGPoint(x: -3, y: 0), .init(x: 0, y: -8), .init(x: 3, y: 0)])
                    c.fillPath()
                    c.rotate(by: .pi / 2)
                }
                c.setFillColor(UIColor.white.cgColor)
                c.fillEllipse(in: CGRect(x: -2, y: -2, width: 4, height: 4))
            }
        }
        particles[style] = result
        return result
    }

    static func fieldPreview(_ style: FieldStyle) -> UIImage {
        if let cached = fields[style] { return cached }
        let size = CGSize(width: 280, height: 100)
        let source = image(size: size) { c in
            c.translateBy(x: 0, y: size.height)
            c.scaleBy(x: 1, y: -1)
            drawField(style, context: c, size: size)
        }
        fields[style] = source
        return source
    }

    /// Layer translucent illustrations over the live spectrum. No per-frame
    /// animation, extra nodes, textures per frame or random generator.
    static func drawField(_ style: FieldStyle, context c: CGContext, size: CGSize) {
        c.saveGState()
        defer { c.restoreGState() }
        let width = size.width, height = size.height
        let ink: UIColor = switch style {
        case .classic: azure
        case .ocean: aqua
        case .sunset: .orange
        case .sakura: pink
        case .orbit: azure
        case .twilight: violet
        case .palace: amber
        }
        if let wash = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: [ink.withAlphaComponent(0.34).cgColor, ink.withAlphaComponent(0.05).cgColor] as CFArray,
                                 locations: nil) {
            c.drawLinearGradient(wash, start: .zero, end: CGPoint(x: 0, y: height), options: [])
        }
        switch style {
        case .classic:
            c.setStrokeColor(azure.withAlphaComponent(0.22).cgColor)
            for i in 0...14 {
                let p = CGFloat(i * 20)
                c.move(to: CGPoint(x: p, y: 0)); c.addLine(to: CGPoint(x: p, y: height))
                c.move(to: CGPoint(x: 0, y: p)); c.addLine(to: CGPoint(x: width, y: p))
            }
            c.strokePath()
        case .ocean, .sunset, .twilight:
            if style != .ocean {
                let diameter = min(width, height) * 0.26
                let circle = CGRect(x: width * 0.66, y: height * 0.50, width: diameter, height: diameter)
                c.setFillColor((style == .sunset ? amber : UIColor.white).withAlphaComponent(0.60).cgColor)
                c.fillEllipse(in: circle)
                if style == .twilight {
                    c.setBlendMode(.clear)
                    c.fillEllipse(in: circle.offsetBy(dx: diameter * 0.26, dy: diameter * 0.08))
                    c.setBlendMode(.normal)
                }
            }
            for layer in 0...2 {
                let y = height * (0.46 - 0.12 * CGFloat(layer))
                c.move(to: CGPoint(x: 0, y: y))
                let dy = (layer.isMultiple(of: 2) ? 1 : -1) * height * 0.20
                c.addCurve(to: CGPoint(x: width, y: y), control1: CGPoint(x: width * 0.32, y: y + dy),
                           control2: CGPoint(x: width * 0.70, y: y - dy))
                c.addLine(to: CGPoint(x: width, y: 0))
                c.addLine(to: .zero)
                c.setFillColor((style == .sunset ? pink : (style == .ocean ? azure : violet)).withAlphaComponent(0.14).cgColor)
                c.fillPath()
            }
        case .sakura:
            for i in 0..<24 {
                let x = width * CGFloat((i * 61 + 7) % 100) / 100
                let y = height * CGFloat((i * 41 + 23) % 100) / 100
                c.saveGState()
                c.translateBy(x: x, y: y)
                c.rotate(by: CGFloat(i) * 0.82)
                c.setFillColor((i.isMultiple(of: 3) ? UIColor.white : pink).withAlphaComponent(0.29).cgColor)
                let radius = min(width, height) * 0.043
                c.fillEllipse(in: CGRect(x: -radius * 0.5, y: -radius, width: radius, height: radius * 2))
                c.restoreGState()
            }
        case .orbit:
            c.translateBy(x: width / 2, y: height / 2)
            c.rotate(by: -.pi / 5)
            for i in 1...4 {
                let a = width * CGFloat(i) * 0.21
                let b = height * CGFloat(i) * 0.15
                c.setStrokeColor(violet.withAlphaComponent(0.22).cgColor)
                c.setLineWidth(1.4)
                c.strokeEllipse(in: CGRect(x: -a, y: -b, width: 2 * a, height: 2 * b))
                c.setFillColor(azure.withAlphaComponent(0.28).cgColor)
                c.fillEllipse(in: CGRect(x: -8, y: (i.isMultiple(of: 2) ? b : -b) - 8, width: 16, height: 16))
            }
        case .palace:
            let span = width / 5
            for i in 0..<5 {
                let x = CGFloat(i) * span
                let y = height * (i == 2 ? 0.54 : 0.40)
                c.setStrokeColor(UIColor.orange.withAlphaComponent(0.23).cgColor)
                c.setLineWidth(4)
                c.move(to: CGPoint(x: x, y: 0))
                c.addLine(to: CGPoint(x: x, y: y))
                c.addArc(center: CGPoint(x: x + span / 2, y: y), radius: span / 2, startAngle: .pi, endAngle: 0, clockwise: true)
                c.addLine(to: CGPoint(x: x + span, y: 0))
                c.strokePath()
            }
        }
    }
}
