import Foundation

func _tpRowAt(_ rows: Any = Optional<Any>.none as Any, _ target: Any = Optional<Any>.none as Any) -> Any? {
  let target = specString(target)
  var t: Any = _tpMinutes(target)
  if (specLt(t, 0.0) || !(specIsList(rows))) {
    return -1.0
  }
  var best: Any = (-1.0 as Any)
  var bestGap: Any = (100000.0 as Any)
  var i: Any = (0.0 as Any)
  for o in specArr(rows) {
    if (!specIsNil(o) && !specIsNil(specGet(o, "value"))) {
      var m: Any = _tpMinutes(specGet(o, "value"))
      if specGte(m, 0.0) {
        var gap: Any = ((specGt(m, t) ? (specNum(m) - specNum(t)) : (specNum(t) - specNum(m))) as Any)
        if specLt(gap, bestGap) {
          bestGap = gap
          best = i
        }
      }
    }
    i = specAdd(i, 1.0)
  }
  return best
}
