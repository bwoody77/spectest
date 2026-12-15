import Foundation

func _tpPlaceholder(_ placeholder: Any = Optional<Any>.none as Any, _ twelve: Any = Optional<Any>.none as Any) -> Any? {
  let placeholder = specString(placeholder)
  let twelve = (twelve as? Bool) ?? false
  if !(specTruthy(regexTest(placeholder, "^[0-9][0-9]:[0-9][0-9]$"))) {
    return placeholder
  }
  var shown: Any = _tpShown(placeholder, twelve)
  return (specNeq(shown, "") ? shown : placeholder)
}
