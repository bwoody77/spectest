import Foundation

func _tpOpenValue(_ cur: Any = Optional<Any>.none as Any, _ anchor: Any = Optional<Any>.none as Any, _ relative: Any = Optional<Any>.none as Any, _ dayStart: Any = Optional<Any>.none as Any, _ step: Any = Optional<Any>.none as Any) -> Any? {
  let cur = specString(cur)
  let anchor = specString(anchor)
  let relative = specString(relative)
  let dayStart = specDouble(dayStart)
  let step = specDouble(step)
  if specGte(_tpMinutes(cur), 0.0) {
    return _tpNearestSlot(cur, step)
  }
  if specGte(_tpMinutes(anchor), 0.0) {
    return _tpNearestSlot(anchor, step)
  }
  var rel: Any = ((relative != "") ? _tpMinutes(relative) : (-1.0 as Any as Any?))
  if specGte(rel, 0.0) {
    var after: Any = specAdd(rel, step)
    var capped: Any = (specGt(after, 1439.0) ? 1439.0 : after)
    return _tpNearestSlot(_tpHhmm(floor((specNum(capped) / 60.0)), specNum(capped).truncatingRemainder(dividingBy: 60.0)), step)
  }
  return _tpHhmm(dayStart, 0.0)
}
