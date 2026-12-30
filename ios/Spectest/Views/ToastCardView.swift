import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class ToastCardViewModel {
  var actionIcon: Any = ""
  var actionLabel: Any = ""
  var detail: Any = ""
  var message: Any = ""
  var severity: Any = "info"
  var hasAction: Any { specNeq(actionLabel, "") }
  var hasDetail: Any { specNeq(detail, "") }
  var toneBg: Any { ({ () -> Any in switch specString(severity) {
case specString("success"): return ThemeManager.shared.rawToken("success-bg")
case specString("error"): return ThemeManager.shared.rawToken("destructive-bg")
case specString("warning"): return ThemeManager.shared.rawToken("warning-bg")
default: return ThemeManager.shared.rawToken("interactive-bg")
} })() }
  var toneBorder: Any { ({ () -> Any in switch specString(severity) {
case specString("success"): return "1px solid #10b981"
case specString("error"): return "1px solid #dc2626"
case specString("warning"): return ThemeManager.shared.rawToken("borders-warning")
default: return "1px solid #3fa1ff"
} })() }
  var toneFg: Any { ({ () -> Any in switch specString(severity) {
case specString("success"): return ThemeManager.shared.rawToken("success-text")
case specString("error"): return ThemeManager.shared.rawToken("destructive-text")
case specString("warning"): return ThemeManager.shared.rawToken("warning-text")
default: return ThemeManager.shared.rawToken("interactive-text")
} })() }
  var toneIcon: Any { ({ () -> Any in switch specString(severity) {
case specString("success"): return "check"
case specString("error"): return "alert-triangle"
case specString("warning"): return "alert-triangle"
default: return "info"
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

struct ToastCardView: View {
  @State private var vm = ToastCardViewModel()
  @Environment(\.specMountFills) private var specMountFills
  var actionIcon: Any = ""
  var actionLabel: Any = ""
  var detail: Any = ""
  var message: Any = ""
  var severity: Any = "info"
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  init(actionIcon: Any = "", actionLabel: Any = "", detail: Any = "", message: Any = "", severity: Any = "info", onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil) { let _m = ToastCardViewModel(); _m.actionIcon = actionIcon; _m.actionLabel = actionLabel; _m.detail = detail; _m.message = message; _m.severity = severity; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.actionIcon = actionIcon; self.actionLabel = actionLabel; self.detail = detail; self.message = message; self.severity = severity; self.onDispatch = onDispatch }
  private var _specParamKey: String { specChangeKey(actionIcon) + "\u{1}" + specChangeKey(actionLabel) + "\u{1}" + specChangeKey(detail) + "\u{1}" + specChangeKey(message) + "\u{1}" + specChangeKey(severity) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.actionIcon = actionIcon; vm.actionLabel = actionLabel; vm.detail = detail; vm.message = message; vm.severity = severity }
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .center, spacing: CGFloat(12)) {
        Group {
          if !(specString(vm.toneIcon).trimmingCharacters(in: .whitespaces).isEmpty || specString(vm.toneIcon) == "none") {
            Image(systemName: specIconName(specString(vm.toneIcon)))
              .font(.system(size: specPx(16)))
              .foregroundStyle(Color(hex: vm.toneFg as? String ?? "transparent"))
              .frame(minHeight: specPx(16))
          }
        }
        VStack(alignment: .leading, spacing: CGFloat(2)) {
          Text(verbatim: specString(vm.message))
            .font(.footnote)
            .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-body-sm-strong-fontWeight")))
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(Color(hex: vm.toneFg as? String ?? "transparent"))
          if (vm.hasDetail) as? Bool ?? false {
          Text(verbatim: specString(vm.detail))
            .font(.caption2)
            .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-xs-fontWeight")))
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(Color(hex: vm.toneFg as? String ?? "transparent"))
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .specFlexGrow(1)
        if (vm.hasAction) as? Bool ?? false {
        VStack(alignment: .leading, spacing: 0) {
          if (vm.hasAction) as? Bool ?? false {
            Button(action: { specClick { Task { @MainActor in await vm.dispatch("action") } } }) {
              HStack(spacing: 4) {
                if !(specString(vm.actionIcon).trimmingCharacters(in: .whitespaces).isEmpty || specString(vm.actionIcon) == "none") {
                  Image(systemName: specIconName(specString(vm.actionIcon)))
                }
                Text(specString(vm.actionLabel))
              }
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .font(.footnote.weight(.medium))
                .foregroundStyle(ThemeManager.shared.color("interactive"))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 8))
                .background(ThemeManager.shared.color("surface"), in: RoundedRectangle(cornerRadius: 8))
                .overlay(AnyShape(RoundedRectangle(cornerRadius: 8)).stroke(ThemeManager.shared.color("border"), lineWidth: 1))
            }
          }
        }
        .specColumnCap(inRow: true)
        }
        Button(action: { specClick { Task { @MainActor in await vm.dispatch("dismiss") } } }) {
          Image(systemName: specIconName(specString("x")))
            .accessibilityLabel(specString("Dismiss"))
            .font(.footnote.weight(.medium))
            .foregroundStyle(ThemeManager.shared.color("text-secondary"))
            .padding(.horizontal, 9)
            .padding(.vertical, 9)
        }
      }
      .padding(specBorderWidth(vm.toneBorder))
      .padding(.leading, CGFloat(16))
      .padding(.trailing, CGFloat(16))
      .padding(.top, CGFloat(12))
      .padding(.bottom, CGFloat(12))
      .frame(maxWidth: specMountFills ? .infinity : nil, alignment: .center)
      .background(specFill(vm.toneBg), in: RoundedRectangle(cornerRadius: CGFloat(10)))
      .clipShape(RoundedRectangle(cornerRadius: CGFloat(10)))
      .specBorderAll(vm.toneBorder, radius: CGFloat(10))
      .specBoxShadow("0 12px 24px rgba(14,22,38,0.16), 0 4px 8px rgba(14,22,38,0.08)", radius: CGFloat(10))
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.actionIcon = actionIcon
      vm.actionLabel = actionLabel
      vm.detail = detail
      vm.message = message
      vm.severity = severity
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.message, message) { vm.message = message }; if !specSame(vm.detail, detail) { vm.detail = detail }; if !specSame(vm.severity, severity) { vm.severity = severity }; if !specSame(vm.actionLabel, actionLabel) { vm.actionLabel = actionLabel }; if !specSame(vm.actionIcon, actionIcon) { vm.actionIcon = actionIcon } }
  }
}
