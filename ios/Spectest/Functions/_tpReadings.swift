import Foundation

func _tpReadings(_ raw: Any = Optional<Any>.none as Any, _ twelve: Any = Optional<Any>.none as Any, _ relative: Any = Optional<Any>.none as Any, _ dayStart: Any = Optional<Any>.none as Any, _ dayEnd: Any = Optional<Any>.none as Any, _ tzOffset: Any = Optional<Any>.none as Any, _ am: Any = Optional<Any>.none as Any, _ pm: Any = Optional<Any>.none as Any) -> Any? {
  let twelve = (twelve as? Bool) ?? false
  let relative = specString(relative)
  let dayStart = specDouble(dayStart)
  let dayEnd = specDouble(dayEnd)
  let tzOffset = specString(tzOffset)
  let am = specString(am)
  let pm = specString(pm)
  var s: Any = _tpReadingText(raw)
  if specEq(s, "") {
    return ([] as [Any])
  }
  var p: Any = _tpTyped(s, tzOffset)
  if specIsNil(p) {
    return ([] as [Any])
  }
  var r: Any = _tpResolve(s, twelve, relative, dayStart, dayEnd, tzOffset)
  if !(specTruthy(specGet(r, "ok"))) {
    return ([] as [Any])
  }
  var first: Any = (((specParseInt(specSlice(specGet(r, "value"), 0.0, 2.0), specInt(10.0)) * 60.0) + specParseInt(specSlice(specGet(r, "value"), 3.0), specInt(10.0))) as Any)
  var bareHour: Any = regexTest(s, "^\\d{1,2}\\s*(a|am|p|pm)?\\.?$")
  var mins: Any = ((specTruthy(bareHour) ? (([first, specAdd(first, 15.0), specAdd(first, 30.0), specAdd(first, 45.0)] as [Any]) as [Any]) : (([first] as [Any]) as [Any])) as Any)
  var rows: Any = (([] as [Any]) as Any)
  for x in specArr(mins) {
    var v: Any = _tpHhmm(floor((specNum(x) / 60.0)), specNum(x).truncatingRemainder(dividingBy: 60.0))
    specPush(&rows, ["value": v, "label": _tpSpoken(v, twelve, am, pm), "sep": false as Any])
  }
  if (!(specTruthy(specGet(p, "explicit"))) && !(specTruthy(specGet(p, "wide")))) {
    var h: Any = (floor((specNum(first) / 60.0)) as Any)
    var other: Any = _tpHhmm((specLt(h, 12.0) ? specAdd(h, 12.0) : (specNum(h) - 12.0)), specNum(first).truncatingRemainder(dividingBy: 60.0))
    specPush(&rows, ["value": other, "label": _tpSpoken(other, twelve, am, pm), "sep": bareHour])
  }
  return rows
}
