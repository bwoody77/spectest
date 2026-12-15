import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class ToastHostViewModel {
  var actionIcon: Any = ""
  var actionLabel: Any = ""
  var anchor: Any = "right"
  var detail: Any = ""
  var liftAbove: Any = 0
  var message: Any = ""
  var severity: Any = "info"
  var toasts: Any = [] as [Any]
  var thAssertiveSaid: Any = ""
  var thPoliteSaid: Any = ""
  var thAssertiveJustEmptied: Any = false
  var thPoliteJustEmptied: Any = false
  let _timers = SpecTimers()
  var items: Any { (specNeq(message, "") ? [["id": "single" as Any, "message": message as Any, "detail": detail as Any, "severity": severity as Any, "actionLabel": actionLabel as Any, "actionIcon": actionIcon as Any] as [String: Any]] as [Any] : toasts) }
  var errorItems: Any { specArr(items).filter { specTruthy({ (t: Any) -> Any in specEq(specGet(t, "severity"), "error") }($0)) } }
  var politeItems: Any { specArr(items).filter { specTruthy({ (t: Any) -> Any in specNeq(specGet(t, "severity"), "error") }($0)) } }
  var assertiveText: Any { ((specGt(specLength(errorItems), 0)) as? Bool ?? false ? specGet((errorItems as? [Any])?[0], "message") : "") }
  var politeText: Any { ((specGt(specLength(politeItems), 0)) as? Bool ?? false ? specGet((politeItems as? [Any])?[0], "message") : "") }
  var bottomOffset: Any { ((specGt(liftAbove, 0)) as? Bool ?? false ? specAdd(specAdd(liftAbove, 24), "px") : "24px") }
  var hostRight: Any { ({ () -> Any in switch specString(anchor) {
case specString("left"): return "auto"
case specString("wide"): return "16px"
default: return "24px"
} })() }
  var hostLeft: Any { ({ () -> Any in switch specString(anchor) {
case specString("left"): return "24px"
case specString("wide"): return "16px"
default: return "auto"
} })() }
  func _specWatch_assertiveText() async {
    if (specEq(assertiveText, "") || (thAssertiveJustEmptied) as? Bool ?? false) {
      thAssertiveSaid = ""
      thAssertiveJustEmptied = true
      _timers.delay("toastAssertiveRefill", specDouble(100)) {
        self.thAssertiveJustEmptied = false
        self.thAssertiveSaid = self.assertiveText
      }
    } else {
      thAssertiveSaid = assertiveText
    }
  }
  func _specWatch_politeText() async {
    if (specEq(politeText, "") || (thPoliteJustEmptied) as? Bool ?? false) {
      thPoliteSaid = ""
      thPoliteJustEmptied = true
      _timers.delay("toastPoliteRefill", specDouble(100)) {
        self.thPoliteJustEmptied = false
        self.thPoliteSaid = self.politeText
      }
    } else {
      thPoliteSaid = politeText
    }
  }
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

struct ToastHostView: View {
  @State private var vm = ToastHostViewModel()
  var actionIcon: Any = ""
  var actionLabel: Any = ""
  var anchor: Any = "right"
  var detail: Any = ""
  var liftAbove: Any = 0
  var message: Any = ""
  var severity: Any = "info"
  var toasts: Any = [] as [Any]
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  init(actionIcon: Any = "", actionLabel: Any = "", anchor: Any = "right", detail: Any = "", liftAbove: Any = 0, message: Any = "", severity: Any = "info", toasts: Any = [] as [Any], onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil) { let _m = ToastHostViewModel(); _m.actionIcon = actionIcon; _m.actionLabel = actionLabel; _m.anchor = anchor; _m.detail = detail; _m.liftAbove = liftAbove; _m.message = message; _m.severity = severity; _m.toasts = toasts; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.actionIcon = actionIcon; self.actionLabel = actionLabel; self.anchor = anchor; self.detail = detail; self.liftAbove = liftAbove; self.message = message; self.severity = severity; self.toasts = toasts; self.onDispatch = onDispatch }
  private var _specParamKey: String { specChangeKey(actionIcon) + "\u{1}" + specChangeKey(actionLabel) + "\u{1}" + specChangeKey(anchor) + "\u{1}" + specChangeKey(detail) + "\u{1}" + specChangeKey(liftAbove) + "\u{1}" + specChangeKey(message) + "\u{1}" + specChangeKey(severity) + "\u{1}" + specChangeKey(toasts) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.actionIcon = actionIcon; vm.actionLabel = actionLabel; vm.anchor = anchor; vm.detail = detail; vm.liftAbove = liftAbove; vm.message = message; vm.severity = severity; vm.toasts = toasts }
    VStack(alignment: .leading, spacing: 0) {
      VStack(alignment: .leading, spacing: CGFloat(8)) {
        ForEach(Array(specArr(vm.items).enumerated()), id: \.offset) { _idx, t in
          ToastCardView(actionIcon: specGet(t, "actionIcon"), actionLabel: specGet(t, "actionLabel"), detail: specGet(t, "detail"), message: specGet(t, "message"), severity: specGet(t, "severity"), onDispatch: { specEvent, specPayload in
            _ = specPayload
            switch specString(specEvent) {
            case "dismiss":
              vm.dispatch("dismiss", [specGet(t, "id")] as [Any])
            case "action":
              vm.dispatch("action", [specGet(t, "id")] as [Any])
            default: break
            }
          })
            .environment(\.specMountFills, true)
        }
      }

      .overlay(alignment: .topLeading) {
        ZStack(alignment: .topLeading) {
          if specLiveHasWords([specString(vm.thAssertiveSaid)]) {
          VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: specString(vm.thAssertiveSaid))
          }
          .padding(specBorderWidth("none"))
          .frame(width: CGFloat(1), alignment: .leading)
          .specFrameHeight(CGFloat(1), alignment: .top)
          .clipped()
          .specBorderAll("none", radius: CGFloat(0))
          .padding(CGFloat(-1))
          .specLiveRegion([specString(vm.thAssertiveSaid)], assertive: true, collapses: true)
          }
          if specLiveHasWords([specString(vm.thPoliteSaid)]) {
          VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: specString(vm.thPoliteSaid))
          }
          .padding(specBorderWidth("none"))
          .frame(width: CGFloat(1), alignment: .leading)
          .specFrameHeight(CGFloat(1), alignment: .top)
          .clipped()
          .specBorderAll("none", radius: CGFloat(0))
          .padding(CGFloat(-1))
          .specLiveRegion([specString(vm.thPoliteSaid)], assertive: false, collapses: true)
          }
        }
      }
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.actionIcon = actionIcon
      vm.actionLabel = actionLabel
      vm.anchor = anchor
      vm.detail = detail
      vm.liftAbove = liftAbove
      vm.message = message
      vm.severity = severity
      vm.toasts = toasts
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .onDisappear { vm._timers.clearAll() }
    .onChange(of: specChangeKey(vm.assertiveText)) { _, _ in Task { @MainActor in await vm._specWatch_assertiveText() } }
    .task { await vm._specWatch_assertiveText() }
    .onChange(of: specChangeKey(vm.politeText)) { _, _ in Task { @MainActor in await vm._specWatch_politeText() } }
    .task { await vm._specWatch_politeText() }
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.message, message) { vm.message = message }; if !specSame(vm.detail, detail) { vm.detail = detail }; if !specSame(vm.severity, severity) { vm.severity = severity }; if !specSame(vm.toasts, toasts) { vm.toasts = toasts }; if !specSame(vm.liftAbove, liftAbove) { vm.liftAbove = liftAbove }; if !specSame(vm.anchor, anchor) { vm.anchor = anchor }; if !specSame(vm.actionLabel, actionLabel) { vm.actionLabel = actionLabel }; if !specSame(vm.actionIcon, actionIcon) { vm.actionIcon = actionIcon } }
  }
}
