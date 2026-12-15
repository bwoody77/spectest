import Foundation

func _tpNormalize(_ raw: Any = Optional<Any>.none as Any, _ tzOffset: Any = Optional<Any>.none as Any) -> Any? {
  let tzOffset = specString(tzOffset)
  if specIsNil(raw) {
    return ""
  }
  var s: Any = (specToLowerCase(specTrim("\(specString(raw))")) as Any)
  if specEq(s, "") {
    return ""
  }
  if specEq(s, "noon") {
    return "12:00"
  }
  if specEq(s, "midnight") {
    return "00:00"
  }
  if specEq(s, "now") {
    return _tpNow(tzOffset)
  }
  var mer: Any = ("" as Any)
  var sfx: Any = regexMatch(s, "^([0-9:]+)\\s*(a|am|p|pm)\\.?$")
  if !specIsNil(sfx) {
    s = specGet(sfx, 1.0)
    mer = specGet(sfx, 2.0)
  }
  var h: Any = ("" as Any)
  var m: Any = ("" as Any)
  if specIncludes(s, ":") {
    var parts: Any = (specSplit(specString(s), ":") as Any)
    if (specLength(parts) != 2.0) {
      return ""
    }
    h = specGet(parts, 0.0)
    m = specGet(parts, 1.0)
  } else {
    if !(specTruthy(regexTest(s, "^\\d{1,4}$"))) {
      return ""
    }
    var n: Any = (specLength(s) as Any)
    if specLte(n, 2.0) {
      h = s
      m = ("0" as Any)
    } else {
      if specEq(n, 3.0) {
        h = specSlice(s, 0.0, 1.0)
        m = specSlice(s, 1.0)
      } else {
        h = specSlice(s, 0.0, 2.0)
        m = specSlice(s, 2.0)
      }
    }
  }
  if !(specTruthy(regexTest(h, "^\\d{1,2}$"))) {
    return ""
  }
  if !(specTruthy(regexTest(m, "^\\d{1,2}$"))) {
    return ""
  }
  var hi: Any = (specParseInt(h, specInt(10.0)) as Any)
  var mi: Any = (specParseInt(m, specInt(10.0)) as Any)
  if (((specLt(hi, 0.0) || specGt(hi, 23.0)) || specLt(mi, 0.0)) || specGt(mi, 59.0)) {
    return ""
  }
  if specNeq(mer, "") {
    if (specLt(hi, 1.0) || specGt(hi, 12.0)) {
      return ""
    }
    hi = ((specNum(hi).truncatingRemainder(dividingBy: 12.0) + (specString(mer).hasPrefix("p") ? 12.0 : 0.0)) as Any)
  }
  return _tpHhmm(hi, mi)
}
