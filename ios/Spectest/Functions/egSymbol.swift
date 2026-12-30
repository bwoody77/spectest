import Foundation

func egSymbol(_ col: Any = Optional<Any>.none as Any) -> Any? {
  return (!specIsNil(specGet(col, "currencySymbol")) ? specGet(col, "currencySymbol") : "$")
}
