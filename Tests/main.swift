import ApplicationServices

var count = 0
@MainActor
func check(_ value: Bool, line: UInt = #line) {
  precondition(value, "Failed at line \(line)")
  count += 1
}
check(accepts("com.apple.TextEdit", []))
for id in [
  "com.apple.Finder", "com.apple.dock", "com.apple.systemuiserver", "com.apple.loginwindow", "",
] {
  check(!accepts(id, []))
}
for flag in [CGEventFlags.maskShift, .maskCommand, .maskAlternate, .maskControl] {
  check(!accepts("com.apple.TextEdit", flag))
}
check(isCloseButton("AXCloseButton", enabled: true))
check(!isCloseButton("AXCloseButton", enabled: false))
check(!isCloseButton("AXMinimizeButton", enabled: true))
check(!isCloseButton(nil, enabled: nil))
check(belongsToStandardWindow("AXStandardWindow", ownsButton: true))
check(!belongsToStandardWindow("AXStandardWindow", ownsButton: false))
check(!belongsToStandardWindow("AXFloatingWindow", ownsButton: true))
check(!belongsToStandardWindow(nil, ownsButton: true))

var click = Click<String>()
var exits: [String] = []
@MainActor
func send(_ event: CGEventType, _ button: String? = nil) -> Bool {
  click.process(event, hit: { button }, quit: { exits.append($0) })
}
check(!send(.leftMouseUp, "A"))
check(!send(.leftMouseDown))
check(!send(.leftMouseDragged))
check(!send(.leftMouseUp, "A"))
check(send(.leftMouseDown, "A"))
check(send(.leftMouseDragged))
check(send(.leftMouseUp))
check(send(.leftMouseDown, "A"))
check(send(.leftMouseUp, "B"))
for reason in [CGEventType.tapDisabledByTimeout, .tapDisabledByUserInput] {
  check(send(.leftMouseDown, "A"))
  check(!send(reason))
  check(!send(.leftMouseUp, "A"))
}
click.paused = true
check(!send(.leftMouseDown, "A"))
check(!send(.leftMouseUp, "A"))
click.paused = false
check(exits.isEmpty)
check(send(.leftMouseDown, "A"))
check(send(.leftMouseUp, "A"))
check(!send(.leftMouseUp, "A"))
check(exits == ["A"])
print("\(count) checks passed")
