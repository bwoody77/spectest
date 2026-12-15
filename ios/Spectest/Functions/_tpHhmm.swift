import Foundation

func _tpHhmm(_ h: Any = Optional<Any>.none as Any, _ m: Any = Optional<Any>.none as Any) -> Any? {
  let h = specDouble(h)
  let m = specDouble(m)
  return ((specPadStart("\(specString(h))", 2.0, "0") + ":") + specPadStart("\(specString(m))", 2.0, "0"))
}
