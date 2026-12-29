// Run with the macOS SDK. This generator is never bundled with the iOS app.
// Game Center crops to a circle. All essential shapes stay inside its safe area.
// The artwork is made of custom paths only. No typeface or symbol asset is used.
import Foundation
import CoreGraphics
import ImageIO

struct Catalog: Decodable {
    struct Entry: Decodable { let id: String, image: String }
    let achievements: [Entry]
}

enum ArtError: Error { case invalidCatalog, noCanvas, pngEncoding, invalidImage }

struct Paint {
    let light: Int
    let dark: Int
    init(_ top: Int, _ bottom: Int) { light = top; dark = bottom }
}

struct Medal {
    let canvas: CGContext
    let space: CGColorSpace
    let sky = Paint(0x6AECFF, 0x168AFC)
    let mint = Paint(0x75FFD3, 0x00BDA4)
    let honey = Paint(0xFFF58B, 0xFF9B17)
    let coral = Paint(0xFF9980, 0xFF3660)
    let iris = Paint(0xD7A9FF, 0x8250FA)
    let paper = Paint(0xFFFFFF, 0xC3EDFF)
    let ink = 0x20275C
    let white = 0xFFFFFF
    var hues: [Paint] { [mint, coral, honey, iris, sky] }

    init() throws {
        let profile = CGColorSpace(name: CGColorSpace.sRGB)!
        space = profile
        guard let context = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8,
                                      bytesPerRow: 4096, space: profile,
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            throw ArtError.noCanvas
        }
        canvas = context
        context.translateBy(x: 512, y: 512)
        context.scaleBy(x: 1, y: -1)
        context.setLineCap(.round)
        context.setLineJoin(.round)
    }

    func color(_ hex: Int, _ opacity: CGFloat = 1) -> CGColor {
        CGColor(red: CGFloat((hex >> 16) & 255) / 255,
                green: CGFloat((hex >> 8) & 255) / 255,
                blue: CGFloat(hex & 255) / 255, alpha: opacity)
    }

    func at(_ x: CGFloat, _ y: CGFloat, tilt: CGFloat = 0, scale: CGFloat = 1, _ action: () -> Void) {
        canvas.saveGState()
        canvas.translateBy(x: x, y: y)
        canvas.rotate(by: tilt * .pi / 180)
        canvas.scaleBy(x: scale, y: scale)
        action()
        canvas.restoreGState()
    }

    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> CGPath {
        CGPath(roundedRect: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h),
               cornerWidth: r, cornerHeight: r, transform: nil)
    }

    func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2),
               transform: nil)
    }

    func path(_ points: [(CGFloat, CGFloat)], closed: Bool = true) -> CGPath {
        let p = CGMutablePath()
        for (i, v) in points.enumerated() {
            let point = CGPoint(x: v.0, y: v.1)
            if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
        }
        if closed { p.closeSubpath() }
        return p
    }

    func fill(_ shape: CGPath, _ hex: Int, opacity: CGFloat = 1) {
        canvas.addPath(shape)
        canvas.setFillColor(color(hex, opacity))
        canvas.fillPath()
    }

    func edge(_ shape: CGPath, _ hex: Int, _ width: CGFloat, opacity: CGFloat = 1) {
        canvas.addPath(shape)
        canvas.setStrokeColor(color(hex, opacity))
        canvas.setLineWidth(width)
        canvas.strokePath()
    }

    func line(_ points: [(CGFloat, CGFloat)], _ hex: Int, _ width: CGFloat) {
        edge(path(points, closed: false), hex, width)
    }

    func shine(_ shape: CGPath, _ paint: Paint, rim: CGFloat = 0) {
        let rect = shape.boundingBoxOfPath
        canvas.saveGState()
        canvas.addPath(shape)
        canvas.clip()
        let stops = [color(paint.light), color(paint.dark)] as CFArray
        let gradient = CGGradient(colorsSpace: space, colors: stops, locations: nil)!
        canvas.drawLinearGradient(gradient, start: CGPoint(x: rect.midX, y: rect.minY),
                                  end: CGPoint(x: rect.midX, y: rect.maxY), options: [])
        canvas.restoreGState()
        if rim > 0 { edge(shape, white, rim, opacity: 0.94) }
    }

    // The rounded lip, inset face and short top reflection match the game tiles.
    func tile(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ paint: Paint, _ tilt: CGFloat = 0) {
        at(x, y, tilt: tilt, scale: size / 200) {
            let outline = box(0, 0, 200, 200, 47)
            fill(outline, paint.dark)
            edge(outline, white, 8)
            shine(box(0, -6, 174, 166, 35), paint, rim: 3)
            fill(box(-18, -64, 91, 12, 6), white, opacity: 0.86)
            fill(circle(44, -64, 6), white, opacity: 0.68)
        }
    }

    func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ paint: Paint, _ angle: CGFloat = 0) {
        at(x, y, tilt: angle) {
            var points: [(CGFloat, CGFloat)] = []
            for i in 0..<10 {
                let a = CGFloat(i) * .pi / 5
                let radius = i.isMultiple(of: 2) ? r : r * 0.55
                points.append((sin(a) * radius, -cos(a) * radius))
            }
            let shape = path(points)
            shine(shape, paint, rim: r * 0.08)
            fill(circle(-0.17 * r, -0.19 * r, 0.10 * r), white, opacity: 0.7)
        }
    }

    func glint(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        at(x, y, scale: r / 100) {
            fill(path([(0,-100),(21,-24),(80,0),(21,24),(0,100),(-21,24),(-80,0),(-21,-24)]), white)
        }
    }

    func backdrop(_ index: Int) {
        let colors = [Paint(0x0C96CB, 0x19388A), Paint(0x8951F4, 0x331878),
                      Paint(0x0AAE9A, 0x034967), Paint(0xF54989, 0x79185B),
                      Paint(0x336CF1, 0x291574)]
        shine(box(0, 0, 1024, 1024, 0), colors[index % colors.count])
        for i in 0..<20 {
            at(0, 0, tilt: CGFloat(i * 18 + index * 3)) {
                fill(path([(0,0),(-51,-510),(51,-510)]), white, opacity: 0.055)
            }
        }
        edge(circle(0, 0, 452), white, 10, opacity: 0.45)
        edge(circle(0, 0, 432), white, 3, opacity: 0.25)
        for i in 0..<16 {
            at(0, 0, tilt: CGFloat(i) * 22.5) {
                if i.isMultiple(of: 4) { glint(0, -392, 23) }
                else if i.isMultiple(of: 2) { fill(box(0,-391,21,21,6), white, opacity: 0.66) }
                else { fill(circle(0,-391,6), white, opacity: 0.62) }
            }
        }
    }

    func bolt() {
        let lightning = path([(-4,-269),(178,-269),(47,-52),(207,-52),(-110,271),
                              (-50,63),(-192,63)])
        shine(lightning, honey, rim: 16)
        line([(24,-211),(-86,-19)], white, 14)
    }

    func calendar(_ n: Int) {
        shine(box(0, 15, 494, 452, 68), paper, rim: 13)
        shine(box(0, -141, 494, 140, 49), n == 14 ? iris : coral, rim: 10)
        for x: CGFloat in [-135,135] {
            fill(circle(x,-145,35), ink, opacity: 0.55)
            shine(box(x,-201,43,133,21), honey, rim: 6)
        }
        switch n {
        case 7:
            line([(-78,-5),(76,-5),(-24,160)], ink, 46)
            star(104, 118, 54, honey, 11)
        case 14:
            line([(-164,28),(-106,-8),(-106,158)], ink, 42)
            line([(62,-9),(-3,94),(159,94)], ink, 42)
            line([(111,24),(111,158)], ink, 42)
            star(-204, 211, 82, honey, -13)
        default:
            line([(-120,69),(-40,146),(114,-2)], 0x029676, 57)
            glint(194,-2,45)
        }
    }

    func speedometer() {
        shine(circle(0, 0, 270), paper, rim: 14)
        fill(circle(0, 0, 235), ink)
        for i in 0...12 {
            at(0, 0, tilt: CGFloat(i * 20 - 120)) {
                let tint = i < 7 ? mint : (i < 10 ? honey : coral)
                shine(box(0,-185,26,58,12), tint)
            }
        }
        at(0, 0, tilt: 65) {
            shine(path([(-34,37),(0,-198),(34,37)]), coral, rim: 5)
        }
        shine(circle(0,0,41), honey, rim: 7)
        for i in 0..<3 { tile(CGFloat(i - 1) * 65, 129, 48, [mint,honey,coral][i]) }
    }

    func trophy() {
        for x: CGFloat in [-166,166] {
            edge(box(x,-97,166,184,68), 0xFFE282, 36)
        }
        shine(box(0,126,66,193,28), honey, rim: 9)
        shine(box(0,224,308,69,30), honey, rim: 10)
        let cup = CGMutablePath()
        cup.move(to: CGPoint(x: -183, y: -206))
        cup.addLine(to: CGPoint(x: 183, y: -206))
        cup.addCurve(to: CGPoint(x: -183, y: -206), control1: CGPoint(x: 194, y: 196),
                     control2: CGPoint(x: -194, y: 196))
        cup.closeSubpath()
        shine(cup, honey, rim: 14)
        shine(box(0,-216,422,51,25), honey, rim: 9)
        star(0,-70,96, coral)
        glint(220,-250,53)
    }

    func crown() {
        for side: CGFloat in [-1,1] {
            at(side * 110, 161, tilt: -side * 25) {
                shine(path([(-52,-92),(52,-92),(52,139),(0,98),(-52,139)]), coral, rim: 9)
            }
        }
        shine(path([(-276,-132),(-124,-12),(0,-236),(124,-12),(276,-132),(201,152),(-201,152)]),
              honey, rim: 15)
        shine(box(0,159,445,72,31), honey, rim: 11)
        for i in -1...1 {
            let x = CGFloat(i)
            tile(x * 137, 69, i == 0 ? 91 : 64, [mint,iris,coral][i + 1], 45)
            shine(circle(x * 276,i == 0 ? -231 : -132,31), honey, rim: 9)
        }
        glint(0,-68,52)
        glint(-161,-210,46)
        glint(161,-210,46)
    }

    func paint(_ slug: String, index: Int) throws {
        backdrop(index)
        switch slug {
        case "firstRush":
            for i in -1...1 {
                let y = CGFloat(i) * 83
                line([(i == 0 ? -322 : -275,y),(-100,y)], white, 25)
            }
            tile(63,-8,406,mint,12)
            at(63,-8,tilt: 12) {
                for x: CGFloat in [-48,47] {
                    line([(x-32,-58),(x+33,7),(x-32,72)], ink, 38)
                }
            }
        case "chainReaction":
            for i in 0..<4 {
                let x = CGFloat(i) * 138 - 207
                tile(x, i.isMultiple(of: 2) ? 72 : -72, 157, mint, -9)
            }
            glint(-184,-142,70)
            glint(184,142,70)
        case "unstoppable":
            for i in 0..<8 {
                at(0,0,tilt: CGFloat(i * 45)) { tile(0,-251,112,coral,12) }
            }
            at(0,0,scale: 0.64) { bolt() }
        case "blastOff":
            for i in 0..<4 {
                at(0,0,tilt: CGFloat(i * 90)) { tile(0,-199,171,sky) }
            }
            glint(0,0,126)
        case "crossfire":
            for i in 0..<4 {
                at(0,0,tilt: CGFloat(i * 90)) {
                    shine(box(0,-172,57,303,25), coral, rim: 8)
                    tile(-181,-181,104,honey,14)
                }
            }
            star(0,0,174,honey,-12)
        case "cleanSweep":
            at(0,0,tilt: -9) {
                edge(box(0,0,436,436,52), white, 14)
                for i in -1...1 {
                    let d = CGFloat(i) * 69
                    line([(-214+d,177+d),(89+d,-119+d)], mint.light, 31)
                }
                star(109,-114,165,honey,11)
            }
        case "starfall":
            for i in -1...1 {
                let x = CGFloat(i) * 182
                let y: CGFloat = i == 0 ? 126 : -35
                line([(x+70,y-177),(x,y)], white, 21)
                star(x,y,i == 0 ? 160 : 106,honey,CGFloat(i * 18))
            }
        case "breaker":
            at(0,0,tilt: -11) {
                tile(0,0,390,coral)
                line([(33,-196),(-60,-8),(31,-18),(-38,192)], ink, 33)
                tile(-222,-228,70,coral,-24)
                tile(250,175,69,coral,29)
            }
        case "demolition":
            for i in 0..<8 {
                at(0,0,tilt: CGFloat(i * 45)) {
                    tile(0,i.isMultiple(of: 2) ? -253 : -221,111,hues[i % 5],CGFloat(i * 17))
                }
            }
            glint(0,0,172)
        case "highRoller":
            for i in 0...2 {
                let h = CGFloat(119 + i * 97)
                shine(box(CGFloat(i - 1) * 154,212-h/2,120,h,28),[mint,sky,iris][i],rim: 8)
            }
            line([(-221,-20),(-80,-155),(-11,-96),(159,-255)], honey.light, 32)
            line([(47,-249),(159,-255),(151,-147)], honey.light, 32)
        case "millionaire":
            shine(circle(0,0,260),honey,rim: 14)
            edge(circle(0,0,222),0xBA5300,14,opacity: 0.6)
            line([(-154,-55),(-103,-92),(-103,89)],ink,42)
            line([(-15,89),(-15,-90),(66,6),(144,-90),(144,89)],ink,42)
            glint(190,-189,67)
        case "survivor":
            shine(path([(0,-279),(226,-176),(210,67),(149,171),(0,287),(-149,171),(-210,67),(-226,-176)]),
                  sky,rim: 16)
            let heart = CGMutablePath()
            heart.move(to: CGPoint(x: 0, y: 137))
            heart.addCurve(to: CGPoint(x: 0,y: -82), control1: CGPoint(x: -266,y: -59),
                           control2: CGPoint(x: -72,y: -185))
            heart.addCurve(to: CGPoint(x: 0,y: 137), control1: CGPoint(x: 72,y: -185),
                           control2: CGPoint(x: 266,y: -59))
            shine(heart,coral,rim: 12)
        case "overdrive": speedometer()
        case "speedDemon":
            for side: CGFloat in [-1,1] {
                for i in 0..<3 {
                    let y = CGFloat(i) * 77 - 119
                    let x = side * CGFloat(279 - i * 29)
                    line([(x,y),(side * 67,y+49)], white, 47)
                }
            }
            at(0,0,scale: 0.83) { bolt() }
        case "extraTime":
            shine(box(0,-259,132,83,21),coral,rim: 9)
            at(165,-176,tilt: 39) { shine(box(0,0,90,71,15),coral,rim: 9) }
            shine(circle(0,33,235),paper,rim: 15)
            fill(circle(0,33,200),ink)
            line([(-110,33),(110,33)],mint.light,65)
            line([(0,-77),(0,143)],mint.light,65)
        case "perfectDay": calendar(1)
        case "dedicated": at(0,0,tilt: 7) { calendar(7) }
        case "allRounder":
            for i in 0..<4 {
                at(0,0,tilt: CGFloat(i * 90)) { tile(-126,-126,220,hues[i],3) }
            }
            glint(0,0,123)
        case "collector":
            at(0,-83,tilt: -8) { shine(box(0,-15,470,220,69),iris,rim: 11) }
            tile(-138,-51,137,mint,-21)
            tile(0,-121,171,honey,15)
            tile(141,-52,141,coral,-12)
            shine(box(0,120,482,222,44),iris,rim: 12)
            shine(box(0,37,505,71,26),honey,rim: 8)
            shine(box(0,83,99,114,27),honey,rim: 7)
            fill(circle(0,76,21),ink)
            line([(0,76),(0,103)],ink,17)
        case "trendsetter":
            at(0,0,tilt: -43) {
                for i in 0..<4 {
                    let y = CGFloat(i * 62 - 93)
                    line([(-282,y),(64,y)],hues[i].light,51)
                }
                tile(126,0,295,iris,14)
                glint(124,0,99)
            }
            glint(-107,-167,61)
        case "regular": at(0,0,tilt: -8) { calendar(14) }
        case "taskmaster":
            shine(box(0,0,394,493,50),paper,rim: 12)
            shine(box(0,-223,199,85,26),honey,rim: 10)
            for i in 0..<3 {
                let y = CGFloat(i * 112 - 83)
                line([(-133,y),(-103,y+27),(-60,y-29)],0x008970,22)
                line([(-7,y),(124,y)],ink,18)
            }
        case "sevenStars":
            for i in 0..<6 {
                at(0,0,tilt: CGFloat(i * 60)) { star(0,-248,83,paper,CGFloat(-i * 60)) }
            }
            star(0,0,158,honey,9)
        case "personalBest": trophy()
        case "rushLegend": crown()
        case "chainTen":
            tile(-141,-80,260,mint,-12)
            tile(141,80,260,iris,12)
            at(0,0,tilt: 29) {
                for x: CGFloat in [-80,80] {
                    edge(box(x,0,185,114,57),ink,54)
                    edge(box(x,0,185,114,57),honey.light,32)
                }
                line([(-64,0),(64,0)],honey.light,34)
            }
            glint(-232,-202,45)
        case "chainMaster":
            at(0,85) {
                shine(box(0,0,336,294,55),iris,rim: 10)
                shine(circle(-165,0,64),iris,rim: 10)
                shine(circle(165,0,64),iris,rim: 10)
                star(0,0,99,honey)
            }
            at(0,-139,scale: 0.55) { crown() }
        case "beatThousand":
            for i in 0..<3 {
                let offset = CGFloat(i - 1) * 159
                tile(-159,offset,146,sky)
                if i != 0 { tile(offset,159,146,coral) }
            }
            line([(-302,70),(278,70)],white,24)
            glint(221,70,87)
        case "beatMaster":
            for x in 0..<3 {
                for y in 0...x {
                    tile(CGFloat(x-1)*155,155-CGFloat(y)*155,142,x == 2 ? coral : mint)
                }
            }
            at(-70,-62,scale: 0.89) { bolt() }
        case "mergeRank":
            tile(-124,-85,310,sky)
            line([(-183,-142),(-156,-166),(-98,-166),(-71,-136),(-71,-102),(-180,-6),(-65,-6)],white,29)
            tile(124,85,310,mint)
            line([(129,-3),(54,99),(199,99)],white,29)
            line([(155,39),(155,164)],white,29)
        case "mergeCrown":
            tile(0,55,449,honey)
            at(0,-159,scale: 0.54) { crown() }
            at(0,86) {
                line([(-174,-31),(-160,-52),(-126,-52),(-111,-35),(-111,-11),(-173,51),(-110,51)],ink,15)
                edge(box(-51,0,59,104,25),ink,15)
                line([(54,-52),(12,13),(82,13)],ink,15)
                line([(64,-18),(64,52)],ink,15)
                edge(box(141,-26,58,52,24),ink,15)
                edge(box(141,26,63,53,25),ink,15)
            }
            glint(214,208,59)
        default: throw ArtError.invalidCatalog
        }
    }

    func write(_ url: URL) throws {
        guard let image = canvas.makeImage(),
              let file = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)
        else { throw ArtError.pngEncoding }
        // 3,780 pixels/metre ≈ 96 ppi.
        let png: [CFString: Any] = [kCGImagePropertyPNGXPixelsPerMeter: 3780,
                                   kCGImagePropertyPNGYPixelsPerMeter: 3780]
        let metadata: [CFString: Any] = [kCGImagePropertyDPIWidth: 96, kCGImagePropertyDPIHeight: 96,
                                        kCGImagePropertyPNGDictionary: png]
        CGImageDestinationAddImage(file, image, metadata as CFDictionary)
        guard CGImageDestinationFinalize(file),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let decoded = CGImageSourceCreateImageAtIndex(source, 0, nil),
              decoded.width == 1024, decoded.height == 1024,
              decoded.colorSpace?.model == .rgb,
              let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
              let dpi = info[kCGImagePropertyDPIWidth as String] as? NSNumber, dpi.doubleValue >= 72
        else { throw ArtError.invalidImage }
    }
}

guard CommandLine.arguments.count == 3 else { throw ArtError.invalidCatalog }
let catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1])))
guard catalog.achievements.count == 31, Set(catalog.achievements.map(\.id)).count == 31 else {
    throw ArtError.invalidCatalog
}
let output = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
for (index, entry) in catalog.achievements.enumerated() {
    try autoreleasepool {
        let parts = entry.id.split(separator: ".")
        guard parts.count == 4, parts[0] == "droprush", parts[1] == "achievement", parts[3] == "v1",
              entry.image == entry.id + ".png" else { throw ArtError.invalidCatalog }
        let medal = try Medal()
        try medal.paint(String(parts[2]), index: index)
        try medal.write(output.appendingPathComponent(entry.image))
    }
}
print("PASS 31 unique 1024 × 1024 RGB Game Center icons with embedded resolution")
