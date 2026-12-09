import Foundation

func _progressPct(_ v: Any = Optional<Any>.none as Any) -> Any? {
  let v = specDouble(v)
  if (specIsNil(v) || v.isNaN) {
    return 0.0
  }
  return specMin(specMax(v, 0.0), 100.0)
}
