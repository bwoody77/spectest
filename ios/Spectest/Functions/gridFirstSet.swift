import Foundation

func gridFirstSet(_ a: Any = Optional<Any>.none as Any, _ b: Any = Optional<Any>.none as Any) -> Any? {
  let a = specString(a)
  let b = specString(b)
  return ((a != "") ? a : b)
}
