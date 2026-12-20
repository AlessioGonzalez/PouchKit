import AppKit
import ApplicationServices

struct Target: Equatable {
  let app: NSRunningApplication
  let button: AXUIElement
  let window: AXUIElement
  let rule: Rule
  static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.app.isEqual(rhs.app) && lhs.rule == rhs.rule
      && CFEqual(lhs.button, rhs.button) && CFEqual(lhs.window, rhs.window)
  }
}

@MainActor
final class Inspector {
  private let system = AXUIElementCreateSystemWide()
  private(set) var ready = false
  init() { ready = AXUIElementSetMessagingTimeout(system, 0.045) == .success }

  private func attr(_ item: AXUIElement, _ key: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(item, key as CFString, &value) == .success else {
      return nil
    }
    return value
  }

  private func element(_ item: AXUIElement, _ key: String) -> AXUIElement? {
    guard let value = attr(item, key), CFGetTypeID(value) == AXUIElementGetTypeID() else {
      return nil
    }
    return (value as! AXUIElement)
  }

  func target(at point: CGPoint, prefs: Preferences, verified: (NSRunningApplication) -> Bool)
    -> Target?
  {
    guard ready else { return nil }
    let started = DispatchTime.now().uptimeNanoseconds
    var value: AXUIElement?
    guard
      AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &value) == .success,
      let button = value, let subrole = attr(button, kAXSubroleAttribute) as? String,
      subrole == kAXCloseButtonSubrole,
      isCloseButton(subrole, enabled: attr(button, kAXEnabledAttribute) as? Bool)
    else { return nil }
    var pid: pid_t = 0
    guard AXUIElementGetPid(button, &pid) == .success,
      let app = NSRunningApplication(processIdentifier: pid), app.activationPolicy == .regular,
      let id = app.bundleIdentifier
    else { return nil }
    let rule = prefs.rule(id)
    guard rule != .native, rule != .last || verified(app),
      let window = element(button, kAXWindowAttribute),
      let close = element(window, kAXCloseButtonAttribute),
      belongsToStandardWindow(
        attr(window, kAXSubroleAttribute) as? String, ownsButton: CFEqual(close, button)),
      DispatchTime.now().uptimeNanoseconds - started < 85_000_000
    else { return nil }
    if rule == .last {
      let count = windowCount(app, target: window)
      guard rule.requestsQuit(windows: count, verified: true),
        DispatchTime.now().uptimeNanoseconds - started < 125_000_000
      else { return nil }
    }
    return Target(app: app, button: button, window: window, rule: rule)
  }

  // This deliberately accepts only a small, calibrated set of simple windows.
  func windowCount(_ app: NSRunningApplication, target: AXUIElement? = nil) -> Int? {
    guard ready, !app.isTerminated, !app.isHidden,
      app.bundleIdentifier == "com.apple.TextEdit"
    else { return nil }
    let started = DispatchTime.now().uptimeNanoseconds
    let owner = AXUIElementCreateApplication(app.processIdentifier)
    guard let windows = attr(owner, kAXWindowsAttribute) as? [AXUIElement],
      (1...2).contains(windows.count)
    else { return nil }
    if let target, windows.count != 1 || !CFEqual(target, windows[0]) { return nil }
    for window in windows {
      guard attr(window, kAXSubroleAttribute) as? String == kAXStandardWindowSubrole,
        attr(window, kAXMinimizedAttribute) as? Bool == false,
        attr(window, "AXFullScreen") as? Bool == false,
        attr(window, kAXModalAttribute) as? Bool == false,
        let children = attr(window, kAXChildrenAttribute) as? [AXUIElement],
        children.count < 32
      else { return nil }
      for child in children {
        guard let role = attr(child, kAXRoleAttribute) as? String,
          !["AXTabGroup", "AXTabBar", "AXSheet", "AXDialog", "AXDrawer"].contains(role),
          DispatchTime.now().uptimeNanoseconds - started < 80_000_000
        else { return nil }
      }
    }
    return windows.count
  }
}
