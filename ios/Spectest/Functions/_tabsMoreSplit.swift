import Foundation

func _tabsMoreSplit(_ items: Any = Optional<Any>.none as Any, _ widths: Any = Optional<Any>.none as Any, _ avail: Any = Optional<Any>.none as Any, _ moreW: Any = Optional<Any>.none as Any, _ gap: Any = Optional<Any>.none as Any, _ activeId: Any = Optional<Any>.none as Any) -> Any? {
  let avail = specDouble(avail)
  let moreW = specDouble(moreW)
  let gap = specDouble(gap)
  let activeId = specString(activeId)
  if (avail <= 0.0) {
    return ["shown": items, "hidden": ([] as [Any]) as Any]
  }
  var total: Any = (0.0 as Any)
  var known: Any = (true as Any)
  for (_idx, item) in specArr(items).enumerated() {
    let i = Double(_idx)
    var w: Any = _tabsWidthOf(widths, specGet(item, "id"))
    if specLt(w, 0.0) {
      known = (false as Any)
    }
    total = specAdd(specAdd(total, specMax(w, 0.0)), ((i > 0.0) ? gap : 0.0))
  }
  if (specEq(known, false) || specLte(total, avail)) {
    return ["shown": items, "hidden": ([] as [Any]) as Any]
  }
  var budget: Any = (((avail - moreW) - gap) as Any)
  var hasActive: Any = _tabsHasId(items, activeId)
  var used: Any = (specTruthy(hasActive) ? _tabsWidthOf(widths, activeId) : (0.0 as Any as Any?))
  var count: Any = ((specTruthy(hasActive) ? 1.0 : 0.0) as Any)
  var open: Any = (true as Any)
  var keep: Any = (([] as [Any]) as Any)
  for item in specArr(items) {
    if specTruthy(specAnd(specNeq(specGet(item, "id"), activeId), open)) {
      var w: Any = _tabsWidthOf(widths, specGet(item, "id"))
      var need: Any = (specGt(count, 0.0) ? specAdd(w, gap) : w)
      if specLte(specAdd(used, need), budget) {
        used = specAdd(used, need)
        count = specAdd(count, 1.0)
        specPush(&keep, specGet(item, "id"))
      } else {
        open = (false as Any)
      }
    }
  }
  var shown: Any = (specArr(items).filter { specTruthy({ (t) in (specEq(specGet(t, "id"), activeId) || specArr(keep).contains { specTruthy({ (k) in specEq(k, specGet(t, "id")) }($0)) }) }($0)) } as Any)
  var hidden: Any = (specArr(items).filter { specTruthy({ (t) in (specNeq(specGet(t, "id"), activeId) && !(specArr(keep).contains { specTruthy({ (k) in specEq(k, specGet(t, "id")) }($0)) })) }($0)) } as Any)
  return ["shown": shown, "hidden": hidden]
}
