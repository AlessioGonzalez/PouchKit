import AppKit
import SwiftUI

let instance = Controller()
instance.testDisconnect()
print("Controller preserves pause during disconnect")
if CommandLine.arguments.contains("--render") {
  let app = NSApplication.shared
  app.applicationIconImage = NSImage(contentsOfFile: "build/Kibi.iconset/icon_128x128.png")
  for index in 0..<4 {
    instance.tab = index
    let view = NSHostingView(rootView: SettingsView(model: instance))
    let win = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 600, height: 560), styleMask: [.titled],
      backing: .buffered, defer: false)
    win.contentView = view
    view.layoutSubtreeIfNeeded()
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.15))
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: rep)
    try rep.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "build/settings-\(index).png"))
  }
}
