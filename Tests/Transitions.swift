import ApplicationServices

// Independent trace oracle: a pause cancels eligibility without relinquishing a captured release.
@main struct Transitions {
  static func main() {
    enum Step: CaseIterable {
      case press, outside, release, pause, resume, rule, reset, shift, drag
    }
    let steps = Step.allCases
    var traces = 0
    var size = 1
    for length in 1...6 {
      size *= steps.count
      for n in 0..<size {
        var index = n
        var model = Click<Int>()
        var paused = false
        var captured = false
        var valid = false
        for _ in 0..<length {
          let step = steps[index % steps.count]
          index /= steps.count
          var fired = 0
          let swallowed: Bool
          let expected: Bool
          var send = false
          switch step {
          case .pause, .resume:
            paused = step == .pause
            model.paused = paused
            if paused { valid = false }
            continue
          case .rule:
            model.cancel()
            valid = false
            continue
          case .reset:
            model.cancel(disconnected: true)
            captured = false
            valid = false
            continue
          case .press, .outside:
            captured = !paused && step == .press
            valid = captured
            expected = captured
            swallowed = model.process(
              .leftMouseDown, hit: { step == .press ? 1 : nil }, quit: { _ in fired += 1 })
          case .release, .shift:
            expected = captured
            send = valid && step == .release
            valid = false
            captured = false
            swallowed = model.process(
              .leftMouseUp, flags: step == .shift ? .maskShift : [], hit: { 1 },
              quit: { _ in fired += 1 })
          case .drag:
            expected = captured
            swallowed = model.process(.leftMouseDragged, hit: { nil }, quit: { _ in fired += 1 })
          }
          precondition(swallowed == expected && fired == (send ? 1 : 0))
        }
        traces += 1
      }
    }
    print("\(traces) transition traces passed")
  }
}
