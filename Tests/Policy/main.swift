import ApplicationServices
import Foundation

var checks = 0
@MainActor func expect(_ result: Bool, _ line: Int = #line) {
  precondition(result, "Policy test failed on line \(line)")
  checks += 1
}
var click = Click<Int>()
var calls = 0
var hits = 0
@MainActor @discardableResult
func event(_ type: CGEventType, _ flags: CGEventFlags = []) -> Bool {
  click.process(
    type, flags: flags,
    hit: {
      hits += 1
      return 1
    }, quit: { _ in calls += 1 })
}

for flag in [CGEventFlags.maskShift, .maskControl, .maskCommand, .maskAlternate] {
  for _ in 0..<100 {
    expect(!event(.leftMouseDown, flag))
    expect(!event(.leftMouseUp, flag))
  }
}
expect(hits == 0)
expect(event(.leftMouseDown))
click.paused = true
click.paused = false
expect(event(.leftMouseUp))
expect(calls == 0)
expect(event(.leftMouseDown))
click.cancel()
expect(event(.leftMouseUp))
expect(calls == 0)
click.paused = true
click.cancel(disconnected: true)
expect(click.paused)
expect(!event(.leftMouseDown))
click.paused = false
expect(!event(.leftMouseUp))
event(.leftMouseDown)
event(.leftMouseUp, .maskShift)
expect(calls == 0)
event(.leftMouseDown)
event(.leftMouseDragged, .maskCommand)
event(.leftMouseUp)
expect(calls == 0)
event(.leftMouseDown)
event(.leftMouseUp)
let queued = click.generation
expect(calls == 1 && click.permits(queued))
click.paused = true
click.paused = false
expect(!click.permits(queued))

let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let store = Store(directory: root)
defer { try? FileManager.default.removeItem(at: root) }
var prefs = try store.load()
expect(prefs.rule("com.apple.Finder") == .native)
expect(prefs.rule("org.pouchkit.PouchKit") == .native)
for general in [Rule.native, .quit] {
  for override in [nil, Rule.quit, .last, .native] {
    for paused in [false, true] {
      prefs.general = general
      prefs.paused = paused
      prefs.rules["com.example.app"] = override
      prefs.rules["com.apple.finder"] = .quit
      expect(prefs.rule("com.apple.Finder") == .native)
      expect(prefs.rule("com.example.APP") == (paused ? .native : override ?? general))
      expect(prefs.rule("other") == (paused ? .native : general))
      expect(try Preferences.decode(prefs.encoded()).0 == prefs)
    }
  }
}
for count in [nil, 0, 1, 2, 3] {
  expect(!Rule.last.requestsQuit(windows: count, verified: false))
  expect(Rule.last.requestsQuit(windows: count, verified: true) == (count == 1))
  expect(Rule.quit.requestsQuit(windows: count, verified: false))
  expect(!Rule.native.requestsQuit(windows: count, verified: true))
}
var calibration = Calibration(id: "x", pid: 1, launched: Date(), version: "1")
expect(!calibration.observe(1))
expect(calibration.observe(2))
expect(!calibration.observe(nil))
expect(calibration.stage == 0)
for i in [2, 1, 2] { expect(calibration.observe(i)) }
expect(calibration.verified)
try store.save(prefs, backup: false)
let legacy = Data(#"{"version":1,"paused":false,"exclusions":["org.Example.Editor"]}"#.utf8)
try legacy.write(to: store.current)
let migrated = try store.load()
expect(migrated.rule("org.example.editor") == .native)
expect(migrated.rule("org.example.other") == .quit)
expect(try store.read(store.previous) == legacy)
expect(try store.restore() == migrated)
try store.save(prefs, backup: true)
expect(try store.restore() == migrated)
expect(try store.load() == prefs)
for json in [
  "", "{}", #"{"version":3,"paused":false,"general":"quit","rules":{}}"#,
  #"{"version":2,"paused":true,"general":"last","rules":{}}"#,
  #"{"version":2,"paused":false,"general":"quit","rules":{"x":"quit","X":"native"}}"#,
  #"{"version":1,"paused":true,"exclusions":["../bad"]}"#,
] {
  expect((try? Preferences.decode(Data(json.utf8))) == nil)
}
expect((try? Preferences.decode(Data(count: 1_000_001))) == nil)
var stats = Measures()
for n in 1...100 { stats.add(n, category: 0) }
expect(stats.summary(0).contains("p95 95"))
print("\(checks) policy checks passed, 400 modified presses, zero hit tests")
