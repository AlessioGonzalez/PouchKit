import AppKit

// Render the bundled Kibi artwork into a native macOS icon set.
@main struct Icon {
  @MainActor static func main() throws {
    let root = URL(fileURLWithPath: CommandLine.arguments[1])
    let source = NSImage(contentsOfFile: "Resources/Kibi.svg")!
    for points in [16, 32, 128, 256, 512] {
      for scale in [1, 2] {
        let n = points * scale
        let rep = NSBitmapImageRep(
          bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8,
          samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
          bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let cg = NSGraphicsContext.current!.cgContext
        cg.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
        NSBezierPath(
          roundedRect: CGRect(x: 90, y: 90, width: 844, height: 844), xRadius: 194, yRadius: 194
        ).addClip()
        NSGradient(
          starting: NSColor(srgbRed: 0.23, green: 0.25, blue: 0.34, alpha: 1),
          ending: NSColor(srgbRed: 0.08, green: 0.08, blue: 0.13, alpha: 1))!.draw(
            in: CGRect(x: 0, y: 0, width: 1024, height: 1024), angle: -90)
        source.draw(in: CGRect(x: 94, y: 145, width: 836, height: 836))
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 1 ? "" : "@2x"
        try rep.representation(using: .png, properties: [:])!.write(
          to: root.appendingPathComponent("icon_\(points)x\(points)\(suffix).png"))
      }
    }
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: 630, pixelsHigh: 156, bitsPerSample: 8,
      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor(srgbRed: 0.105, green: 0.105, blue: 0.13, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: 630, height: 156), xRadius: 24, yRadius: 24)
      .fill()
    for (i, pair) in [
      ("Activo", Kibi.State.active), ("En pausa", .paused), ("Sin conexión", .disconnected),
    ].enumerated() {
      let badge = Kibi.icon(pair.1, source: source)
      let middle = CGFloat(105 + 210 * i)
      badge.draw(
        in: NSRect(
          x: middle - badge.size.width * 1.5, y: 72, width: badge.size.width * 3, height: 60))
      let text = NSAttributedString(
        string: pair.0,
        attributes: [
          .foregroundColor: NSColor.white, .font: NSFont.systemFont(ofSize: 22, weight: .medium),
        ])
      text.draw(at: CGPoint(x: middle - text.size().width / 2, y: 24))
    }
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(
      to: root.deletingLastPathComponent().appendingPathComponent("Mini-Kibi.png"))
  }
}
