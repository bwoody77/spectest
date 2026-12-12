import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class SeverityBadgeViewModel {
  var severity: Any? = nil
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

struct SeverityBadgeView: View {
  @State private var vm = SeverityBadgeViewModel()
  var severity: Any? = nil
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  init(severity: Any? = nil, onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil) { let _m = SeverityBadgeViewModel(); _m.severity = severity; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.severity = severity; self.onDispatch = onDispatch }
  private var _specParamKey: String { specChangeKey(severity) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.severity = severity }
    VStack(alignment: .leading, spacing: 0) {
      Text(specString(({ () -> Any in switch specString(vm.severity) {
case specString("info"): return "Info"
case specString("success"): return "Success"
case specString("warning"): return "Warning"
case specString("error"): return "Error"
default: return "Unknown"
} })()))
        .font(.caption.weight(.medium))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .foregroundStyle(specBadgeForeground(specString(({ () -> Any in switch specString(vm.severity) {
case specString("info"): return "info"
case specString("success"): return "success"
case specString("warning"): return "warning"
case specString("error"): return "error"
default: return "neutral"
} })())))
        .background(specBadgeBackground(specString(({ () -> Any in switch specString(vm.severity) {
case specString("info"): return "info"
case specString("success"): return "success"
case specString("warning"): return "warning"
case specString("error"): return "error"
default: return "neutral"
} })())), in: Capsule())
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.severity = severity
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.severity, severity) { vm.severity = severity } }
  }
}
