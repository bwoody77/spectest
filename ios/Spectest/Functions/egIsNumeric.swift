import Foundation

func egIsNumeric(_ col: Any = Optional<Any>.none as Any) -> Any? {
  return (specEq(specGet(col, "type"), "number") || specEq(specGet(col, "type"), "currency"))
}
