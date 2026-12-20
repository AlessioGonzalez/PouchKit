import AppKit
import ApplicationServices
import ServiceManagement
import SwiftUI

@MainActor
final class Controller: NSObject, NSApplicationDelegate, NSMenuDelegate, ObservableObject {
  @Published private(set) var prefs = Preferences()
  @Published var note = ""
  @Published var blocked = false
  @Published var trusted = false
  @Published var connected = false
  @Published var calibration: Calibration?
  @Published var login = false
  @Published var loginPending = false
  @Published var recording = false
  @Published var report = [String]()
  @Published var selectedID = ""
  @Published var tab = 0

  private var stats = Measures()
  private var hasActiveRules = true
  private var lockFile: FileHandle?
  private func claimInstance() -> Bool {
    do {
      try FileManager.default.createDirectory(
        at: store.directory, withIntermediateDirectories: true)
      let path = store.directory.appendingPathComponent("session.lock").path
      let fd = open(path, O_WRONLY | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0o600)
      guard fd >= 0 else { throw CocoaError(.fileWriteUnknown) }
      let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
      guard flock(fd, LOCK_EX | LOCK_NB) == 0 else { return false }
      lockFile = file
      return true
    } catch {
      note = error.localizedDescription
      return false
    }
  }
  private var tap: CFMachPort?
  private var source: CFRunLoopSource?
  private var click = Click<Target>()
  private let inspector = Inspector()
  private let store = Store(
    directory: URL.applicationSupportDirectory.appendingPathComponent("PouchKit"))
  private var timer: Timer?
  private var status: NSStatusItem?
  private var window: NSWindow?
  private var menuApp: NSRunningApplication?
  private let menu = NSMenu()
  private var lastIcon: Kibi.State?
  private var sleeping = false
  private var inFlight = Set<pid_t>()

  var state: String {
    if blocked { return "Revisar ajustes" }
    if !trusted { return "Falta permiso" }
    if !connected { return "Filtro desconectado" }
    return prefs.paused ? "En pausa" : "Activo"
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    guard claimInstance() else {
      if let id = Bundle.main.bundleIdentifier,
        let existing = NSRunningApplication.runningApplications(withBundleIdentifier: id).first(
          where: {
            $0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated
          })
      {
        existing.activate()
      } else {
        let alert = NSAlert()
        alert.messageText = "No se pudo iniciar PouchKit"
        alert.informativeText = note
        alert.runModal()
      }
      NSApp.terminate(nil)
      return
    }
    do { prefs = try store.load() } catch {
      blocked = true
      prefs.paused = true
      note = error.localizedDescription
    }
    click.paused = prefs.paused
    hasActiveRules = prefs.hasActiveRules
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    menu.delegate = self
    status?.menu = menu
    let center = NSWorkspace.shared.notificationCenter
    center.addObserver(
      self, selector: #selector(sleepNow), name: NSWorkspace.willSleepNotification, object: nil)
    center.addObserver(
      self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
    center.addObserver(
      self, selector: #selector(terminated(_:)),
      name: NSWorkspace.didTerminateApplicationNotification, object: nil)
    installCommands()
    readLogin()
    watch()
    if blocked { tab = 3 }
    if !connected { settings() }
  }

  private func installCommands() {
    // An accessory app still needs responder-chain shortcuts in text fields.
    let mainMenu = NSMenu()
    let commands = NSMenu()
    let root = NSMenuItem()
    mainMenu.addItem(root)
    root.submenu = commands
    commands.addItem(withTitle: "Ajustes…", action: #selector(settings), keyEquivalent: ",")
      .target = self
    commands.addItem(
      withTitle: "Cerrar", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    commands.addItem(withTitle: "Salir de PouchKit", action: #selector(quit), keyEquivalent: "q")
      .target = self
    let editMenu = NSMenu(title: "Edición")
    let editRoot = NSMenuItem()
    mainMenu.addItem(editRoot)
    editRoot.submenu = editMenu
    for (title, action, key) in [
      ("Cortar", #selector(NSText.cut(_:)), "x"),
      ("Copiar", #selector(NSText.copy(_:)), "c"),
      ("Pegar", #selector(NSText.paste(_:)), "v"),
      ("Seleccionar todo", #selector(NSText.selectAll(_:)), "a"),
    ] {
      editMenu.addItem(withTitle: title, action: action, keyEquivalent: key)
    }
    NSApp.mainMenu = mainMenu
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    settings()
    return true
  }
  func applicationWillTerminate(_ notification: Notification) {
    timer?.invalidate()
    disconnect()
  }
  @objc func terminated(_ note: Notification) {
    if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
      inFlight.remove(app.processIdentifier)
      if calibration?.pid == app.processIdentifier { calibration = nil }
    }
  }
  @objc func sleepNow() {
    sleeping = true
    timer?.invalidate()
    disconnect()
    refresh()
  }
  @objc func wake() {
    sleeping = false
    watch()
  }
  func disconnect() {
    click.cancel(disconnected: true)
    calibration = nil
    if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
    if let tap { CFMachPortInvalidate(tap) }
    source = nil
    tap = nil
    connected = false
  }

  @objc func watch() {
    guard !sleeping else { return }
    timer?.invalidate()
    let allowed = AXIsProcessTrusted()
    if trusted != allowed { trusted = allowed }
    if let tap, blocked || !allowed || !CFMachPortIsValid(tap) || !CGEvent.tapIsEnabled(tap: tap) {
      disconnect()
    }
    if allowed && !blocked && tap == nil && inspector.ready {
      let mask = [CGEventType.leftMouseDown, .leftMouseUp, .leftMouseDragged].reduce(CGEventMask(0))
      {
        $0 | (1 << $1.rawValue)
      }
      tap = CGEvent.tapCreate(
        tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
        eventsOfInterest: mask,
        callback: { _, kind, event, context in
          guard let context else { return Unmanaged.passUnretained(event) }
          let owner = Unmanaged<Controller>.fromOpaque(context).takeUnretainedValue()
          // Installed exclusively on the main run loop.
          let consumed = MainActor.assumeIsolated { owner.consume(kind, event) }
          return consumed ? nil : Unmanaged.passUnretained(event)
        }, userInfo: Unmanaged.passUnretained(self).toOpaque())
      if let tap, let newSource = CFMachPortCreateRunLoopSource(nil, tap, 0) {
        source = newSource
        CFRunLoopAddSource(CFRunLoopGetMain(), newSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        connected = CGEvent.tapIsEnabled(tap: tap)
      }
      if !connected { disconnect() }
    }
    refresh()
    let t = Timer.scheduledTimer(
      timeInterval: connected ? 15 : 4, target: self, selector: #selector(watch), userInfo: nil,
      repeats: false)
    t.tolerance = connected ? 3 : 1
    timer = t
  }

  func consume(_ kind: CGEventType, _ event: CGEvent) -> Bool {
    let measuring = recording && kind == .leftMouseDown
    let start = measuring ? DispatchTime.now().uptimeNanoseconds : 0
    var request: Target?
    let flags: CGEventFlags =
      kind == .tapDisabledByTimeout || kind == .tapDisabledByUserInput ? [] : event.flags
    let consumed = click.process(
      kind, flags: flags,
      hit: {
        guard hasActiveRules else { return nil }
        return inspector.target(at: event.location, prefs: prefs, verified: verified)
      }, quit: { request = $0 })
    if let request {
      let token = click.generation
      DispatchQueue.main.async { [weak self] in self?.deliver(request, token: token) }
    }
    if kind == .tapDisabledByTimeout || kind == .tapDisabledByUserInput {
      if recording { stats.interruptions += 1 }
      calibration = nil
      DispatchQueue.main.async { [weak self] in self?.watch() }
    }
    if measuring {
      let us = Int((DispatchTime.now().uptimeNanoseconds - start) / 1000)
      stats.add(us, category: modified(flags) ? 0 : consumed ? 1 : us >= 45000 ? 3 : 2)
    }
    return consumed
  }

  private func deliver(_ target: Target, token: UInt64) {
    let app = target.app
    let pid = app.processIdentifier
    guard click.permits(token), connected, !blocked, AXIsProcessTrusted(),
      let tap, CGEvent.tapIsEnabled(tap: tap), !app.isTerminated, !inFlight.contains(pid),
      let id = app.bundleIdentifier, prefs.rule(id) == target.rule
    else { return }
    if target.rule == .last
      && (!verified(app) || inspector.windowCount(app, target: target.window) != 1)
    {
      return
    }
    inFlight.insert(pid)
    if !app.terminate() { NSSound.beep() }
    DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.inFlight.remove(pid)
    }
  }

  func verified(_ app: NSRunningApplication) -> Bool {
    guard let calibration, calibration.verified else { return false }
    return calibration.pid == app.processIdentifier && calibration.launched == app.launchDate
      && calibration.id == app.bundleIdentifier?.lowercased()
  }

  func calibrate() {
    guard trusted, connected, prefs.paused,
      let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.TextEdit")
        .first,
      let date = app.launchDate, let url = app.bundleURL
    else {
      note = "Pausa PouchKit y abre TextEdit con dos ventanas independientes."
      return
    }
    click.cancel()
    let version = Bundle(url: url)?.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
    var check = Calibration(
      id: "com.apple.textedit", pid: app.processIdentifier, launched: date, version: version)
    if let previous = calibration, previous.pid == check.pid, previous.launched == date,
      !previous.verified
    {
      check = previous
    }
    guard check.observe(inspector.windowCount(app)) else {
      calibration = nil
      note =
        "No se pudo confirmar el recuento. Comprueba las ventanas independientes y vuelve a empezar."
      return
    }
    calibration = check
    note =
      check.verified ? "Recuento confirmado para esta sesión de TextEdit. Puedes reanudar." : ""
  }

  func apply(_ value: Preferences, backup: Bool = false, recovering: Bool = false) {
    guard !blocked || recovering else { return }
    do {
      try store.save(value, backup: backup && !blocked)
      click.cancel()
      click.paused = value.paused
      prefs = value
      hasActiveRules = value.hasActiveRules
      blocked = false
      note = ""
      if backup || recovering || value.rules["com.apple.textedit"] != .last { calibration = nil }
      watch()
    } catch {
      note = error.localizedDescription
      if value.paused {
        click.paused = true
        prefs.paused = true
        refresh()
      }
    }
  }
  func setRule(_ rule: Rule?, id: String) {
    guard accepts(id, []), Preferences.validID(id) else { return }
    var next = prefs
    next.rules[id.lowercased()] = rule
    apply(next)
  }
  @objc func toggle() {
    var next = prefs
    next.paused.toggle()
    apply(next)
  }
  func transfer(importing: Bool) {
    do {
      if importing {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        var value = try Preferences.decode(store.read(url)).0
        value.paused = true
        apply(value, backup: true, recovering: true)
      } else {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "PouchKit.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard url.standardizedFileURL != store.current.standardizedFileURL,
          url.standardizedFileURL != store.previous.standardizedFileURL
        else {
          note = "Exporta la copia fuera de la carpeta de ajustes de PouchKit."
          return
        }
        try prefs.encoded().write(to: url, options: .atomic)
        note = "Copia exportada."
      }
    } catch { note = error.localizedDescription }
  }
  func restore() {
    do {
      var next = try store.restore()
      next.paused = true
      apply(next, recovering: true)
    } catch { note = error.localizedDescription }
  }

  func readLogin() {
    let s = SMAppService.mainApp.status
    loginPending = s == .requiresApproval
    login = s == .enabled || loginPending
  }
  func setLogin(_ enabled: Bool) {
    do {
      if enabled {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
      note = ""
    } catch { note = error.localizedDescription }
    readLogin()
  }
  func measure() {
    if recording {
      report = (0..<4).map { stats.summary($0) } + ["Interrupciones · \(stats.interruptions)"]
      stats = Measures()
    } else {
      report = []
    }
    recording.toggle()
  }
  @objc func permission() {
    _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    if let url = URL(
      string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    {
      NSWorkspace.shared.open(url)
    }
  }

  func refresh() {
    let icon: Kibi.State = !connected ? .disconnected : prefs.paused ? .paused : .active
    let button = status?.button
    if icon != lastIcon {
      button?.image = Kibi.icon(icon)
      lastIcon = icon
    }
    button?.toolTip = "PouchKit · " + state
    button?.setAccessibilityLabel("PouchKit, " + state)
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    watch()
    menu.removeAllItems()
    func add(_ title: String, _ action: Selector? = nil, _ key: String = "") {
      let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
      item.target = self
    }
    add("PouchKit · " + state)
    if !blocked { add(prefs.paused ? "Reanudar" : "Pausar", #selector(toggle)) }
    if !trusted {
      add("Abrir Accesibilidad…", #selector(permission))
    } else if !connected && !blocked {
      add("Reintentar", #selector(watch))
    }
    menuApp = NSWorkspace.shared.frontmostApplication
    if let app = menuApp, let id = app.bundleIdentifier, accepts(id, []), Preferences.validID(id),
      !blocked
    {
      menu.addItem(.separator())
      let name = app.localizedName ?? id
      let rule = prefs.rule(id)
      let label =
        !connected
        ? "Filtro inactivo"
        : rule == .last && !verified(app) ? "Cierre habitual · sin verificar" : rule.label
      add("\(name) · \(label)")
      add(prefs.reason(id))
      if prefs.rules[id.lowercased()] == .native {
        add("Heredar regla general", #selector(inherit))
      } else {
        add("Excluir \(name)", #selector(exclude))
      }
      add("Editar regla…", #selector(edit))
    }
    menu.addItem(.separator())
    add("⇧ Clic para cerrar solo la ventana")
    add("Ajustes…", #selector(settings), ",")
    add("Salir de PouchKit", #selector(quit), "q")
  }
  @objc func exclude() { if let id = menuApp?.bundleIdentifier { setRule(.native, id: id) } }
  @objc func inherit() { if let id = menuApp?.bundleIdentifier { setRule(nil, id: id) } }
  @objc func edit() {
    selectedID = menuApp?.bundleIdentifier?.lowercased() ?? ""
    settings()
    tab = 1
  }
  @objc func quit() { NSApp.terminate(nil) }
  @objc func settings() {
    readLogin()
    if window == nil {
      let w = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 600, height: 560),
        styleMask: [.titled, .closable], backing: .buffered, defer: false)
      w.title = "PouchKit"
      w.contentView = NSHostingView(rootView: SettingsView(model: self))
      w.isReleasedWhenClosed = false
      w.center()
      window = w
    }
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
  }
}

#if TEST_CONTROLLER
  extension Controller {
    func testDisconnect() {
      prefs.paused = true
      click.paused = true
      disconnect()
      precondition(click.paused && prefs.paused && !connected)
      click.paused = false
      prefs.paused = false
    }
  }
#endif
