import Foundation

func _tpReadingText(_ raw: Any = Optional<Any>.none as Any) -> Any? {
  if specIsNil(raw) {
    return ""
  }
  var s: Any = (specToLowerCase(specTrim("\(specString(raw))")) as Any)
  if specTruthy(regexTest(s, "^\\d\\d$")) {
    var n: Any = (specParseInt(s, specInt(10.0)) as Any)
    var tens: Any = (specParseInt(specSlice(s, 1.0), specInt(10.0)) as Any)
    if (specGt(n, 23.0) && specLt(tens, 6.0)) {
      return (((specString(specSlice(s, 0.0, 1.0)) + ":") + specString(specSlice(s, 1.0))) + "0")
    }
  }
  return s
}
