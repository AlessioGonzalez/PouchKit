import AppKit
import ApplicationServices

struct Target: Equatable {
  static func == (lhs: Target, rhs: Target) -> Bool {
    lhs.app.isEqual(rhs.app) && CFEqual(lhs.button, rhs.button)
  }
  let app: NSRunningApplication
  let button: AXUIElement
}

private let accessibilitySystem: AXUIElement = {
  let element = AXUIElementCreateSystemWide()
  AXUIElementSetMessagingTimeout(element, 0.06)
  return element
}()

func target(_ event: CGEvent) -> Target? {
  let system = accessibilitySystem
  let p = event.location
  var element: AXUIElement?
  guard AXUIElementCopyElementAtPosition(system, Float(p.x), Float(p.y), &element) == .success,
    let button = element
  else { return nil }

  func attribute(_ owner: AXUIElement, _ name: String) -> AnyObject? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(owner, name as CFString, &value) == .success else {
      return nil
    }
    return value
  }
  func uiElement(_ value: AnyObject?) -> AXUIElement? {
    guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
    return (value as! AXUIElement)
  }
  var pid: pid_t = 0
  // The window queries run only after the cheap close-button check has passed.
  guard isCloseButton(attribute(button, kAXSubroleAttribute) as? String,
      enabled: attribute(button, kAXEnabledAttribute) as? Bool),
    let window = uiElement(attribute(button, kAXWindowAttribute)),
    belongsToStandardWindow(attribute(window, kAXSubroleAttribute) as? String,
      ownsButton: uiElement(attribute(window, kAXCloseButtonAttribute)).map { CFEqual($0, button) } ?? false),
    AXUIElementGetPid(button, &pid) == .success,
    let app = NSRunningApplication(processIdentifier: pid),
    app.activationPolicy == .regular, let id = app.bundleIdentifier,
    accepts(id, event.flags)
  else { return nil }
  return Target(app: app, button: button)
}

final class Controller: NSObject, NSApplicationDelegate {
  var tap: CFMachPort?
  var source: CFRunLoopSource?
  var click = Click<Target>()
  var status: NSStatusItem!
  let menu = NSMenu()
  func applicationDidFinishLaunching(_ notification: Notification) {
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    status.menu = menu
    connect()
    // Detect a revoked or newly granted permission and a dead tap without user action.
    Timer.scheduledTimer(timeInterval: 3, target: self, selector: #selector(watch), userInfo: nil, repeats: true)
    if tap == nil {
      NSApp.activate(ignoringOtherApps: true)
      let alert = NSAlert()
      alert.messageText = "Activa PouchKit en Accesibilidad"
      alert.informativeText =
        "El botón rojo saldrá de la app con todas sus ventanas. Mayús + clic conserva el cierre habitual. Activa el permiso en Privacidad y seguridad → Accesibilidad y pulsa Reintentar desde PK en la barra superior."
      alert.addButton(withTitle: "Abrir Ajustes")
      alert.addButton(withTitle: "Más tarde")
      if alert.runModal() == .alertFirstButtonReturn { settings() }
    }
  }
  @objc func settings() {
    // Registers PouchKit in the Accessibility list so the user only has to switch it on.
    let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    _ = AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary)
    NSWorkspace.shared.open(
      URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
  }
  @objc func watch() {
    let alive = tap.map { CFMachPortIsValid($0) && CGEvent.tapIsEnabled(tap: $0) } ?? false
    if AXIsProcessTrusted() != alive { connect() }
  }
  func disconnect() {
    if let tap { CFMachPortInvalidate(tap) }
    if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
    source = nil
    tap = nil
    click = Click<Target>()
  }
  @objc func connect() {
    let trusted = AXIsProcessTrusted()
    if let current = tap, !trusted || !CFMachPortIsValid(current) || !CGEvent.tapIsEnabled(tap: current) {
      disconnect()
    }
    if trusted, tap == nil {
      let mask = [CGEventType.leftMouseDown, .leftMouseUp, .leftMouseDragged].reduce(CGEventMask(0))
      { $0 | (1 << $1.rawValue) }
      tap = CGEvent.tapCreate(
        tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
        eventsOfInterest: mask,
        callback: { _, kind, event, context in
          let owner = Unmanaged<Controller>.fromOpaque(context!).takeUnretainedValue()
          return owner.consume(kind, event) ? nil : Unmanaged.passUnretained(event)
        }, userInfo: Unmanaged.passUnretained(self).toOpaque())
      if let tap {
        source = CFMachPortCreateRunLoopSource(nil, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
      }
    }
    if let tap, !CGEvent.tapIsEnabled(tap: tap) { disconnect() }
    refresh()
  }
  func consume(_ kind: CGEventType, _ event: CGEvent) -> Bool {
    let consumed = click.process(kind, hit: { target(event) }) { start in
      DispatchQueue.main.async {
        if !start.app.isTerminated && !start.app.terminate() { NSSound.beep() }
      }
    }
    if kind == .tapDisabledByTimeout || kind == .tapDisabledByUserInput {
      if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
    }
    return consumed
  }
  @objc func toggle() {
    click.paused.toggle()
    refresh()
  }
  @objc func quit() { NSApp.terminate(nil) }
  func refresh() {
    status.button?.title = tap == nil ? "PK !" : click.paused ? "PK Ⅱ" : "PK"
    menu.removeAllItems()
    func add(_ title: String, _ action: Selector? = nil) {
      menu.addItem(withTitle: title, action: action, keyEquivalent: "").target = self
    }
    add("PouchKit · " + (tap == nil ? "Sin conexión" : click.paused ? "En pausa" : "Activo"))
    if tap == nil {
      add("Abrir Accesibilidad…", #selector(settings))
      add("Reintentar", #selector(connect))
    } else {
      add("Mayús + clic para cerrar solo la ventana")
      add(click.paused ? "Reanudar" : "Pausar", #selector(toggle))
    }
    menu.addItem(.separator())
    add("Salir de PouchKit", #selector(quit))
  }
}

let app = NSApplication.shared
let controller = Controller()
app.delegate = controller
app.run()
