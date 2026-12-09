import Foundation

func _tpParse(_ raw: Any = Optional<Any>.none as Any) -> Any? {
  let raw = specString(raw)
  var s: Any = (specToUpperCase(specTrim(specCoalesce(raw, ""))) as Any)
  var twelve: Any = regexMatch(s, "^(\\d{1,2}):(\\d{2}) ?(AM|PM)$")
  if !specIsNil(twelve) {
    var h12: Any = (specParseInt(specGet(twelve, 1.0), specInt(10.0)) as Any)
    var m12: Any = (specParseInt(specGet(twelve, 2.0), specInt(10.0)) as Any)
    if ((specLt(h12, 1.0) || specGt(h12, 12.0)) || specGt(m12, 59.0)) {
      return ["ok": false as Any, "h": 12.0 as Any, "m": 0.0 as Any]
    }
    return ["ok": true as Any, "h": (specNum(h12).truncatingRemainder(dividingBy: 12.0) + (specEq(specGet(twelve, 3.0), "PM") ? 12.0 : 0.0)) as Any, "m": m12]
  }
  var plain: Any = regexMatch(s, "^(\\d{1,2}):(\\d{2})$")
  if !specIsNil(plain) {
    var h24: Any = (specParseInt(specGet(plain, 1.0), specInt(10.0)) as Any)
    var m24: Any = (specParseInt(specGet(plain, 2.0), specInt(10.0)) as Any)
    if (specGt(h24, 23.0) || specGt(m24, 59.0)) {
      return ["ok": false as Any, "h": 12.0 as Any, "m": 0.0 as Any]
    }
    return ["ok": true as Any, "h": h24, "m": m24]
  }
  return ["ok": false as Any, "h": 12.0 as Any, "m": 0.0 as Any]
}
