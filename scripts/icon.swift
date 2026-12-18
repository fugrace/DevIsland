import AppKit

for n in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let px = n * scale
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let tr = NSAffineTransform()
    tr.scale(by: CGFloat(px) / 1024)
    tr.concat()
    let bg = NSBezierPath(
      roundedRect: NSRect(x: 92, y: 92, width: 840, height: 840), xRadius: 192, yRadius: 192)
    NSGradient(
      starting: NSColor(calibratedRed: 0.19, green: 0.2, blue: 0.27, alpha: 1),
      ending: NSColor(white: 0.018, alpha: 1))!.draw(in: bg, angle: -75)
    bg.lineWidth = 6
    NSColor.white.withAlphaComponent(0.18).setStroke()
    bg.stroke()
    let island = NSBezierPath(
      roundedRect: NSRect(x: 337, y: 760, width: 350, height: 98), xRadius: 49, yRadius: 49)
    NSColor.black.setFill()
    island.fill()
    NSColor(white: 0.25, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(x: 608, y: 786, width: 44, height: 44)).fill()
    let heights = [70, 155, 350, 525, 245, 115, 300, 435, 200, 90]
    for (i, h) in heights.enumerated() {
      let t = CGFloat(i) / 9
      NSColor(
        calibratedRed: 0.23 + 0.51 * t, green: 0.97 - 0.39 * t, blue: 0.77 + 0.23 * t, alpha: 1
      ).setFill()
      NSBezierPath(
        roundedRect: NSRect(x: 187 + i * 67, y: 464 - h / 2, width: 47, height: h), xRadius: 23,
        yRadius: 23
      ).fill()
    }
    NSGraphicsContext.restoreGraphicsState()
    let file = "build/DevIsland.iconset/icon_\(n)x\(n)" + (scale == 2 ? "@2x" : "") + ".png"
    try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: file))
  }
}
