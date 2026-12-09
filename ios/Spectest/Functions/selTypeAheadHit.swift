import Foundation

func selTypeAheadHit(_ o: Any = Optional<Any>.none as Any, _ q: Any = Optional<Any>.none as Any) -> Any? {
  let o = (o as? [String: Any]) ?? [:]
  let q = specString(q)
  if (((specIsNil(o) || specEq(specGet(o, "disabled"), true)) || specEq(specGet(o, "pinned"), true)) || specIsNil(specGet(o, "label"))) {
    return false
  }
  return specToLowerCase(specGet(o, "label")).hasPrefix(q)
}
