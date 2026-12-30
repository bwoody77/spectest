import Foundation

func perfGridCell(_ row: Any = Optional<Any>.none as Any, _ key: Any = Optional<Any>.none as Any) -> Any? {
  let key = specString(key)
  var value: Any = specGet(row, key)
  if specIsNil(value) {
    return ""
  }
  return ((key == "price") ? ("$" + specToFixed(specNum(value), specInt(2.0))) : specString(value))
}
