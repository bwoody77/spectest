import Foundation

func _tpResolve(_ raw: Any = Optional<Any>.none as Any, _ twelve: Any = Optional<Any>.none as Any) -> Any? {
  let twelve = (twelve as? Bool) ?? false
  var p: Any = _tpTyped(raw)
  if specIsNil(p) {
    return ["value": "" as Any, "ok": false as Any]
  }
  if specTruthy(specOr(specOr(!(twelve), specGet(p, "explicit")), specGet(p, "wide"))) {
    return ["value": _tpHhmm(specGet(p, "h"), specGet(p, "m")), "ok": true as Any]
  }
  var am: Any = (specNum(specGet(p, "h")).truncatingRemainder(dividingBy: 12.0) as Any)
  var pm: Any = specAdd(am, 12.0)
  if (specGte(am, 7.0) && specLt(am, 21.0)) {
    return ["value": _tpHhmm(am, specGet(p, "m")), "ok": true as Any]
  }
  if (specGte(pm, 7.0) && specLt(pm, 21.0)) {
    return ["value": _tpHhmm(pm, specGet(p, "m")), "ok": true as Any]
  }
  return ["value": _tpHhmm(am, specGet(p, "m")), "ok": true as Any]
}
