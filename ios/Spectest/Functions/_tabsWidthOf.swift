import Foundation

func _tabsWidthOf(_ widths: Any = Optional<Any>.none as Any, _ id: Any = Optional<Any>.none as Any) -> Any? {
  let id = specString(id)
  for m in specArr(widths) {
    if specEq(specGet(m, "id"), id) {
      return specGet(m, "w")
    }
  }
  return -1.0
}
