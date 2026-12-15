import Foundation

func _tpQuickPicks(_ mode: Any = Optional<Any>.none as Any, _ now: Any = Optional<Any>.none as Any, _ relative: Any = Optional<Any>.none as Any, _ twelve: Any = Optional<Any>.none as Any, _ step: Any = Optional<Any>.none as Any, _ am: Any = Optional<Any>.none as Any, _ pm: Any = Optional<Any>.none as Any, _ nowWord: Any = Optional<Any>.none as Any) -> Any? {
  let mode = specString(mode)
  let now = specString(now)
  let relative = specString(relative)
  let twelve = (twelve as? Bool) ?? false
  let step = specDouble(step)
  let am = specString(am)
  let pm = specString(pm)
  let nowWord = specString(nowWord)
  var rows: Any = (([] as [Any]) as Any)
  if (((mode != "ahead") && (mode != "back")) && (mode != "day")) {
    return rows
  }
  var rel: Any = ((relative != "") ? _tpMinutes(relative) : (-1.0 as Any as Any?))
  if specGte(rel, 0.0) {
    for t in specRange(specNum(specAdd(rel, step)), 1440.0, step) {
      var v: Any = _tpHhmm(floor((specNum(t) / 60.0)), specNum(t).truncatingRemainder(dividingBy: 60.0))
      specPush(&rows, ["value": v, "label": _tpSpoken(v, twelve, am, pm), "sep": false as Any])
    }
    return rows
  }
  if (mode == "day") {
    for t in specRange(0.0, 1440.0, step) {
      var v: Any = _tpHhmm(floor((specNum(t) / 60.0)), specNum(t).truncatingRemainder(dividingBy: 60.0))
      specPush(&rows, ["value": v, "label": _tpSpoken(v, twelve, am, pm), "sep": false as Any])
    }
    return rows
  }
  var n: Any = _tpMinutes(now)
  if specLt(n, 0.0) {
    return rows
  }
  var nowV: Any = _tpHhmm(floor((specNum(n) / 60.0)), specNum(n).truncatingRemainder(dividingBy: 60.0))
  specPush(&rows, ["value": nowV, "label": ((nowWord + " · ") + specString(_tpSpoken(nowV, twelve, am, pm))) as Any, "sep": false as Any])
  if (mode == "ahead") {
    for t in specRange((ceil((specNum(specAdd(n, 15.0)) / step)) * step), 1440.0, step) {
      var v: Any = _tpHhmm(floor((specNum(t) / 60.0)), specNum(t).truncatingRemainder(dividingBy: 60.0))
      specPush(&rows, ["value": v, "label": _tpSpoken(v, twelve, am, pm), "sep": false as Any])
    }
  } else {
    var top: Any = ((floor((specNum(n) / step)) * step) as Any)
    if specEq(top, n) {
      top = ((specNum(top) - step) as Any)
    }
    if specGte(top, 0.0) {
      for i in specRange(0.0, (floor((specNum(top) / step)) + 1.0)) {
        var t: Any = ((specNum(top) - (specNum(i) * step)) as Any)
        var v: Any = _tpHhmm(floor((specNum(t) / 60.0)), specNum(t).truncatingRemainder(dividingBy: 60.0))
        specPush(&rows, ["value": v, "label": _tpSpoken(v, twelve, am, pm), "sep": false as Any])
      }
    }
  }
  return rows
}
