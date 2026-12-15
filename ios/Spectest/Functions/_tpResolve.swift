import Foundation

func _tpResolve(_ raw: Any = Optional<Any>.none as Any, _ twelve: Any = Optional<Any>.none as Any, _ relative: Any = Optional<Any>.none as Any, _ dayStart: Any = Optional<Any>.none as Any, _ dayEnd: Any = Optional<Any>.none as Any, _ tzOffset: Any = Optional<Any>.none as Any) -> Any? {
  let twelve = (twelve as? Bool) ?? false
  let relative = specString(relative)
  let dayStart = specDouble(dayStart)
  let dayEnd = specDouble(dayEnd)
  let tzOffset = specString(tzOffset)
  var p: Any = _tpTyped(raw, tzOffset)
  if specIsNil(p) {
    return ["value": "" as Any, "ok": false as Any, "inferred": false as Any]
  }
  if specTruthy(specOr(specOr(!(twelve), specGet(p, "explicit")), specGet(p, "wide"))) {
    return ["value": _tpHhmm(specGet(p, "h"), specGet(p, "m")), "ok": true as Any, "inferred": false as Any]
  }
  var am: Any = (specNum(specGet(p, "h")).truncatingRemainder(dividingBy: 12.0) as Any)
  var pm: Any = specAdd(am, 12.0)
  var rel: Any = ((relative != "") ? _tpMinutes(relative) : (-1.0 as Any as Any?))
  if specGte(rel, 0.0) {
    if specGt(specAdd((specNum(am) * 60.0), specGet(p, "m")), rel) {
      return ["value": _tpHhmm(am, specGet(p, "m")), "ok": true as Any, "inferred": true as Any]
    }
    if specGt(specAdd((specNum(pm) * 60.0), specGet(p, "m")), rel) {
      return ["value": _tpHhmm(pm, specGet(p, "m")), "ok": true as Any, "inferred": true as Any]
    }
    return ["value": _tpHhmm(am, specGet(p, "m")), "ok": true as Any, "inferred": true as Any]
  }
  if (specGte(am, dayStart) && specLt(am, dayEnd)) {
    return ["value": _tpHhmm(am, specGet(p, "m")), "ok": true as Any, "inferred": true as Any]
  }
  if (specGte(pm, dayStart) && specLt(pm, dayEnd)) {
    return ["value": _tpHhmm(pm, specGet(p, "m")), "ok": true as Any, "inferred": true as Any]
  }
  return ["value": _tpHhmm(am, specGet(p, "m")), "ok": true as Any, "inferred": true as Any]
}
