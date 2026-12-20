import AppKit

enum Kibi {
  enum State { case active, paused, disconnected }
  // Tight crop of the original artwork, rendered once per display scale.
  @MainActor static func icon(_ state: State, source: NSImage? = nil) -> NSImage {
    let art =
      source
      ?? Bundle.main.url(forResource: "Kibi", withExtension: "svg")
      .flatMap { NSImage(contentsOf: $0) }
    guard let art else { return NSImage(named: NSImage.applicationIconName) ?? NSImage() }
    let width: CGFloat = state == .active ? 20 : 29
    let image = NSImage(size: NSSize(width: width, height: 20))
    for scale in [1, 2, 3] {
      guard
        let bitmap = NSBitmapImageRep(
          bitmapDataPlanes: nil, pixelsWide: Int(width) * scale,
          pixelsHigh: 20 * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
          isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
        let context = NSGraphicsContext(bitmapImageRep: bitmap)
      else { continue }
      NSGraphicsContext.saveGraphicsState()
      NSGraphicsContext.current = context
      context.imageInterpolation = .high
      context.cgContext.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
      art.draw(in: CGRect(x: -1.6, y: 0, width: 23.2, height: 23.2))
      if state != .active {
        NSColor(srgbRed: 0.19, green: 0.12, blue: 0.09, alpha: 0.94).setFill()
        NSBezierPath(
          roundedRect: NSRect(x: 19, y: 4, width: 10, height: 12), xRadius: 4, yRadius: 4
        ).fill()
        NSColor.white.setFill()
        if state == .paused {
          for x in [21, 25] {
            NSBezierPath(
              roundedRect: NSRect(x: x, y: 7, width: 2, height: 6), xRadius: 1, yRadius: 1
            ).fill()
          }
        } else {
          NSBezierPath(
            roundedRect: NSRect(x: 23, y: 9, width: 2, height: 5), xRadius: 1, yRadius: 1
          ).fill()
          NSBezierPath(ovalIn: NSRect(x: 23, y: 6, width: 2, height: 2)).fill()
        }
      }
      NSGraphicsContext.restoreGraphicsState()
      bitmap.size = image.size
      image.addRepresentation(bitmap)
    }
    image.isTemplate = false
    return image
  }
}
