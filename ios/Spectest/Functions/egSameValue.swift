import Foundation

func egSameValue(_ a: Any = Optional<Any>.none as Any, _ b: Any = Optional<Any>.none as Any, _ col: Any = Optional<Any>.none as Any) -> Any? {
  if specTruthy(egIsNumeric(col)) {
    var x: Any = egParseCell(a, col)
    var y: Any = egParseCell(b, col)
    if specTruthy(specAnd(specGet(x, "ok"), specGet(y, "ok"))) {
      return specEq(specGet(x, "value"), specGet(y, "value"))
    }
  }
  return specEq(egText(a), egText(b))
}
