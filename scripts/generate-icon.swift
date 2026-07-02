import AppKit
import Foundation

let outputURL = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "dist/AppIcon.iconset")
let fileManager = FileManager.default
try fileManager.removeItemIfExists(at: outputURL)
try fileManager.createDirectory(at: outputURL, withIntermediateDirectories: true)

let sizes: [(name: String, pixels: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for size in sizes {
    let image = drawIcon(pixelSize: size.pixels)
    let url = outputURL.appendingPathComponent(size.name)
    try image.writePNG(to: url)
}

func drawIcon(pixelSize: Int) -> NSImage {
    let size = NSSize(width: pixelSize, height: pixelSize)
    let image = NSImage(size: size)
    let scale = CGFloat(pixelSize) / 1024.0

    image.lockFocus()
    defer { image.unlockFocus() }

    NSColor.clear.setFill()
    NSRect(origin: .zero, size: size).fill()

    drawRoundedRect(
        rect: scaledRect(x: 72, y: 72, width: 880, height: 880, scale: scale),
        radius: 210 * scale,
        color: NSColor(red: 0.08, green: 0.11, blue: 0.18, alpha: 1)
    )

    drawRoundedRect(
        rect: scaledRect(x: 118, y: 118, width: 788, height: 788, scale: scale),
        radius: 178 * scale,
        color: NSColor(red: 0.12, green: 0.18, blue: 0.29, alpha: 1)
    )

    drawBrowserCard(
        rect: scaledRect(x: 238, y: 548, width: 548, height: 274, scale: scale),
        radius: 46 * scale,
        topColor: NSColor(red: 0.29, green: 0.76, blue: 0.86, alpha: 1),
        bodyColor: NSColor(red: 0.93, green: 0.98, blue: 1.0, alpha: 1),
        scale: scale
    )

    drawBrowserCard(
        rect: scaledRect(x: 190, y: 376, width: 548, height: 274, scale: scale),
        radius: 46 * scale,
        topColor: NSColor(red: 0.98, green: 0.74, blue: 0.25, alpha: 1),
        bodyColor: NSColor(red: 1.0, green: 0.97, blue: 0.88, alpha: 1),
        scale: scale
    )

    drawBrowserCard(
        rect: scaledRect(x: 286, y: 204, width: 548, height: 274, scale: scale),
        radius: 46 * scale,
        topColor: NSColor(red: 0.56, green: 0.44, blue: 0.96, alpha: 1),
        bodyColor: NSColor(red: 0.95, green: 0.93, blue: 1.0, alpha: 1),
        scale: scale
    )

    drawHubGlyph(scale: scale)

    return image
}

func drawBrowserCard(
    rect: NSRect,
    radius: CGFloat,
    topColor: NSColor,
    bodyColor: NSColor,
    scale: CGFloat
) {
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
    shadow.shadowBlurRadius = 26 * scale
    shadow.shadowOffset = NSSize(width: 0, height: -12 * scale)
    shadow.set()

    drawRoundedRect(rect: rect, radius: radius, color: bodyColor)
    NSShadow().set()

    let chromeRect = NSRect(x: rect.minX, y: rect.maxY - 86 * scale, width: rect.width, height: 86 * scale)
    let clip = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    clip.addClip()
    topColor.setFill()
    chromeRect.fill()

    for index in 0..<3 {
        NSColor.white.withAlphaComponent(0.95).setFill()
        let dot = NSRect(
            x: rect.minX + (42 + CGFloat(index) * 44) * scale,
            y: rect.maxY - 56 * scale,
            width: 20 * scale,
            height: 20 * scale
        )
        NSBezierPath(ovalIn: dot).fill()
    }
}

func drawHubGlyph(scale: CGFloat) {
    let center = NSPoint(x: 512 * scale, y: 512 * scale)
    let nodes = [
        NSPoint(x: 352 * scale, y: 646 * scale),
        NSPoint(x: 672 * scale, y: 646 * scale),
        NSPoint(x: 512 * scale, y: 306 * scale)
    ]

    let line = NSBezierPath()
    line.lineWidth = 34 * scale
    line.lineCapStyle = .round
    line.lineJoinStyle = .round
    NSColor(red: 0.08, green: 0.12, blue: 0.20, alpha: 0.78).setStroke()

    for node in nodes {
        line.move(to: center)
        line.line(to: node)
    }
    line.stroke()

    NSColor.white.setFill()
    NSBezierPath(ovalIn: NSRect(x: center.x - 70 * scale, y: center.y - 70 * scale, width: 140 * scale, height: 140 * scale)).fill()

    NSColor(red: 0.08, green: 0.12, blue: 0.20, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(x: center.x - 34 * scale, y: center.y - 34 * scale, width: 68 * scale, height: 68 * scale)).fill()

    for node in nodes {
        NSColor.white.setFill()
        NSBezierPath(ovalIn: NSRect(x: node.x - 42 * scale, y: node.y - 42 * scale, width: 84 * scale, height: 84 * scale)).fill()
    }
}

func drawRoundedRect(rect: NSRect, radius: CGFloat, color: NSColor) {
    color.setFill()
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
}

func scaledRect(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, scale: CGFloat) -> NSRect {
    NSRect(x: x * scale, y: y * scale, width: width * scale, height: height * scale)
}

extension NSImage {
    func writePNG(to url: URL) throws {
        guard let tiff = tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else {
            throw IconGenerationError.pngEncodingFailed
        }

        try png.write(to: url)
    }
}

extension FileManager {
    func removeItemIfExists(at url: URL) throws {
        if fileExists(atPath: url.path) {
            try removeItem(at: url)
        }
    }
}

enum IconGenerationError: Error {
    case pngEncodingFailed
}
