import Foundation

func gridFilterName(_ col: Any = Optional<Any>.none as Any) -> Any? {
  let col = (col as? [String: Any]) ?? [:]
  var column: Any = specGet(col, "key")
  if (!specIsNil(specGet(col, "label")) && specNeq(specGet(col, "label"), "")) {
    column = specGet(col, "label")
  }
  if (!specIsNil(specGet(col, "header")) && specNeq(specGet(col, "header"), "")) {
    column = specGet(col, "header")
  }
  return "Filter \(specString(column))"
}
