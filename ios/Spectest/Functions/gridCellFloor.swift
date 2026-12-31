import Foundation

func gridCellFloor(_ rowMin: Any = Optional<Any>.none as Any) -> Any? {
  let rowMin = specString(rowMin)
  var px: Any = gridLenPx(rowMin)
  return (specGt(px, 1.0) ? ((specString((specNum(px) - 1.0)) + "") + "px") : "auto")
}
