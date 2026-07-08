// Renders the Spotlite app icon as a 1024×1024 PNG.
// Usage: swift tools/generate_icon.swift <output.png>
// Design: dark violet gradient squircle, white dashed capture region,
// green "on-air" record dot — the app's selection UI, as an icon.
import AppKit

let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".tmp/icon_1024.png"
let size = 1024

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: size,
    pixelsHigh: size,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fatalError("could not create bitmap")
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

let canvas = CGFloat(size)

// Background squircle (macOS icons carry their own rounded shape + margin).
let margin: CGFloat = 100
let bgRect = CGRect(x: margin, y: margin, width: canvas - 2 * margin, height: canvas - 2 * margin)
let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: 186, yRadius: 186)
bgPath.setClip()

NSGradient(colors: [
    NSColor(calibratedRed: 0.10, green: 0.08, blue: 0.28, alpha: 1),
    NSColor(calibratedRed: 0.38, green: 0.18, blue: 0.75, alpha: 1),
])!.draw(in: bgRect, angle: 90)

// Soft spotlight glow behind the region.
NSGradient(colors: [
    NSColor(calibratedWhite: 1, alpha: 0.28),
    NSColor(calibratedWhite: 1, alpha: 0),
])!.draw(
    fromCenter: CGPoint(x: canvas * 0.5, y: canvas * 0.56),
    radius: 0,
    toCenter: CGPoint(x: canvas * 0.5, y: canvas * 0.56),
    radius: 430,
    options: []
)

// White dashed capture region (16:10-ish, centered, room for the badge).
let regionRect = CGRect(x: 272, y: 322, width: 480, height: 360)
let region = NSBezierPath(roundedRect: regionRect, xRadius: 52, yRadius: 52)
region.lineWidth = 34
region.lineCapStyle = .round
region.setLineDash([84, 62], count: 2, phase: 42)
NSColor.white.setStroke()
region.stroke()

// Green "on-air" record dot on the bottom-right corner, with a background-colored
// ring so it reads as a badge over the dashed border.
let dotCenter = CGPoint(x: regionRect.maxX - 6, y: regionRect.minY + 6)
let ring = NSBezierPath(ovalIn: CGRect(x: dotCenter.x - 112, y: dotCenter.y - 112, width: 224, height: 224))
NSColor(calibratedRed: 0.13, green: 0.10, blue: 0.35, alpha: 1).setFill()
ring.fill()
let dot = NSBezierPath(ovalIn: CGRect(x: dotCenter.x - 80, y: dotCenter.y - 80, width: 160, height: 160))
NSColor(calibratedRed: 0.20, green: 0.84, blue: 0.42, alpha: 1).setFill()
dot.fill()

NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else {
    fatalError("could not encode PNG")
}
try! png.write(to: URL(fileURLWithPath: outputPath))
print("wrote \(outputPath)")
