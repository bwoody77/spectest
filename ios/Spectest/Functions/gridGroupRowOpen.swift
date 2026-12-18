import Foundation

func gridGroupRowOpen(_ grouped: Any = Optional<Any>.none as Any, _ collapsed: Any = Optional<Any>.none as Any, _ open: Any = Optional<Any>.none as Any, _ row: Any = Optional<Any>.none as Any) -> Any? {
  let grouped = (grouped as? Bool) ?? false
  let collapsed = specArr(collapsed)
  let open = specArr(open)
  let row = (row as? [String: Any]) ?? [:]
  if grouped {
    return gridDerivedIsOpen(collapsed, specGet(row, "_group"))
  }
  return gridGroupIsOpen(open, specGet(row, "_key"))
}
