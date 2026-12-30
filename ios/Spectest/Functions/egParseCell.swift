import Foundation

func egParseCell(_ raw: Any = Optional<Any>.none as Any, _ col: Any = Optional<Any>.none as Any) -> Any? {
  if !(specTruthy(egIsNumeric(col))) {
    return ["ok": true as Any, "value": raw]
  }
  var s: Any = (specTrim(egText(raw)) as Any)
  if specEq(specGet(col, "type"), "currency") {
    s = (specTrim(specReplace(regexReplace(s, ",", ""), egSymbol(col), "")) as Any)
  }
  if specEq(s, "") {
    return ["ok": true as Any, "value": Optional<Any>.none as Any]
  }
  if !(specTruthy(regexTest(s, "^[+-]?([0-9]+[.]?[0-9]*|[.][0-9]+)([eE][+-]?[0-9]+)?$"))) {
    return ["ok": false as Any, "value": Optional<Any>.none as Any]
  }
  var n: Any = (specParseFloat(s) as Any)
  if specEq(specGet(col, "type"), "currency") {
    n = (specParseFloat(specToFixed(specNum(n), specInt(specNum(egDecimals(col))))) as Any)
  }
  return ["ok": true as Any, "value": n]
}
