import Foundation

func _tpNearestSlot(_ hhmm: Any = Optional<Any>.none as Any, _ step: Any = Optional<Any>.none as Any) -> Any? {
  let step = specDouble(step)
  var t: Any = _tpMinutes(hhmm)
  if specLt(t, 0.0) {
    return ""
  }
  var snapped: Any = ((specRound((specNum(t) / step)) * step) as Any)
  var last: Any = ((floor((1439.0 / step)) * step) as Any)
  if specGt(snapped, last) {
    snapped = last
  }
  return _tpHhmm(floor((specNum(snapped) / 60.0)), specNum(snapped).truncatingRemainder(dividingBy: 60.0))
}
