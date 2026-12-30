import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class BottomTabBarViewModel {
  var activeTab: Any = ""
  var ariaLabel: Any = ""
  var dotTabIds: Any = [] as [Any]
  var raisedTabId: Any = ""
  var showLabels: Any = true
  var tabs: Any = [] as [Any]
  func selectTab(_ tabId: Any) {
    dispatch("tabChange", [tabId] as [Any])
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

struct BottomTabBarView: View {
  @State private var vm = BottomTabBarViewModel()
  @Environment(\.specMountFills) private var specMountFills
  var activeTab: Any = ""
  var ariaLabel: Any = ""
  var dotTabIds: Any = [] as [Any]
  var raisedTabId: Any = ""
  var showLabels: Any = true
  var tabs: Any = [] as [Any]
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  init(activeTab: Any = "", ariaLabel: Any = "", dotTabIds: Any = [] as [Any], raisedTabId: Any = "", showLabels: Any = true, tabs: Any = [] as [Any], onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil) { let _m = BottomTabBarViewModel(); _m.activeTab = activeTab; _m.ariaLabel = ariaLabel; _m.dotTabIds = dotTabIds; _m.raisedTabId = raisedTabId; _m.showLabels = showLabels; _m.tabs = tabs; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.activeTab = activeTab; self.ariaLabel = ariaLabel; self.dotTabIds = dotTabIds; self.raisedTabId = raisedTabId; self.showLabels = showLabels; self.tabs = tabs; self.onDispatch = onDispatch }
  private var _specParamKey: String { specChangeKey(activeTab) + "\u{1}" + specChangeKey(ariaLabel) + "\u{1}" + specChangeKey(dotTabIds) + "\u{1}" + specChangeKey(raisedTabId) + "\u{1}" + specChangeKey(showLabels) + "\u{1}" + specChangeKey(tabs) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.activeTab = activeTab; vm.ariaLabel = ariaLabel; vm.dotTabIds = dotTabIds; vm.raisedTabId = raisedTabId; vm.showLabels = showLabels; vm.tabs = tabs }
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .center, spacing: 0) {
        ForEach(Array(specArr(vm.tabs).enumerated()), id: \.offset) { _idx, tab in
          Button(action: { specClick { Task { @MainActor in await vm.selectTab(specGet(tab, "id")) } } }) {
            VStack(alignment: .center, spacing: CGFloat(2)) {
              if (specNeq(vm.raisedTabId, "") && specEq(vm.raisedTabId, specGet(tab, "id"))) {
              HStack(alignment: .center, spacing: 0) {
                Spacer(minLength: 0)
                if (specNeq(vm.raisedTabId, "") && specEq(vm.raisedTabId, specGet(tab, "id"))) {
                  Group {
                    if !(specString(specGet(tab, "icon")).trimmingCharacters(in: .whitespaces).isEmpty || specString(specGet(tab, "icon")) == "none") {
                      Image(systemName: specIconName(specString(specGet(tab, "icon"))))
                        .font(.system(size: specPx("26px")))
                        .foregroundStyle((specEq(vm.activeTab, specGet(tab, "id")) ? ThemeManager.shared.color("on-interactive") : ThemeManager.shared.color("text-tertiary")))
                        .frame(minHeight: specPx("26px"))
                    }
                  }
                }
                Spacer(minLength: 0)
              }
              .frame(maxWidth: .infinity)
              .padding(specBorderWidth(specAdd("3px solid ", ThemeManager.shared.rawToken("surface"))))
              .frame(width: CGFloat(56), alignment: .center)
              .specFrameHeight(CGFloat(56), alignment: .center)
              .background((specEq(vm.activeTab, specGet(tab, "id")) ? ThemeManager.shared.color("interactive") : ThemeManager.shared.color("surface-hover")), in: RoundedRectangle(cornerRadius: CGFloat(999)))
              .clipShape(RoundedRectangle(cornerRadius: CGFloat(999)))
              .specBorderAll(specAdd("3px solid ", ThemeManager.shared.rawToken("surface")), radius: CGFloat(999))
              .specBoxShadow((specEq(vm.activeTab, specGet(tab, "id")) ? ThemeManager.shared.rawToken("elevation-floating") : ThemeManager.shared.rawToken("elevation-raised")), radius: CGFloat(999))
              .padding(.top, CGFloat(-26))
              }
              if (!((specNeq(vm.raisedTabId, "") && specEq(vm.raisedTabId, specGet(tab, "id"))))) {
              VStack(alignment: .leading, spacing: 0) {
                Group {
                  if !(specString(specGet(tab, "icon")).trimmingCharacters(in: .whitespaces).isEmpty || specString(specGet(tab, "icon")) == "none") {
                    Image(systemName: specIconName(specString(specGet(tab, "icon"))))
                      .font(.system(size: specPx("22px")))
                      .foregroundStyle((specEq(vm.activeTab, specGet(tab, "id")) ? ThemeManager.shared.color("interactive") : ThemeManager.shared.color("text-tertiary")))
                      .frame(minHeight: specPx("22px"))
                  }
                }
              }

              .overlay(alignment: .topTrailing) {
                ZStack(alignment: .topTrailing) {
                  if specIncludes(vm.dotTabIds, specGet(tab, "id")) {
                  VStack(alignment: .leading, spacing: 0) {
                  }
                  .frame(width: CGFloat(8), alignment: .leading)
                  .specFrameHeight(CGFloat(8), alignment: .top)
                  .background(ThemeManager.shared.color("interactive"), in: RoundedRectangle(cornerRadius: CGFloat(999)))
                  .clipShape(RoundedRectangle(cornerRadius: CGFloat(999)))
                  .offset(x: -(CGFloat(-3)), y: CGFloat(-2))
                  }
                }
              }
              }
              if specEq(vm.showLabels, true) {
              Text(verbatim: specString(specGet(tab, "label")))
                .font(.caption2)
                .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-caption-fontWeight")))
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle((specEq(vm.activeTab, specGet(tab, "id")) ? ThemeManager.shared.color("interactive") : ThemeManager.shared.color("text-tertiary")))
              }
            }
            .padding(.top, specPx(ThemeManager.shared.rawToken("spacing-2")))
            .padding(.bottom, specPx(ThemeManager.shared.rawToken("spacing-1")))
            .frame(maxWidth: .infinity, alignment: .center)
            .accessibilityAddTraits(specAriaOn((specEq(vm.activeTab, specGet(tab, "id")) ? "page" : Optional<Any>.none as Any)) ? .isSelected : [])
            .hoverEffect(.highlight)
            .overlay(alignment: .topLeading) {
              GeometryReader { specG in
                ZStack(alignment: .topLeading) {
                  SpecPercentPlaced(left: "50%", top: "0px", right: nil, bottom: nil, width: "24px", height: "2px") {
                    if (specEq(vm.activeTab, specGet(tab, "id")) && (!((specNeq(vm.raisedTabId, "") && specEq(vm.raisedTabId, specGet(tab, "id")))))) {
                    VStack(alignment: .leading, spacing: 0) {
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .background(ThemeManager.shared.color("interactive"), in: RoundedRectangle(cornerRadius: CGFloat(1)))
                    .clipShape(RoundedRectangle(cornerRadius: CGFloat(1)))
                    .specTransform("translateX(-50%)")
                    .specFullBasis()
                    }
                  }
                }
                .frame(width: max(specG.size.width, 0), height: max(specG.size.height, 0), alignment: .topLeading)
                .environment(\.specPlacedLayerSize, specG.size)
              }
            }
            .background { Color.clear.contentShape(Rectangle()) }
          }
          .buttonStyle(.plain)
          .specAriaLabel(((specIncludes(vm.dotTabIds, specGet(tab, "id")) && (!((specNeq(vm.raisedTabId, "") && specEq(vm.raisedTabId, specGet(tab, "id")))))) ? "\(specString(specGet(tab, "label"))), new items" : specGet(tab, "label")))
          .specFlexGrow(1)
        }
      }
      .padding(.top, specBorderWidth(ThemeManager.shared.rawToken("borders-default")))
      .frame(maxWidth: specMountFills ? .infinity : nil, alignment: .center)
      .background { Color.clear.specBorderSides(nil, top: ThemeManager.shared.rawToken("borders-default"), right: nil, bottom: nil, left: nil, radius: CGFloat(0)) }
      .background(ThemeManager.shared.color("surface"))
      .accessibilityElement(children: .contain)
      .specAriaLabel((specNeq(vm.ariaLabel, "") ? vm.ariaLabel : "Primary"))
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.activeTab = activeTab
      vm.ariaLabel = ariaLabel
      vm.dotTabIds = dotTabIds
      vm.raisedTabId = raisedTabId
      vm.showLabels = showLabels
      vm.tabs = tabs
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.tabs, tabs) { vm.tabs = tabs }; if !specSame(vm.activeTab, activeTab) { vm.activeTab = activeTab }; if !specSame(vm.showLabels, showLabels) { vm.showLabels = showLabels }; if !specSame(vm.ariaLabel, ariaLabel) { vm.ariaLabel = ariaLabel }; if !specSame(vm.raisedTabId, raisedTabId) { vm.raisedTabId = raisedTabId }; if !specSame(vm.dotTabIds, dotTabIds) { vm.dotTabIds = dotTabIds } }
  }
}
