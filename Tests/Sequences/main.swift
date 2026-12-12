import ApplicationServices

// The oracle looks backward through the history, without using Click's state.
let events: [(CGEventType, String?)] = [
  (.leftMouseDown, "A"), (.leftMouseDown, "B"), (.leftMouseDown, nil),
  (.leftMouseUp, "A"), (.leftMouseUp, "B"), (.leftMouseUp, nil),
  (.leftMouseDragged, nil), (.tapDisabledByTimeout, nil), (.tapDisabledByUserInput, nil),
]
print(
  "mode,length,traces,expected_quits,observed_quits,false_positives,false_negatives,wrong_target_or_count,consumption_errors"
)
var failures = 0
for paused in [false, true] {
  var size = 1
  for length in 1...5 {
    size *= events.count
    var expected = 0
    var observed = 0
    var fp = 0
    var fn = 0
    var wrong = 0
    var consumption = 0
    for number in 0..<size {
      var click = Click<String>()
      click.paused = paused
      var history = [Int]()
      var n = number
      for _ in 0..<length {
        history.append(n % events.count)
        n /= events.count
      }
      var calls = [String]()
      var swallowed = false
      for index in history {
        let (kind, button) = events[index]
        calls.removeAll(keepingCapacity: true)
        swallowed = click.process(kind, hit: { button }, quit: { calls.append($0) })
      }
      // Score only the last event. Every shorter prefix is a separate trace.
      let last = history.last!
      let previous = history.dropLast().last(where: { $0 != 6 })
      let armed = previous == 0 || previous == 1
      let shouldConsume = !paused && (last < 2 || (armed && (3...6).contains(last)))
      let shouldQuit = !paused && ((previous == 0 && last == 3) || (previous == 1 && last == 4))
      if swallowed != shouldConsume { consumption += 1 }
      if shouldQuit { expected += 1 }
      observed += calls.count
      if !shouldQuit && !calls.isEmpty { fp += 1 }
      if shouldQuit && calls.isEmpty { fn += 1 }
      if shouldQuit && !calls.isEmpty && calls != [last == 3 ? "A" : "B"] { wrong += 1 }
    }
    failures += fp + fn + wrong + consumption
    print(
      "\(paused ? "paused" : "active"),\(length),\(size),\(expected),\(observed),\(fp),\(fn),\(wrong),\(consumption)"
    )
  }
}
precondition(failures == 0)
