import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class InfoBoxViewModel {
  var title: Any = "Info Box"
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

struct InfoBoxView: View {
  @State private var vm = InfoBoxViewModel()
  @Environment(\.specMountFills) private var specMountFills
  var title: Any = "Info Box"
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  var specChildren: AnyView = AnyView(EmptyView())
  init(title: Any = "Info Box", onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil, specChildren: AnyView = AnyView(EmptyView())) { let _m = InfoBoxViewModel(); _m.title = title; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.title = title; self.onDispatch = onDispatch; self.specChildren = specChildren }
  private var _specParamKey: String { specChangeKey(title) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.title = title }
    VStack(alignment: .leading, spacing: 0) {
      VStack(alignment: .leading, spacing: specPx(ThemeManager.shared.rawToken("spacing-2"))) {
        Text(verbatim: specString(vm.title))
          .font(.footnote)
          .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-sm-fontWeight")))
          .foregroundStyle(ThemeManager.shared.color("text-secondary"))
        specChildren
      }
      .specColumnCap()
      .padding(specBorderWidth(ThemeManager.shared.rawToken("borders-default")))
      .padding(specPx(ThemeManager.shared.rawToken("spacing-4")))
      .frame(maxWidth: specMountFills ? .infinity : nil, alignment: .leading)
      .background(ThemeManager.shared.color("surface-raised"), in: RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
      .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
      .specBorderAll(ThemeManager.shared.rawToken("borders-default"), radius: specPx(ThemeManager.shared.rawToken("radius-md")))
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.title = title
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.title, title) { vm.title = title } }
  }
}
