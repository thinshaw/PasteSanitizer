#!/usr/bin/env swift
import AppKit

let outputDir = "Sources/PasteSanitizer/Assets.xcassets/AppIcon.appiconset"

func render(pixels: Int) -> Data? {
    guard let ctx = CGContext(
        data: nil, width: pixels, height: pixels,
        bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
    ) else { return nil }

    let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = nsCtx

    let s = CGFloat(pixels)

    // Teal background
    NSColor(red: 0.12, green: 0.58, blue: 0.53, alpha: 1).setFill()
    NSBezierPath(rect: NSRect(x: 0, y: 0, width: s, height: s)).fill()

    // White scissors SF Symbol
    let cfg = NSImage.SymbolConfiguration(pointSize: s * 0.55, weight: .semibold)
        .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))
    if let sym = NSImage(systemSymbolName: "scissors", accessibilityDescription: nil)?
        .withSymbolConfiguration(cfg) {
        let sx = (s - sym.size.width) / 2
        let sy = (s - sym.size.height) / 2
        sym.draw(in: NSRect(x: sx, y: sy, width: sym.size.width, height: sym.size.height))
    }

    NSGraphicsContext.restoreGraphicsState()

    guard let cgImage = ctx.makeImage() else { return nil }
    return NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:])
}

let specs: [(String, Int)] = [
    ("icon_16x16.png",      16),
    ("icon_16x16@2x.png",   32),
    ("icon_32x32.png",      32),
    ("icon_32x32@2x.png",   64),
    ("icon_128x128.png",    128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png",    256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png",    512),
    ("icon_512x512@2x.png", 1024),
]

for (name, px) in specs {
    let path = "\(outputDir)/\(name)"
    if let data = render(pixels: px) {
        try! data.write(to: URL(fileURLWithPath: path))
        print("✓ \(name) (\(px)px)")
    } else {
        print("✗ failed: \(name)")
    }
}
print("Done.")
