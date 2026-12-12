import ApplicationServices

func accepts(_ id: String, _ flags: CGEventFlags) -> Bool {
  !id.isEmpty
    && !["com.apple.finder", "com.apple.dock", "com.apple.systemuiserver", "com.apple.loginwindow"]
      .contains(id.lowercased())
    && flags.intersection([.maskShift, .maskControl, .maskCommand, .maskAlternate]).isEmpty
}

func isCloseButton(_ subrole: String?, enabled: Bool?) -> Bool {
  subrole == kAXCloseButtonSubrole && enabled == true
}

// Only the close button a standard window reports as its own: not panels, sheets or tab bars.
func belongsToStandardWindow(_ windowSubrole: String?, ownsButton: Bool) -> Bool {
  windowSubrole == kAXStandardWindowSubrole && ownsButton
}

// Only swallow the release if PouchKit intercepted the original press.
struct Click<T: Equatable> {
  private var pending: T?
  var paused = false
  mutating func process(_ kind: CGEventType, hit: () -> T?, quit: (T) -> Void) -> Bool {
    switch kind {
    case .tapDisabledByTimeout, .tapDisabledByUserInput:
      pending = nil
      return false
    case .leftMouseDown:
      pending = paused ? nil : hit()
      return pending != nil
    case .leftMouseDragged:
      return pending != nil
    case .leftMouseUp:
      guard let start = pending else { return false }
      pending = nil
      if !paused && start == hit() { quit(start) }
      return true
    default:
      return false
    }
  }
}
