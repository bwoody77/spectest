import Foundation

func selectTypeAheadIndex(_ options: Any = Optional<Any>.none as Any, _ buffer: Any = Optional<Any>.none as Any, _ current: Any = Optional<Any>.none as Any) -> Any? {
  let options = specArr(options)
  let buffer = specString(buffer)
  let current = specDouble(current)
  var n: Any = (Double(options.count) as Any)
  if (specEq(n, 0.0) || (buffer == "")) {
    return -1.0
  }
  var q: Any = (specToLowerCase(buffer) as Any)
  var one: Any = (specCharAt(q, 0.0) as Any)
  var repeated: Any = (true as Any)
  for i in specRange(1.0, specLength(q)) {
    if specNeq(specCharAt(q, i), one) {
      repeated = (false as Any)
    }
  }
  if specTruthy(specAnd(specAnd(specAnd(repeated, (current >= 0.0)), specLt(current, n)), selTypeAheadHit(specGet(options, current), one))) {
    for k in specRange(1.0, specNum(n)) {
      var j: Any = (specNum(specAdd(current, k)).truncatingRemainder(dividingBy: specNum(n)) as Any)
      if specTruthy(selTypeAheadHit(specGet(options, j), one)) {
        return j
      }
    }
    return current
  }
  var want: Any = (specTruthy(repeated) ? one : q)
  for i in specRange(0.0, specNum(n)) {
    if specTruthy(selTypeAheadHit(specGet(options, i), want)) {
      return i
    }
  }
  return -1.0
}
