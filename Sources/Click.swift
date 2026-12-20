import ApplicationServices

func modified(_ flags: CGEventFlags) -> Bool {
  !flags.intersection([.maskShift, .maskControl, .maskCommand, .maskAlternate]).isEmpty
}

func accepts(_ id: String, _ flags: CGEventFlags) -> Bool {
  guard !modified(flags), !id.isEmpty else { return false }
  switch id.lowercased() {
  case "com.apple.finder", "com.apple.dock", "com.apple.systemuiserver",
    "com.apple.loginwindow", "org.pouchkit.pouchkit":
    return false
  default: return true
  }
}

func isCloseButton(_ subrole: String?, enabled: Bool?) -> Bool {
  subrole == kAXCloseButtonSubrole && enabled == true
}

func belongsToStandardWindow(_ windowSubrole: String?, ownsButton: Bool) -> Bool {
  windowSubrole == kAXStandardWindowSubrole && ownsButton
}

// A cancelled intercepted press still owns its release, but can no longer quit.
struct Click<T: Equatable> {
  private var pending: T?
  private var intercepted = false
  private(set) var generation: UInt64 = 0
  var paused = false {
    didSet { if paused != oldValue { cancel() } }
  }

  mutating func cancel(disconnected: Bool = false) {
    generation &+= 1
    pending = nil
    if disconnected { intercepted = false }
  }

  func permits(_ token: UInt64) -> Bool { !paused && token == generation }

  mutating func process(
    _ kind: CGEventType, flags: CGEventFlags = [],
    hit: () -> T?, quit: (T) -> Void
  ) -> Bool {
    switch kind {
    case .tapDisabledByTimeout, .tapDisabledByUserInput:
      cancel(disconnected: true)
      return false
    case .leftMouseDown:
      pending = paused || modified(flags) ? nil : hit()
      intercepted = pending != nil
      return intercepted
    case .leftMouseDragged:
      if modified(flags) { pending = nil }
      return intercepted
    case .leftMouseUp:
      guard intercepted else { return false }
      intercepted = false
      let start = pending
      pending = nil
      if !paused && !modified(flags), let start, start == hit() { quit(start) }
      return true
    default: return false
    }
  }
}
