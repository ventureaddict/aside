import AppKit
import Foundation

let output = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
let points: [NSPoint] = [NSPoint(x: 8, y: 3), NSPoint(x: 18, y: 3), NSPoint(x: 18, y: 7), NSPoint(x: 12, y: 7), NSPoint(x: 12, y: 12), NSPoint(x: 8, y: 16)]
for size in [16, 32, 64, 128, 256, 512, 1024] {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let scale = CGFloat(size) / 1024
    let transform = NSAffineTransform(); transform.scale(by: scale); transform.concat()
    NSColor(white: 0.065, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: 64, y: 64, width: 896, height: 896), xRadius: 198, yRadius: 198).fill()
    NSColor(white: 0.98, alpha: 1).setFill()
    for step in 0..<3 {
        let path = NSBezierPath()
        for (index, point) in points.enumerated() {
            let angle = Double(step) * .pi * 2 / 3
            let px = point.x - 16, py = point.y - 16
            let x = px * cos(angle) - py * sin(angle)
            let y = px * sin(angle) + py * cos(angle)
            let p = NSPoint(x: 512 + x * 22, y: 512 - y * 22)
            if index == 0 { path.move(to: p) } else { path.line(to: p) }
        }
        path.close(); path.fill()
    }
    NSGraphicsContext.restoreGraphicsState()
    let png = bitmap.representation(using: .png, properties: [:])!
    if size == 1024 { try png.write(to: output.deletingLastPathComponent().appendingPathComponent("AsideIcon.png")) }
    let names: [Int: [String]] = [16:["icon_16x16"],32:["icon_16x16@2x","icon_32x32"],64:["icon_32x32@2x"],128:["icon_128x128"],256:["icon_128x128@2x","icon_256x256"],512:["icon_256x256@2x","icon_512x512"],1024:["icon_512x512@2x"]]
    for name in names[size]! { try png.write(to: output.appendingPathComponent(name + ".png")) }
}
