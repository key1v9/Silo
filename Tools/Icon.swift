import AppKit
let dir = URL(fileURLWithPath: ".build/Silo.iconset")
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let side = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let factor = CGFloat(side) / 1024
        NSGraphicsContext.current!.cgContext.scaleBy(x: factor, y: factor)
        let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 192, yRadius: 192)
        NSGradient(starting: NSColor(white: 0.27, alpha: 1), ending: NSColor(white: 0.06, alpha: 1))!.draw(in: tile, angle: -90)
        for i in 0...3 {
            let arc = NSBezierPath()
            let angle = CGFloat(i) * 90
            arc.appendArc(withCenter: NSPoint(x: 512, y: 512), radius: 252, startAngle: angle + 12, endAngle: angle + 78)
            arc.lineWidth = 65
            arc.lineCapStyle = .round
            (i == 0 ? NSColor.systemMint : NSColor.white).setStroke()
            arc.stroke()
        }
        NSColor.white.setFill()
        for x in [424, 540] {
            NSBezierPath(roundedRect: NSRect(x: x, y: 412, width: 60, height: 200), xRadius: 30, yRadius: 30).fill()
        }
        NSGraphicsContext.current = nil
        let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(name))
    }
}
