import AppKit

// Original game-board mark. Render each required resolution directly.
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
        let factor = CGFloat(pixels) / 1024
        NSGraphicsContext.current!.cgContext.scaleBy(x: factor, y: factor)
        let tile = NSBezierPath(roundedRect: NSRect(x: 64, y: 64, width: 896, height: 896),
                                xRadius: 202, yRadius: 202)
        NSGradient(starting: NSColor(srgbRed: 0.09, green: 0.27, blue: 0.27, alpha: 1),
                   ending: NSColor(srgbRed: 0.03, green: 0.09, blue: 0.14, alpha: 1))!.draw(in: tile, angle: -65)
        let gold = NSColor(srgbRed: 1, green: 0.84, blue: 0.55, alpha: 1)
        gold.setStroke()
        let board = NSBezierPath()
        board.lineWidth = 14
        for n in stride(from: 212, through: 812, by: 150) {
            board.move(to: NSPoint(x: n, y: 206))
            board.line(to: NSPoint(x: n, y: 818))
            board.move(to: NSPoint(x: 206, y: n))
            board.line(to: NSPoint(x: 818, y: n))
        }
        board.stroke()
        let disc = NSBezierPath(ovalIn: NSRect(x: 284, y: 284, width: 456, height: 456))
        NSColor(srgbRed: 0.76, green: 0.19, blue: 0.12, alpha: 1).setFill()
        disc.fill()
        disc.lineWidth = 22
        disc.stroke()
        let diamond = NSBezierPath()
        diamond.move(to: NSPoint(x: 512, y: 660))
        diamond.line(to: NSPoint(x: 386, y: 512))
        diamond.line(to: NSPoint(x: 512, y: 364))
        diamond.line(to: NSPoint(x: 638, y: 512))
        diamond.close()
        diamond.lineWidth = 38
        diamond.stroke()
        NSGraphicsContext.restoreGraphicsState()
        let filename = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try image.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(filename))
    }
}
