import Foundation

func egCellName(_ row: Any = Optional<Any>.none as Any, _ column: Any = Optional<Any>.none as Any) -> Any? {
  let row = specDouble(row)
  let column = specDouble(column)
  return "Row \(specString(row)), column \(specString(column))"
}
