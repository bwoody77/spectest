import Foundation

func _tpEmitted(_ hhmm: Any = Optional<Any>.none as Any, _ twelve: Any = Optional<Any>.none as Any) -> Any? {
  let hhmm = specString(hhmm)
  let twelve = (twelve as? Bool) ?? false
  var p: Any = _tpParse(hhmm)
  if !(specTruthy(specGet(p, "ok"))) {
    return ""
  }
  if !(twelve) {
    return _tpHhmm(specGet(p, "h"), specGet(p, "m"))
  }
  var hh: Any = (((specNum(specGet(p, "h")).truncatingRemainder(dividingBy: 12.0) == 0.0) ? 12.0 : specNum(specGet(p, "h")).truncatingRemainder(dividingBy: 12.0)) as Any)
  var suffix: Any = ((specGte(specGet(p, "h"), 12.0) ? " PM" : " AM") as Any)
  var mm: Any = specGet(p, "m")
  return (((specPadStart("\(specString(hh))", 2.0, "0") + ":") + specPadStart("\(specString(mm))", 2.0, "0")) + specString(suffix))
}
