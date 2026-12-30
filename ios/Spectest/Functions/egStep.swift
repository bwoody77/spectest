import Foundation

func egStep(_ col: Any = Optional<Any>.none as Any) -> Any? {
  if !(specTruthy(egIsNumeric(col))) {
    return nil
  }
  if !specIsNil(specGet(col, "step")) {
    return specGet(col, "step")
  }
  if specEq(specGet(col, "type"), "currency") {
    return (1.0 / pow(10.0, specNum(egDecimals(col))))
  }
  return "any"
}
