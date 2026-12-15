import Foundation

func _tpMask(_ raw: Any = Optional<Any>.none as Any) -> Any? {
  if specIsNil(raw) {
    return ""
  }
  var s: Any = ("\(specString(raw))" as Any)
  if specIncludes(s, ":") {
    return s
  }
  if !(specTruthy(regexTest(s, "^\\d{4}$"))) {
    return s
  }
  return ((specString(specSlice(s, 0.0, 2.0)) + ":") + specString(specSlice(s, 2.0)))
}
