import Foundation

func _tpOpenIndex(_ hhmm: Any = Optional<Any>.none as Any, _ step: Any = Optional<Any>.none as Any) -> Any? {
  let hhmm = specString(hhmm)
  let step = specDouble(step)
  var p: Any = _tpParse(hhmm)
  var total: Any = (specTruthy(specGet(p, "ok")) ? specAdd((specNum(specGet(p, "h")) * 60.0), specGet(p, "m")) : (7.0 * 60.0))
  var i: Any = (specRound((specNum(total) / step)) as Any)
  var last: Any = (floor((1439.0 / step)) as Any)
  return (specGt(i, last) ? last : i)
}
