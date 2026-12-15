import Foundation

func _tpMinutes(_ hhmm: Any = Optional<Any>.none as Any) -> Any? {
  var p: Any = _tpTyped(hhmm, "")
  if specIsNil(p) {
    return -1.0
  }
  return specAdd((specNum(specGet(p, "h")) * 60.0), specGet(p, "m"))
}
