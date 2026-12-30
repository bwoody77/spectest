import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class TabsMenuRowViewModel {
  var countTone: Any = "state"
  var focused: Any = false
  var ring: Any = false
  var tab: Any? = nil
  var countText: Any { (!specIsNil(specGet(tab, "count")) ? specString(specGet(tab, "count")) : "") }
  var countBg: Any { (specEq(countTone, "strong") ? ThemeManager.shared.rawToken("tab-countStrongBg") : ThemeManager.shared.rawToken("surface-hover")) }
  var countFg: Any { (specEq(countTone, "strong") ? ThemeManager.shared.rawToken("tab-countStrongColor") : ThemeManager.shared.rawToken("text-tertiary")) }
  var ringBorder: Any { specAdd("2px solid ", (((focused) as? Bool ?? false && (ring) as? Bool ?? false) ? ThemeManager.shared.rawToken("interactive") : "transparent")) }
  @ObservationIgnored var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)?
  func dispatch(_ event: Any, _ payload: Any? = nil) { onDispatch?(event, payload) }
  func _specTakeDispatch(_ f: ((_ event: Any, _ payload: Any?) -> Void)?) { onDispatch = f }
  @ObservationIgnored var _specPropKey = ""
  @ObservationIgnored var _specPropSynced: String?
  func _specTakeProps(_ k: String, _ write: @escaping @MainActor () -> Void) {
    _specPropKey = k
    guard let was = _specPropSynced else { _specPropSynced = k; return }
    if was == k { return }
    Task { @MainActor in if self._specPropKey == k, self._specPropSynced != k { self._specPropSynced = k; write() } }
  }
}

struct TabsMenuRowView: View {
  @State private var vm = TabsMenuRowViewModel()
  var countTone: Any = "state"
  var focused: Any = false
  var ring: Any = false
  var tab: Any? = nil
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  init(countTone: Any = "state", focused: Any = false, ring: Any = false, tab: Any? = nil, onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil) { let _m = TabsMenuRowViewModel(); _m.countTone = countTone; _m.focused = focused; _m.ring = ring; _m.tab = tab; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.countTone = countTone; self.focused = focused; self.ring = ring; self.tab = tab; self.onDispatch = onDispatch }
  private var _specParamKey: String { specChangeKey(countTone) + "\u{1}" + specChangeKey(focused) + "\u{1}" + specChangeKey(ring) + "\u{1}" + specChangeKey(tab) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.countTone = countTone; vm.focused = focused; vm.ring = ring; vm.tab = tab }
    VStack(alignment: .leading, spacing: 0) {
      Button(action: { specClick { Task { @MainActor in await vm.dispatch("pick", [specGet(vm.tab, "id")] as [Any]) } } }) {
        HStack(alignment: .center, spacing: CGFloat(12)) {
          if !specIsNil(specGet(vm.tab, "icon")) {
          VStack(alignment: .leading, spacing: 0) {
            if !specIsNil(specGet(vm.tab, "icon")) {
              Group {
                if !(specString(specGet(vm.tab, "icon")).trimmingCharacters(in: .whitespaces).isEmpty || specString(specGet(vm.tab, "icon")) == "none") {
                  Image(systemName: specIconName(specString(specGet(vm.tab, "icon"))))
                    .font(.system(size: specPx(14)))
                    .foregroundStyle(ThemeManager.shared.color("text-tertiary"))
                    .frame(minHeight: specPx(14))
                }
              }
            }
          }
          .specColumnCap(inRow: true)
          }
          Text(verbatim: specString(specGet(vm.tab, "label")))
            .font(.footnote)
            .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-body-sm-fontWeight")))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(ThemeManager.shared.color("text-primary"))
            .frame(maxWidth: .infinity, alignment: .leading)
          .specFlexGrow(1)
          if !specIsNil(specGet(vm.tab, "count")) {
          HStack(alignment: .center, spacing: 0) {
            Text(verbatim: specString(vm.countText))
              .font(.caption2)
              .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-xs-strong-fontWeight")))
              .fixedSize(horizontal: false, vertical: true)
              .foregroundStyle(Color(hex: vm.countFg as? String ?? "transparent"))
          }
          .padding(.leading, CGFloat(6))
          .padding(.trailing, CGFloat(6))
          .specFrameHeight(CGFloat(18), alignment: .center)
          .background(specFill(vm.countBg), in: RoundedRectangle(cornerRadius: CGFloat(9)))
          .clipShape(RoundedRectangle(cornerRadius: CGFloat(9)))
          }
        }
        .padding(specBorderWidth(vm.ringBorder))
        .padding(.vertical, CGFloat(5))
        .padding(.horizontal, CGFloat(8))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.clear, in: RoundedRectangle(cornerRadius: ThemeManager.shared.radius("sm")))
        .clipShape(RoundedRectangle(cornerRadius: ThemeManager.shared.radius("sm")))
        .specBorderAll(vm.ringBorder, radius: ThemeManager.shared.radius("sm"))
        .hoverEffect(.highlight)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .specFullBasis()
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .specFullBasis()
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.countTone = countTone
      vm.focused = focused
      vm.ring = ring
      vm.tab = tab
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.tab, tab) { vm.tab = tab }; if !specSame(vm.focused, focused) { vm.focused = focused }; if !specSame(vm.ring, ring) { vm.ring = ring }; if !specSame(vm.countTone, countTone) { vm.countTone = countTone } }
  }
}
