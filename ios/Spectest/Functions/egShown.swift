import Foundation

func egShown(_ v: Any = Optional<Any>.none as Any, _ col: Any = Optional<Any>.none as Any) -> Any? {
  if specEq(specGet(col, "type"), "currency") {
    var p: Any = egParseCell(v, col)
    if specTruthy(specAnd(specGet(p, "ok"), !specIsNil(specGet(p, "value")))) {
      var amount: Any = ((specString(egSymbol(col)) + specToFixed(abs(specNum(specGet(p, "value"))), specInt(specNum(egDecimals(col))))) as Any)
      return (specLt(specGet(p, "value"), 0.0) ? ("-" + specString(amount)) : amount)
    }
  }
  return egText(v)
}
