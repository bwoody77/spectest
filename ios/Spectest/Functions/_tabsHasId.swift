import Foundation

func _tabsHasId(_ items: Any = Optional<Any>.none as Any, _ id: Any = Optional<Any>.none as Any) -> Any? {
  let id = specString(id)
  for item in specArr(items) {
    if specEq(specGet(item, "id"), id) {
      return true
    }
  }
  return false
}
