// Draws AppIcon.icns: the menubar symbol in white on a graphite rounded square.
// Run once with: xcrun swift make-icon.swift (build.sh does it if the icon is missing).

import AppKit

let dir = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
let iconset = dir.appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try! FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

func render(_ pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let scale = CGFloat(pixels) / 1024

    // macOS icon grid: an 824pt rounded square centred on a 1024pt canvas.
    let square = NSRect(x: 100, y: 100, width: 824, height: 824).applying(
        .init(scaleX: scale, y: scale))
    let path = NSBezierPath(roundedRect: square, xRadius: 185 * scale, yRadius: 185 * scale)
    NSGradient(starting: NSColor(white: 0.42, alpha: 1), ending: NSColor(white: 0.18, alpha: 1))!
        .draw(in: path, angle: -90)

    let config = NSImage.SymbolConfiguration(pointSize: 440 * scale, weight: .semibold)
        .applying(.init(paletteColors: [.white]))
    let symbol = NSImage(
        systemSymbolName: "arrow.up.left.and.arrow.down.right", accessibilityDescription: nil)!
        .withSymbolConfiguration(config)!
    let size = symbol.size
    symbol.draw(
        in: NSRect(
            x: (CGFloat(pixels) - size.width) / 2, y: (CGFloat(pixels) - size.height) / 2,
            width: size.width, height: size.height))

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for points in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let name = factor == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
        try! render(points * factor).write(to: iconset.appendingPathComponent(name))
    }
}
