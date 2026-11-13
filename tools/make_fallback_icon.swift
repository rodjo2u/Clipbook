import CoreGraphics
import Foundation
import ImageIO

let iconset = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let preview = URL(fileURLWithPath: CommandLine.arguments[2])
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

func roundedRect(_ rect: CGRect, radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func draw(_ size: Int) throws -> CGImage {
    let space = CGColorSpaceCreateDeviceRGB()
    guard let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                                  bytesPerRow: 0, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
        throw NSError(domain: "ClipbookIcon", code: 1)
    }
    context.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
    context.translateBy(x: 0, y: 1024)
    context.scaleBy(x: 1, y: -1)
    context.setAllowsAntialiasing(true)

    context.saveGState()
    context.addPath(roundedRect(CGRect(x: 0, y: 0, width: 1024, height: 1024), radius: 224))
    context.clip()
    let colors = [
        CGColor(red: 0.12, green: 0.57, blue: 0.68, alpha: 1),
        CGColor(red: 0.06, green: 0.25, blue: 0.48, alpha: 1),
    ] as CFArray
    guard let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) else {
        throw NSError(domain: "ClipbookIcon", code: 2)
    }
    context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0),
                               end: CGPoint(x: 1024, y: 1024), options: [])
    context.restoreGState()

    // Saved marker behind the video frame.
    let marker = CGMutablePath()
    marker.move(to: CGPoint(x: 668, y: 204))
    marker.addLine(to: CGPoint(x: 756, y: 204))
    marker.addQuadCurve(to: CGPoint(x: 788, y: 236), control: CGPoint(x: 788, y: 204))
    marker.addLine(to: CGPoint(x: 788, y: 484))
    marker.addLine(to: CGPoint(x: 712, y: 436))
    marker.addLine(to: CGPoint(x: 636, y: 484))
    marker.addLine(to: CGPoint(x: 636, y: 236))
    marker.addQuadCurve(to: CGPoint(x: 668, y: 204), control: CGPoint(x: 636, y: 204))
    marker.closeSubpath()
    context.addPath(marker)
    context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.6))
    context.fillPath()

    // The open frame and play triangle are one bold silhouette at small sizes.
    let frame = CGMutablePath()
    frame.addPath(roundedRect(CGRect(x: 196, y: 324, width: 632, height: 400), radius: 104))
    frame.addPath(roundedRect(CGRect(x: 264, y: 392, width: 496, height: 264), radius: 40))
    context.addPath(frame)
    context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    context.drawPath(using: .eoFill)

    let play = CGMutablePath()
    play.move(to: CGPoint(x: 446, y: 438))
    play.addQuadCurve(to: CGPoint(x: 470, y: 424), control: CGPoint(x: 446, y: 420))
    play.addLine(to: CGPoint(x: 608, y: 496))
    play.addQuadCurve(to: CGPoint(x: 608, y: 524), control: CGPoint(x: 620, y: 510))
    play.addLine(to: CGPoint(x: 470, y: 596))
    play.addQuadCurve(to: CGPoint(x: 446, y: 582), control: CGPoint(x: 446, y: 600))
    play.closeSubpath()
    context.addPath(play)
    context.fillPath()

    // In and out markers make the selected time range visible.
    context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.48))
    context.addPath(roundedRect(CGRect(x: 324, y: 602, width: 376, height: 16), radius: 8))
    context.fillPath()
    context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    for (rect, radius): (CGRect, CGFloat) in [
        (CGRect(x: 380, y: 596, width: 264, height: 28), 14),
        (CGRect(x: 364, y: 574, width: 24, height: 72), 12),
        (CGRect(x: 636, y: 574, width: 24, height: 72), 12),
    ] {
        context.addPath(roundedRect(rect, radius: radius))
        context.fillPath()
    }

    guard let image = context.makeImage() else { throw NSError(domain: "ClipbookIcon", code: 3) }
    return image
}

func writePNG(_ image: CGImage, to url: URL) throws {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else {
        throw NSError(domain: "ClipbookIcon", code: 4)
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { throw NSError(domain: "ClipbookIcon", code: 5) }
}

let sizes: [(Int, [String])] = [
    (16, ["icon_16x16.png"]),
    (32, ["icon_16x16@2x.png", "icon_32x32.png"]),
    (64, ["icon_32x32@2x.png"]),
    (128, ["icon_128x128.png"]),
    (256, ["icon_128x128@2x.png", "icon_256x256.png"]),
    (512, ["icon_256x256@2x.png", "icon_512x512.png"]),
    (1024, ["icon_512x512@2x.png"]),
]
for (size, names) in sizes {
    let image = try draw(size)
    for name in names { try writePNG(image, to: iconset.appending(path: name)) }
    if size == 1024 { try writePNG(image, to: preview) }
}
