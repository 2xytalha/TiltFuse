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

    private static let clearPixel = SKTexture(data: Data([0, 0, 0, 0]), size: CGSize(width: 1, height: 1))

    /// Normalizes an asset image into an explicit 8-bit DeviceRGB premultiplied RGBA
    /// CGImage so SpriteKit Metal blending stays consistent across iPhone and iPad.
    private static func normalizedCGImage(named name: String, flipVertically: Bool = false) -> CGImage? {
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
        if flipVertically {
            // Trail source PNGs have their bright head at the top and fading tail at the bottom;
            // flip once so SpriteKit (anchorPoint 0.5, 0) and previews place the head at the bottom.
            context.translateBy(x: 0, y: CGFloat(height))
            context.scaleBy(x: 1, y: -1)
        }
        context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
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

    static func ribbon(_ style: TrailStyle) -> Sample {
        if let cached = trails[style] { return cached }
        let result: Sample
        if let cgImage = normalizedCGImage(named: style.glossyAsset, flipVertically: true) {
            let texture = SKTexture(cgImage: cgImage)
            texture.filteringMode = .linear
            result = Sample(image: UIImage(cgImage: cgImage, scale: 2, orientation: .up), texture: texture)
        } else {
            result = fallbackSample(size: CGSize(width: 32, height: 128), color: .systemBlue)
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
