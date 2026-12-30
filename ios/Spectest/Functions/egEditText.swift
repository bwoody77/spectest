import Foundation

func egEditText(_ v: Any = Optional<Any>.none as Any, _ col: Any = Optional<Any>.none as Any) -> Any? {
  if specEq(specGet(col, "type"), "currency") {
    var p: Any = egParseCell(v, col)
    if specTruthy(specAnd(specGet(p, "ok"), !specIsNil(specGet(p, "value")))) {
      return specToFixed(specNum(specGet(p, "value")), specInt(specNum(egDecimals(col))))
    }
  }
  return egText(v)
}
