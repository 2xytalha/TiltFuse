import SpriteKit
import UIKit

/// Preview and gameplay share a single cached raster per cosmetic asset.
/// Large board backdrops remain a one-entry cache in ArcadeTextures.
@MainActor
enum CosmeticArt {
    struct Sample {
        let image: UIImage
        let texture: SKTexture
    }

    private static var trails: [TrailStyle: Sample] = [:]
    private static var particles: [BurstStyle: Sample] = [:]
    private static var fieldImages: [FieldStyle: UIImage] = [:]
    private static var fieldRasters: [FieldStyle: CGImage] = [:]

    static func clearCache(keeping trail: TrailStyle, burst: BurstStyle, field: FieldStyle) {
        trails = trails.filter { $0.key == trail }
        particles = particles.filter { $0.key == burst }
        fieldImages = fieldImages.filter { $0.key == field }
        fieldRasters = fieldRasters.filter { $0.key == field }
    }

    private static let clearPixel = SKTexture(data: Data([0, 0, 0, 0]), size: CGSize(width: 1, height: 1))

    /// Normalizes an asset image into an explicit 8-bit DeviceRGB premultiplied RGBA
    /// CGImage so SpriteKit Metal blending stays consistent across iPhone and iPad.
    private static func normalizedCGImage(named name: String) -> CGImage? {
        guard let source = UIImage(named: name)?.cgImage else {
            #if DEBUG
            assertionFailure("Missing Glossy Arcade asset: \(name)")
            #endif
            return nil
        }
        let width = source.width
        let height = source.height
        guard width > 0, height > 0,
              let context = CGContext(data: nil, width: width, height: height,
                                      bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return source
        }
        context.interpolationQuality = .high
        context.clear(CGRect(x: 0, y: 0, width: width, height: height))
        // Align the visible center of each 160px burst with the impact point.
        let origin: CGPoint
        switch name {
        case "GlossyBurstConfetti": origin = CGPoint(x: -1, y: -4)
        case "GlossyBurstCorona": origin = CGPoint(x: 1, y: -5)
        case "GlossyBurstCrystal": origin = CGPoint(x: 0, y: -3)
        case "GlossyBurstFireworks": origin = CGPoint(x: 1, y: -6)
        case "GlossyBurstLotus": origin = CGPoint(x: -1, y: -4)
        case "GlossyBurstSupernova": origin = CGPoint(x: 0, y: -1)
        default: origin = .zero
        }
        context.draw(source, in: CGRect(origin: origin, size: CGSize(width: width, height: height)))
        return context.makeImage() ?? source
    }

    private static func fallbackSample(size: CGSize, color: UIColor) -> Sample {
        let scale: CGFloat = 2
        let width = max(1, Int(ceil(size.width * scale)))
        let height = max(1, Int(ceil(size.height * scale)))
        guard let context = CGContext(data: nil, width: width, height: height,
                                      bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return Sample(image: UIImage(), texture: clearPixel)
        }
        context.setFillColor(color.withAlphaComponent(0.75).cgColor)
        context.fillEllipse(in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let cgImage = context.makeImage() else {
            return Sample(image: UIImage(), texture: clearPixel)
        }
        let texture = SKTexture(cgImage: cgImage)
        texture.filteringMode = .linear
        return Sample(image: UIImage(cgImage: cgImage, scale: scale, orientation: .up), texture: texture)
    }

    private static let pink = UIColor(red: 0.99, green: 0.22, blue: 0.45, alpha: 1)
    private static let violet = UIColor(red: 0.46, green: 0.20, blue: 1, alpha: 1)
    private static let amber = UIColor(red: 1, green: 0.69, blue: 0.06, alpha: 1)
    private static let azure = UIColor(red: 0.04, green: 0.53, blue: 1, alpha: 1)
    private static let aqua = UIColor(red: 0.03, green: 0.83, blue: 0.75, alpha: 1)
    private static let spectrum: [UIColor] = [pink, .orange, amber, aqua, azure, violet]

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
        let result: Sample
        if let cgImage = normalizedCGImage(named: style.glossyAsset) {
            let texture = SKTexture(cgImage: cgImage)
            texture.filteringMode = .linear
            result = Sample(image: UIImage(cgImage: cgImage, scale: 2, orientation: .up), texture: texture)
        } else {
            result = fallbackSample(size: CGSize(width: 24, height: 24), color: .systemOrange)
        }
        particles[style] = result
        return result
    }

    static func fieldCGImage(_ style: FieldStyle) -> CGImage? {
        if let cached = fieldRasters[style] { return cached }
        guard let cgImage = normalizedCGImage(named: style.glossyAsset) else { return nil }
        fieldRasters[style] = cgImage
        return cgImage
    }

    static func fieldPreview(_ style: FieldStyle) -> UIImage {
        if let cached = fieldImages[style] { return cached }
        let image: UIImage
        if let loaded = UIImage(named: style.glossyAsset) {
            image = loaded
        } else {
            #if DEBUG
            assertionFailure("Missing Glossy Arcade field asset: \(style.glossyAsset)")
            #endif
            image = UIImage()
        }
        fieldImages[style] = image
        return image
    }
}
