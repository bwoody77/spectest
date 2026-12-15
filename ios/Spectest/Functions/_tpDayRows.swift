import Foundation

func _tpDayRows(_ step: Any = Optional<Any>.none as Any, _ twelve: Any = Optional<Any>.none as Any, _ am: Any = Optional<Any>.none as Any, _ pm: Any = Optional<Any>.none as Any) -> Any? {
  let step = specDouble(step)
  let twelve = (twelve as? Bool) ?? false
  let am = specString(am)
  let pm = specString(pm)
  var rows: Any = (([] as [Any]) as Any)
  for t in specRange(0.0, 1440.0, step) {
    var v: Any = _tpHhmm(floor((specNum(t) / 60.0)), specNum(t).truncatingRemainder(dividingBy: 60.0))
    specPush(&rows, ["value": v, "label": _tpSpoken(v, twelve, am, pm), "sep": false as Any])
  }
  return rows
}
