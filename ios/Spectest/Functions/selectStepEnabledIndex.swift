import Foundation

func selectStepEnabledIndex(_ options: Any = Optional<Any>.none as Any, _ from: Any = Optional<Any>.none as Any, _ delta: Any = Optional<Any>.none as Any) -> Any? {
  let options = specArr(options)
  let from = specDouble(from)
  let delta = specDouble(delta)
  var n: Any = (Double(options.count) as Any)
  if specLte(n, 0.0) {
    return 0.0
  }
  var i: Any = (from as Any)
  for k in specRange(0.0, specNum(n)) {
    i = wrapIndex(i, delta, n)
    if (specIsNil(specGet(options, i)) || specNeq(specGet(specGet(options, i), "disabled"), true)) {
      return i
    }
  }
  return from
}
