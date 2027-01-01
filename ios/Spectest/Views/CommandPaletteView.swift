import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class CommandPaletteViewModel {
  var commands: Any = [] as [Any]
  var maxResults: Any = 50
  var open: Any = false
  var placeholder: Any = "Type a command..."
  var query: Any = ""
  var highlightIndex: Any = 0
  var filtered: Any { (specNeq(query, "") ? specFilter(commands, { (c: Any) -> Bool in return specIncludes(specToLowerCase(specGet(c, "label")), specToLowerCase(query)) }) : commands) }
  var ranked: Any { specArr(specArr(filtered).enumerated().map { (_specI, _specEl) in ({ (c: Any, i: Any) -> Any in ["cmd": c as Any, "rank": (((specIsNil(specGet(c, "group"))) as? Bool ?? false || specEq(specGet(c, "group"), "")) ? -1 : specFindIndex(self.commands, { (d: Any) -> Bool in return specEq(specGet(d, "group"), specGet(c, "group")) })) as Any, "pos": i as Any] as [String: Any] })(_specEl, Double(_specI)) }).sorted { specDouble({ (a: Any, b: Any) -> Any in (specNeq(specGet(a, "rank"), specGet(b, "rank")) ? (specDouble(specGet(a, "rank")) - specDouble(specGet(b, "rank"))) : (specDouble(specGet(a, "pos")) - specDouble(specGet(b, "pos")))) }($0, $1)) < 0 } }
  var shown: Any { ((specGt(specLength(ranked), maxResults)) as? Bool ?? false ? specSlice(ranked, 0, maxResults) : ranked) }
  var rows: Any { specArr(shown).enumerated().map { (_specI, _specEl) in ({ (r: Any, i: Any) -> Any in ["cmd": specGet(r, "cmd") as Any, "header": ((specGte(specGet(r, "rank"), 0)) as? Bool ?? false && (specEq(i, 0) || specNeq(specGet(specGet(self.shown, (specDouble(i) - specDouble(1))), "rank"), specGet(r, "rank")))) as Any] as [String: Any] })(_specEl, Double(_specI)) } }
  var hasResults: Any { specGt(specLength(rows), 0) }
  func setQuery(_ v: Any) {
    query = v
    highlightIndex = 0
  }
  func onKey(_ e: Any) {
    if specEq(specGet(e, "key"), "ArrowDown") {
      specDomNoop()
      moveHighlight(1)
    } else {
      if specEq(specGet(e, "key"), "ArrowUp") {
        specDomNoop()
        moveHighlight(-1)
      } else {
        if specEq(specGet(e, "key"), "Enter") {
          specDomNoop()
          selectHighlighted()
        }
      }
    }
  }
  func moveHighlight(_ delta: Any) {
    var last: Any = (specDouble(specLength(rows)) - specDouble(1))
    var next: Any = specAdd(highlightIndex, delta)
    highlightIndex = (((specLt(next, 0)) as? Bool ?? false || (specLt(last, 0)) as? Bool ?? false) ? 0 : ((specGt(next, last)) as? Bool ?? false ? last : next))
  }
  func selectHighlighted() {
    if ((!((hasResults) as? Bool ?? false))) as? Bool ?? false {
      return
    }
    var i: Any = ((specGt(highlightIndex, (specDouble(specLength(rows)) - specDouble(1)))) as? Bool ?? false ? (specDouble(specLength(rows)) - specDouble(1)) : highlightIndex)
    selectItem(specGet(specGet(specGet(rows, i), "cmd"), "id"))
  }
  func selectItem(_ id: Any) {
    dispatch("select", [id] as [Any])
    query = ""
    highlightIndex = 0
  }
  func dismiss() {
    dispatch("close")
    query = ""
    highlightIndex = 0
  }
  func _specWatch_open() async {
    if (open) as? Bool ?? false {
      query = ""
      highlightIndex = 0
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

struct CommandPaletteView: View {
  @State private var vm = CommandPaletteViewModel()
  var commands: Any = [] as [Any]
  var maxResults: Any = 50
  var open: Any = false
  var placeholder: Any = "Type a command..."
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  init(commands: Any = [] as [Any], maxResults: Any = 50, open: Any = false, placeholder: Any = "Type a command...", onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil) { let _m = CommandPaletteViewModel(); _m.commands = commands; _m.maxResults = maxResults; _m.open = open; _m.placeholder = placeholder; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.commands = commands; self.maxResults = maxResults; self.open = open; self.placeholder = placeholder; self.onDispatch = onDispatch }
  private var _specParamKey: String { specChangeKey(commands) + "\u{1}" + specChangeKey(maxResults) + "\u{1}" + specChangeKey(open) + "\u{1}" + specChangeKey(placeholder) }
  @State private var _specWatchRan_open = false
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.commands = commands; vm.maxResults = maxResults; vm.open = open; vm.placeholder = placeholder }
    VStack(alignment: .leading, spacing: 0) {
      Color.clear.frame(width: 0, height: 0).sheet(isPresented: Binding(get: { (vm.open) as? Bool ?? false }, set: { shown in if !shown { vm.open = false; specSheetDismiss { vm.dismiss() } } })) {
        ScrollView(.vertical, showsIndicators: true) {
          VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
              VStack(alignment: .leading, spacing: 0) {
                SpecTextField(specString(vm.placeholder), text: Binding(get: { vm.query as? String ?? "" }, set: { newValue in vm.query = newValue; let v: Any = newValue; vm.setQuery(v) }))
                  .textFieldStyle(.roundedBorder)
                  .specAccessibilityLabel("Search")
              }
              .specColumnCap()
              .padding(.bottom, specBorderWidth(ThemeManager.shared.rawToken("borders-default")))
              .padding(specPx(ThemeManager.shared.rawToken("spacing-3")))
              .frame(maxWidth: .infinity, alignment: .leading)
              .background { Color.clear.specBorderSides(nil, top: nil, right: nil, bottom: ThemeManager.shared.rawToken("borders-default"), left: nil, radius: CGFloat(0)) }
              ScrollViewReader { _sp0 in
              SpecHugScroll(maxHeight: CGFloat(360)) {
              VStack(alignment: .leading, spacing: 0) {
                if (vm.hasResults) as? Bool ?? false {
                VStack(alignment: .leading, spacing: 0) {
                  ForEach(Array(specArr(vm.rows).enumerated()), id: \.offset) { idx, row in
                    if (specGet(row, "header")) as? Bool ?? false {
                    VStack(alignment: .leading, spacing: 0) {
                      Text(verbatim: ({ () -> String in
          if (specGet(row, "header")) as? Bool ?? false { return specString(specGet(specGet(row, "cmd"), "group")) }
          return specString("")
        })())
                        .tracking(0.06 * specPx(ThemeManager.shared.rawToken("type-label-sm-strong-fontSize")))
                        .font(.footnote)
                        .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-sm-strong-fontWeight")))
                        .foregroundStyle(ThemeManager.shared.color("text-tertiary"))
                    }
                    .padding(specPx(ThemeManager.shared.rawToken("spacing-2")))
                    .padding(.leading, specPx(ThemeManager.shared.rawToken("spacing-3")))
                    }
                    Button(action: { specClick { vm.selectItem(specGet(specGet(row, "cmd"), "id")) } }) {
                    HStack(alignment: .center, spacing: 0) {
                      VStack(alignment: .leading, spacing: specPx(ThemeManager.shared.rawToken("spacing-1"))) {
                        Text(verbatim: specString(specGet(specGet(row, "cmd"), "label")))
                          .font(.body)
                          .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-body-md-fontWeight")))
                          .fixedSize(horizontal: false, vertical: true)
                          .foregroundStyle(ThemeManager.shared.color("text-primary"))
                        if (!specIsNil(specGet(specGet(row, "cmd"), "description")) && specNeq(specGet(specGet(row, "cmd"), "description"), "")) {
                        VStack(alignment: .leading, spacing: 0) {
                          Text(verbatim: specString(specGet(specGet(row, "cmd"), "description")))
                            .font(.caption2)
                            .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-caption-fontWeight")))
                            .fixedSize(horizontal: false, vertical: true)
                            .foregroundStyle(ThemeManager.shared.color("text-tertiary"))
                        }

                        }
                      }
                      .specColumnCap(inRow: true)
                      Spacer(minLength: 0)
                      if (!specIsNil(specGet(specGet(row, "cmd"), "shortcut")) && specNeq(specGet(specGet(row, "cmd"), "shortcut"), "")) {
                      VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: specString(specGet(specGet(row, "cmd"), "shortcut")))
                          .font(.caption2)
                          .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-caption-fontWeight")))
                          .fixedSize(horizontal: false, vertical: true)
                          .foregroundStyle(ThemeManager.shared.color("text-secondary"))
                      }
                      .specColumnCap(inRow: true)
                      .padding(specBorderWidth(ThemeManager.shared.rawToken("borders-default")))
                      .padding(specPx(ThemeManager.shared.rawToken("spacing-1")))
                      .background(ThemeManager.shared.color("surface-raised"), in: RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-sm"))))
                      .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-sm"))))
                      .specBorderAll(ThemeManager.shared.rawToken("borders-default"), radius: specPx(ThemeManager.shared.rawToken("radius-sm")))
                      }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(specPx(ThemeManager.shared.rawToken("spacing-3")))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .background((specEq(idx, vm.highlightIndex) ? ThemeManager.shared.color("surface-hover") : Color.clear))
                    .hoverEffect(.highlight)
                    .specScrollTo(specEq(idx, vm.highlightIndex), id: "_st0-\(idx)", proxy: _sp0)
                      .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                  }
                }
                .specColumnCap()
                }
                if (specEq(vm.hasResults, false) && specNeq(vm.query, "")) {
                HStack(alignment: .center, spacing: 0) {
                  Spacer(minLength: 0)
                  Text(verbatim: specString("No matching commands"))
                    .font(.body)
                    .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-body-md-fontWeight")))
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(ThemeManager.shared.color("text-tertiary"))
                  Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity)
                .padding(specPx(ThemeManager.shared.rawToken("spacing-4")))
                }
              }
              }
              .specFormFieldScroll()
              }

            }
            .specColumnCap()
            .padding(specBorderWidth(ThemeManager.shared.rawToken("borders-default")))
            .frame(width: CGFloat(560), alignment: .leading)
            .frame(maxWidth: CGFloat(UIScreen.main.bounds.width * 0.9), alignment: .leading)
            .frame(maxHeight: CGFloat(480), alignment: .top)
            .background(ThemeManager.shared.color("surface"), in: RoundedRectangle(cornerRadius: ThemeManager.shared.radius("lg")))
            .clipShape(RoundedRectangle(cornerRadius: ThemeManager.shared.radius("lg")))
            .specBorderAll(ThemeManager.shared.rawToken("borders-default"), radius: ThemeManager.shared.radius("lg"))
            .specBoxShadow(ThemeManager.shared.rawToken("elevation-floating"), radius: ThemeManager.shared.radius("lg"))
          }
          .specPaneContent()
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        .specFormFieldScroll()
        .background(ThemeManager.shared.color("background").ignoresSafeArea())
        .specAnchoredPanelHost(root: true)
      }
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.commands = commands
      vm.maxResults = maxResults
      vm.open = open
      vm.placeholder = placeholder
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .onChange(of: specChangeKey(open)) { _, _ in vm.open = open; Task { @MainActor in await vm._specWatch_open() } }
    .task { if !_specWatchRan_open { _specWatchRan_open = true; if !specSame(open, false) { await vm._specWatch_open() } } }
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.commands, commands) { vm.commands = commands }; if !specSame(vm.open, open) { vm.open = open }; if !specSame(vm.placeholder, placeholder) { vm.placeholder = placeholder }; if !specSame(vm.maxResults, maxResults) { vm.maxResults = maxResults } }
  }
}
