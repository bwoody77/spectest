import Foundation

func egDecimals(_ col: Any = Optional<Any>.none as Any) -> Any? {
  return (!specIsNil(specGet(col, "decimals")) ? specGet(col, "decimals") : 2.0)
}
