import Foundation

func _tpReadingFits(_ maxWidth: Any = Optional<Any>.none as Any, _ boxWidth: Any = Optional<Any>.none as Any) -> Any? {
  let maxWidth = specString(maxWidth)
  let boxWidth = specString(boxWidth)
  var w: Any = (((boxWidth != "") ? boxWidth : maxWidth) as Any)
  var m: Any = regexMatch(w, "^(\\d+)px$")
  if specIsNil(m) {
    return true
  }
  return (specParseInt(specGet(m, 1.0), specInt(10.0)) >= 120.0)
}
