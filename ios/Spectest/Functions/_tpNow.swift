import Foundation

func _tpNow(_ tzOffset: Any = Optional<Any>.none as Any) -> Any? {
  let tzOffset = specString(tzOffset)
  var ms: Any = (specNowMs() as Any)
  var east: Any = (specLocalOffsetMin(specNum(ms)) as Any)
  if (tzOffset != "") {
    var o: Any = regexMatch(tzOffset, "^([+-])(\\d{2}):(\\d{2})$")
    if specIsNil(o) {
      return ""
    }
    var mins: Any = (((specParseInt(specGet(o, 2.0), specInt(10.0)) * 60.0) + specParseInt(specGet(o, 3.0), specInt(10.0))) as Any)
    east = (specEq(specGet(o, 1.0), "-") ? (0.0 - specNum(mins)) : mins)
  }
  var total: Any = ((specNum(specAdd(floor((specNum(ms) / 60000.0)), east)).truncatingRemainder(dividingBy: 1440.0) + 1440.0).truncatingRemainder(dividingBy: 1440.0) as Any)
  return _tpHhmm(floor((specNum(total) / 60.0)), specNum(total).truncatingRemainder(dividingBy: 60.0))
}
