import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class TabsMoreButtonViewModel {
  var label: Any = "More"
  var labelScale: Any = ""
  var name: Any = ""
  var open: Any = false
  var size: Any = "md"
  var variant: Any = "pill"
  var md: Any { SpecViewport.shared.width >= 768 }
  var touchMinHeight: Any { ((specEq(variant, "underline") && ((!((md) as? Bool ?? false))) as? Bool ?? false) ? "44px" : "") }
  var padY: Any { (specEq(variant, "segmented") ? (specEq(size, "sm") ? "1px" : "6px") : (specEq(size, "sm") ? (specEq(variant, "pill") ? "4px" : "5px") : (specEq(variant, "pill") ? "9px" : "10px"))) }
  var padX: Any { (specEq(variant, "segmented") ? "12px" : (specEq(size, "sm") ? (specEq(variant, "pill") ? "10px" : "12px") : (specEq(variant, "pill") ? "12px" : "16px"))) }
  var itemRadius: Any { (specEq(variant, "pill") ? "8px" : (specEq(variant, "segmented") ? "7px" : "0px")) }
  var itemBorderBot: Any { (specEq(variant, "underline") ? "2px solid transparent" : "1px solid transparent") }
  var openRadius: Any { (specEq(variant, "underline") ? "6px 6px 0 0" : itemRadius) }
  var bg: Any { ((open) as? Bool ?? false ? ThemeManager.shared.rawToken("surface-hover") : "transparent") }
  var fg: Any { ((open) as? Bool ?? false ? ThemeManager.shared.rawToken("text-primary") : ThemeManager.shared.rawToken("text-secondary")) }
  var labelFontSize: Any { labelScale }
  var ariaName: Any { (specNeq(name, "") ? name : Optional<Any>.none as Any) }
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

struct TabsMoreButtonView: View {
  @State private var vm = TabsMoreButtonViewModel()
  @Environment(\.specMountFills) private var specMountFills
  var label: Any = "More"
  var labelScale: Any = ""
  var name: Any = ""
  var open: Any = false
  var size: Any = "md"
  var variant: Any = "pill"
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  init(label: Any = "More", labelScale: Any = "", name: Any = "", open: Any = false, size: Any = "md", variant: Any = "pill", onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil) { let _m = TabsMoreButtonViewModel(); _m.label = label; _m.labelScale = labelScale; _m.name = name; _m.open = open; _m.size = size; _m.variant = variant; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.label = label; self.labelScale = labelScale; self.name = name; self.open = open; self.size = size; self.variant = variant; self.onDispatch = onDispatch }
  private var _specParamKey: String { specChangeKey(label) + "\u{1}" + specChangeKey(labelScale) + "\u{1}" + specChangeKey(name) + "\u{1}" + specChangeKey(open) + "\u{1}" + specChangeKey(size) + "\u{1}" + specChangeKey(variant) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.label = label; vm.labelScale = labelScale; vm.name = name; vm.open = open; vm.size = size; vm.variant = variant }
    VStack(alignment: .leading, spacing: 0) {
      Button(action: { specClick { Task { @MainActor in await vm.dispatch("toggle") } } }) {
        HStack(alignment: .center, spacing: CGFloat(6)) {
          Text(verbatim: specString(vm.label))
            .font(.system(size: specPx(vm.labelFontSize)))
            .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-body-sm-strong-fontWeight")))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(Color(hex: vm.fg as? String ?? "transparent"))
          Image(systemName: specIconName(specString("chevron-down")))
            .font(.system(size: specPx(14)))
            .foregroundStyle(ThemeManager.shared.color("text-tertiary"))
            .frame(minHeight: specPx(14))
        }
        .padding(.bottom, specBorderWidth(vm.itemBorderBot))
        .padding(.top, specBorderWidth("1px solid transparent"))
        .padding(.bottom, specBorderShorthandWidth("1px solid transparent", unless: vm.itemBorderBot))
        .padding(.leading, specBorderWidth("1px solid transparent"))
        .padding(.trailing, specBorderWidth("1px solid transparent"))
        .padding(.leading, specPx(vm.padX))
        .padding(.trailing, specPx(vm.padX))
        .padding(.top, specPx(vm.padY))
        .padding(.bottom, specPx(vm.padY))
        .frame(minHeight: specPx(vm.touchMinHeight), alignment: .center)
        .background(specFill(vm.bg), in: RoundedRectangle(cornerRadius: specPx(vm.openRadius)))
        .specBorderSides("1px solid transparent", top: nil, right: nil, bottom: vm.itemBorderBot, left: nil, radius: specPx(vm.openRadius))
        .hoverEffect(.highlight)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .specAriaLabel(vm.ariaName)
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.label = label
      vm.labelScale = labelScale
      vm.name = name
      vm.open = open
      vm.size = size
      vm.variant = variant
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.label, label) { vm.label = label }; if !specSame(vm.name, name) { vm.name = name }; if !specSame(vm.open, open) { vm.open = open }; if !specSame(vm.variant, variant) { vm.variant = variant }; if !specSame(vm.size, size) { vm.size = size }; if !specSame(vm.labelScale, labelScale) { vm.labelScale = labelScale } }
  }
}
