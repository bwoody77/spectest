import Foundation

func _tpSpoken(_ hhmm: Any = Optional<Any>.none as Any, _ twelve: Any = Optional<Any>.none as Any, _ am: Any = Optional<Any>.none as Any, _ pm: Any = Optional<Any>.none as Any) -> Any? {
  let hhmm = specString(hhmm)
  let twelve = (twelve as? Bool) ?? false
  let am = specString(am)
  let pm = specString(pm)
  var p: Any = _tpParse(hhmm)
  if !(specTruthy(specGet(p, "ok"))) {
    return ""
  }
  if !(twelve) {
    return _tpHhmm(specGet(p, "h"), specGet(p, "m"))
  }
  var hh: Any = (((specNum(specGet(p, "h")).truncatingRemainder(dividingBy: 12.0) == 0.0) ? 12.0 : specNum(specGet(p, "h")).truncatingRemainder(dividingBy: 12.0)) as Any)
  var word: Any = ((specGte(specGet(p, "h"), 12.0) ? pm : am) as Any)
  var mm: Any = specGet(p, "m")
  return ((("\(specString(hh)):" + specPadStart("\(specString(mm))", 2.0, "0")) + " ") + specString(word))
}
