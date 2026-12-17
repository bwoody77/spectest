import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class FABViewModel {
  var ariaLabel: Any = ""
  var bottomOffset: Any = "0px"
  var icon: Any = "plus"
  var label: Any = ""
  var size: Any = "md"
  var btnSize: Any { ({ () -> Any in switch specString(size) {
case specString("sm"): return "40px"
case specString("lg"): return "64px"
default: return "56px"
} })() }
  var iconSize: Any { ({ () -> Any in switch specString(size) {
case specString("sm"): return "18px"
case specString("lg"): return "28px"
default: return "24px"
} })() }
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

struct FABView: View {
  @State private var vm = FABViewModel()
  var ariaLabel: Any = ""
  var bottomOffset: Any = "0px"
  var icon: Any = "plus"
  var label: Any = ""
  var size: Any = "md"
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  init(ariaLabel: Any = "", bottomOffset: Any = "0px", icon: Any = "plus", label: Any = "", size: Any = "md", onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil) { let _m = FABViewModel(); _m.ariaLabel = ariaLabel; _m.bottomOffset = bottomOffset; _m.icon = icon; _m.label = label; _m.size = size; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.ariaLabel = ariaLabel; self.bottomOffset = bottomOffset; self.icon = icon; self.label = label; self.size = size; self.onDispatch = onDispatch }
  private var _specParamKey: String { specChangeKey(ariaLabel) + "\u{1}" + specChangeKey(bottomOffset) + "\u{1}" + specChangeKey(icon) + "\u{1}" + specChangeKey(label) + "\u{1}" + specChangeKey(size) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.ariaLabel = ariaLabel; vm.bottomOffset = bottomOffset; vm.icon = icon; vm.label = label; vm.size = size }
    VStack(alignment: .leading, spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        Button(action: { specClick { Task { @MainActor in await vm.dispatch("click") } } }) {
          HStack(alignment: .center, spacing: CGFloat(8)) {
            Group {
              if !(specString(vm.icon).trimmingCharacters(in: .whitespaces).isEmpty || specString(vm.icon) == "none") {
                Image(systemName: specIconName(specString(vm.icon)))
                  .font(.system(size: specPx(vm.iconSize)))
                  .foregroundStyle(ThemeManager.shared.color("on-interactive"))
                  .frame(minHeight: specPx(vm.iconSize))
              }
            }
            if specNeq(vm.label, "") {
            Text(verbatim: specString(vm.label))
              .font(.body)
              .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-md-strong-fontWeight")))
              .foregroundStyle(ThemeManager.shared.color("on-interactive"))
            }
          }
          .padding(specBorderWidth("none"))
          .padding(.leading, specPx((specNeq(vm.label, "") ? ThemeManager.shared.rawToken("spacing-4") : "0px")))
          .padding(.trailing, specPx((specNeq(vm.label, "") ? ThemeManager.shared.rawToken("spacing-4") : "0px")))
          .specFrameWidth((specNeq(vm.label, "") ? "auto" : vm.btnSize), alignment: .center)
          .specFrameHeight(specPx(vm.btnSize), alignment: .center)
          .frame(minWidth: specPx(vm.btnSize), alignment: .center)
          .background(ThemeManager.shared.color("interactive"), in: RoundedRectangle(cornerRadius: specPx((specNeq(vm.label, "") ? "28px" : "50%"))))
          .specBorderAll("none", radius: specPx((specNeq(vm.label, "") ? "28px" : "50%")))
          .specBoxShadow(ThemeManager.shared.rawToken("elevation-raised"), radius: specPx((specNeq(vm.label, "") ? "28px" : "50%")))
          .hoverEffect(.highlight)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .specAriaLabel((specNeq(vm.ariaLabel, "") ? vm.ariaLabel : (specNeq(vm.label, "") ? vm.label : vm.icon)))
        .specFullBasis(specString((specNeq(vm.label, "") ? "auto" : vm.btnSize)) == "100%")
      }
      .specPercentHost()
      .padding(.bottom, specPx(vm.bottomOffset))
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.ariaLabel = ariaLabel
      vm.bottomOffset = bottomOffset
      vm.icon = icon
      vm.label = label
      vm.size = size
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.icon, icon) { vm.icon = icon }; if !specSame(vm.size, size) { vm.size = size }; if !specSame(vm.label, label) { vm.label = label }; if !specSame(vm.ariaLabel, ariaLabel) { vm.ariaLabel = ariaLabel }; if !specSame(vm.bottomOffset, bottomOffset) { vm.bottomOffset = bottomOffset } }
  }
}
