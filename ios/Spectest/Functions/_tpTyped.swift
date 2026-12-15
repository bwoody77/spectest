import Foundation

func _tpTyped(_ raw: Any = Optional<Any>.none as Any, _ tzOffset: Any = Optional<Any>.none as Any) -> Any? {
  let tzOffset = specString(tzOffset)
  if specIsNil(raw) {
    return nil
  }
  var s: Any = (specToLowerCase(specTrim("\(specString(raw))")) as Any)
  if specEq(s, "") {
    return nil
  }
  var m: Any = regexMatch(s, "^(\\d{1,2})(?::?(\\d{2}))?\\s*(a|am|p|pm)?\\.?$")
  if specIsNil(m) {
    var legacy: Any = _tpNormalize(s, tzOffset)
    if specEq(legacy, "") {
      return nil
    }
    return ["h": specParseInt(specSlice(legacy, 0.0, 2.0), specInt(10.0)) as Any, "m": specParseInt(specSlice(legacy, 3.0), specInt(10.0)) as Any, "explicit": false as Any, "wide": true as Any]
  }
  var h: Any = (specParseInt(specGet(m, 1.0), specInt(10.0)) as Any)
  var mins: Any = ((!specIsNil(specGet(m, 2.0)) ? specParseInt(specGet(m, 2.0), specInt(10.0)) : 0.0) as Any)
  var mer: Any = specOr(specGet(m, 3.0), "")
  if specGt(mins, 59.0) {
    return nil
  }
  if specNeq(mer, "") {
    if (specLt(h, 1.0) || specGt(h, 12.0)) {
      return nil
    }
    var hh: Any = (specEq(h, 12.0) ? 0.0 : h)
    return ["h": (specString(mer).hasPrefix("p") ? specAdd(hh, 12.0) : hh), "m": mins, "explicit": true as Any, "wide": false as Any]
  }
  if specGt(h, 23.0) {
    return nil
  }
  return ["h": h, "m": mins, "explicit": false as Any, "wide": (specGt(h, 12.0) || specString(s).hasPrefix("0")) as Any]
}
