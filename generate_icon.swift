#!/usr/bin/env swift
import AppKit

let sizes: [(String, CGFloat)] = [
    ("icon_16x16", 16),
    ("icon_16x16@2x", 32),
    ("icon_32x32", 32),
    ("icon_32x32@2x", 64),
    ("icon_128x128", 128),
    ("icon_128x128@2x", 256),
    ("icon_256x256", 256),
    ("icon_256x256@2x", 512),
    ("icon_512x512", 512),
    ("icon_512x512@2x", 1024),
]

let scriptDir = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
let iconsetDir = scriptDir.appendingPathComponent("AppIcon.iconset")

let fm = FileManager.default
try? fm.removeItem(at: iconsetDir)
try fm.createDirectory(at: iconsetDir, withIntermediateDirectories: true)

for (name, size) in sizes {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()

    // Orange rounded-rect background
    let cornerRadius = size * 0.2
    let path = NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: size, height: size), xRadius: cornerRadius, yRadius: cornerRadius)
    NSColor(red: 1.0, green: 0.6, blue: 0.0, alpha: 1.0).setFill()
    path.fill()

    // Draw bolt symbol in white
    if let symbol = NSImage(systemSymbolName: "bolt.fill", accessibilityDescription: nil) {
        let config = NSImage.SymbolConfiguration(pointSize: size * 0.55, weight: .bold)
        let configured = symbol.withSymbolConfiguration(config) ?? symbol
        let symbolSize = configured.size
        let origin = NSPoint(
            x: (size - symbolSize.width) / 2,
            y: (size - symbolSize.height) / 2
        )
        configured.draw(in: NSRect(origin: origin, size: symbolSize),
                       from: .zero, operation: .sourceOver, fraction: 1.0)
    }

    image.unlockFocus()

    guard let tiffData = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiffData),
          let pngData = bitmap.representation(using: .png, properties: [:]) else {
        print("Failed to generate \(name)")
        continue
    }

    let pngURL = iconsetDir.appendingPathComponent("\(name).png")
    try pngData.write(to: pngURL)
}

// Convert iconset to icns
let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", iconsetDir.path, "-o", scriptDir.appendingPathComponent("AppIcon.icns").path]
try process.run()
process.waitUntilExit()

if process.terminationStatus == 0 {
    try? fm.removeItem(at: iconsetDir)
    print("Generated AppIcon.icns")
} else {
    print("iconutil failed with status \(process.terminationStatus)")
    exit(1)
}
