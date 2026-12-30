import Foundation

func egText(_ v: Any = Optional<Any>.none as Any) -> Any? {
  if specIsNil(v) {
    return ""
  }
  return specString(v)
}
