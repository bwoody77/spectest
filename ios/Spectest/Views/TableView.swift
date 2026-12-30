import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class TableViewModel {
  var columns: Any? = nil
  var emphasisKey: Any = ""
  var header: Any = "caps"
  var rows: Any? = nil
  var striped: Any = false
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
  var _specSlots: [String: Any] = [:]
}

struct TableView: View {
  @State private var vm = TableViewModel()
  @Environment(\.specMountFills) private var specMountFills
  var columns: Any? = nil
  var emphasisKey: Any = ""
  var header: Any = "caps"
  var rows: Any? = nil
  var striped: Any = false
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  var specSlot_cell: AnyView? = nil
  init(columns: Any? = nil, emphasisKey: Any = "", header: Any = "caps", rows: Any? = nil, striped: Any = false, onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil, specSlot_cell: AnyView? = nil) { let _m = TableViewModel(); _m.columns = columns; _m.emphasisKey = emphasisKey; _m.header = header; _m.rows = rows; _m.striped = striped; _m.onDispatch = onDispatch; var _sl: [String: Any] = [:]; if let v = specSlot_cell { _sl["cell"] = v as Any }; _m._specSlots = _sl; self._vm = State(initialValue: _m); self.columns = columns; self.emphasisKey = emphasisKey; self.header = header; self.rows = rows; self.striped = striped; self.onDispatch = onDispatch; self.specSlot_cell = specSlot_cell }
  private var _specParamKey: String { specChangeKey(columns) + "\u{1}" + specChangeKey(emphasisKey) + "\u{1}" + specChangeKey(header) + "\u{1}" + specChangeKey(rows) + "\u{1}" + specChangeKey(striped) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.columns = columns; vm.emphasisKey = emphasisKey; vm.header = header; vm.rows = rows; vm.striped = striped }
    VStack(alignment: .leading, spacing: 0) {
      SpecHugScroll {
      VStack(alignment: .leading, spacing: 0) {
        HStack(alignment: .center, spacing: 0) {
          ForEach(Array(specArr(vm.columns).enumerated()), id: \.offset) { _idx, col in
            VStack(alignment: .leading, spacing: 0) {
              VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: specString(specGet(col, "header")))
                  .tracking(specTracking(({ () -> Any in switch specString(vm.header) {
case specString("plain"): return "normal"
default: return "0.05em"
} })(), fontSize: specPx(ThemeManager.shared.rawToken("type-label-sm-strong-fontSize"))))
                  .font(.footnote)
                  .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-sm-strong-fontWeight")))
                  .fixedSize(horizontal: false, vertical: true)
                  .foregroundStyle(ThemeManager.shared.color("text-secondary"))
                  .textCase(specTextCase(({ () -> Any in switch specString(vm.header) {
case specString("plain"): return "none"
default: return "uppercase"
} })()))
              }
              .padding(specPx(ThemeManager.shared.rawToken("spacing-3")))
            }
            .frame(minHeight: specPx(((specIsNil(specGet(col, "width"))) as? Bool ?? false ? "0" : "")), alignment: .top)
            .frame(minWidth: specPx(((specIsNil(specGet(col, "width"))) as? Bool ?? false ? "0" : "")), alignment: .leading)
            .specFrameWidth(specCoalesce(specGet(col, "width"), "auto"), alignment: .leading)
            .frame(minWidth: specPx(specCoalesce(specGet(col, "width"), "120px")), alignment: .leading)
            .frame(maxWidth: (Double(specString(((specIsNil(specGet(col, "width"))) as? Bool ?? false ? "1 1 0%" : "")).split(separator: " ").first ?? "") ?? 0) > 0 ? .infinity : nil, alignment: .leading)
            .specFlexGrow(css: specString(((specIsNil(specGet(col, "width"))) as? Bool ?? false ? "1 1 0%" : "")))
            .specFullBasis(specString(specCoalesce(specGet(col, "width"), "auto")) == "100%")
          }
        }
        .specPercentHost()
        .padding(.bottom, specBorderWidth(ThemeManager.shared.rawToken("borders-default")))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { Color.clear.specBorderSides(nil, top: nil, right: nil, bottom: ThemeManager.shared.rawToken("borders-default"), left: nil, radius: CGFloat(0)) }
        .background(ThemeManager.shared.color("surface-raised"))
        ForEach(Array(specArr(vm.rows).enumerated()), id: \.offset) { rowIndex, row in
          HStack(alignment: .center, spacing: 0) {
            ForEach(Array(specArr(vm.columns).enumerated()), id: \.offset) { _idx, col in
              VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                  (specSlot_cell ?? AnyView(EmptyView())).specRowItem()
                  Text(verbatim: specString(specGet(row, specGet(col, "key"))))
                    .font(({ () -> Font? in switch specString((specEq(specGet(row, vm.emphasisKey), true) ? "body-md-strong" : "body-md")) { case "display-lg": return Font.largeTitle.weight(.bold); case "display-md": return Font.largeTitle.weight(.bold); case "heading-xl": return Font.largeTitle.weight(.bold); case "heading-lg": return Font.largeTitle.weight(.bold); case "heading-md": return Font.title.weight(.semibold); case "heading-sm": return Font.title2.weight(.semibold); case "heading-xs": return Font.title3.weight(.semibold); case "body-lg": return Font.title3; case "body-md": return Font.body; case "body-sm": return Font.footnote; case "caption": return Font.caption2; case "label-lg": return Font.title3.weight(.medium); case "label-md": return Font.body.weight(.medium); case "label-sm": return Font.footnote.weight(.medium); case "label-xs": return Font.caption2.weight(.medium); case "button-sm": return Font.subheadline.weight(.medium); case "mono-lg": return Font.title3; case "mono-md": return Font.body; case "mono-sm": return Font.footnote; case "body-lg-strong": return Font.title3.weight(.semibold); case "body-md-strong": return Font.body.weight(.semibold); case "body-sm-strong": return Font.footnote.weight(.semibold); case "caption-strong": return Font.caption2.weight(.semibold); case "label-lg-strong": return Font.title3.weight(.semibold); case "label-md-strong": return Font.body.weight(.semibold); case "label-sm-strong": return Font.footnote.weight(.semibold); case "label-xs-strong": return Font.caption2.weight(.semibold); case "mono-lg-strong": return Font.title3.weight(.semibold); case "mono-md-strong": return Font.body.weight(.semibold); case "mono-sm-strong": return Font.footnote.weight(.semibold); default: return nil } })())
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(ThemeManager.shared.color("text-primary"))
                }
                .specColumnCap(inRow: true)
                .padding(specPx(ThemeManager.shared.rawToken("spacing-3")))
              }
              .frame(minHeight: specPx(((specIsNil(specGet(col, "width"))) as? Bool ?? false ? "0" : "")), alignment: .top)
              .frame(minWidth: specPx(((specIsNil(specGet(col, "width"))) as? Bool ?? false ? "0" : "")), alignment: .leading)
              .specFrameWidth(specCoalesce(specGet(col, "width"), "auto"), alignment: .leading)
              .frame(minWidth: specPx(specCoalesce(specGet(col, "width"), "120px")), alignment: .leading)
              .frame(maxWidth: (Double(specString(((specIsNil(specGet(col, "width"))) as? Bool ?? false ? "1 1 0%" : "")).split(separator: " ").first ?? "") ?? 0) > 0 ? .infinity : nil, alignment: .leading)
              .specFlexGrow(css: specString(((specIsNil(specGet(col, "width"))) as? Bool ?? false ? "1 1 0%" : "")))
              .specFullBasis(specString(specCoalesce(specGet(col, "width"), "auto")) == "100%")
            }
          }
          .specPercentHost()
          .padding(.bottom, specBorderWidth(ThemeManager.shared.rawToken("borders-default")))
          .frame(maxWidth: .infinity, alignment: .leading)
          .background { Color.clear.specBorderSides(nil, top: nil, right: nil, bottom: ThemeManager.shared.rawToken("borders-default"), left: nil, radius: CGFloat(0)) }
          .background(({ () -> Color in switch specString(vm.striped) {
case specString(true): return ({ () -> Color in switch specString((specDouble(rowIndex) .truncatingRemainder(dividingBy: specDouble(2)))) {
case specString(0): return Color.clear
default: return ThemeManager.shared.color("surface-hover")
} })()
default: return Color.clear
} })())
          .hoverEffect(.highlight)
        }
      }
      }
      .specFormFieldScroll()
      .padding(specBorderWidth(ThemeManager.shared.rawToken("borders-default")))
      .frame(maxWidth: specMountFills ? .infinity : nil, alignment: .leading)
      .clipShape(RoundedRectangle(cornerRadius: ThemeManager.shared.radius("md")))
      .specBorderAll(ThemeManager.shared.rawToken("borders-default"), radius: ThemeManager.shared.radius("md"))
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.columns = columns
      vm.emphasisKey = emphasisKey
      vm.header = header
      vm.rows = rows
      vm.striped = striped
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.columns, columns) { vm.columns = columns }; if !specSame(vm.rows, rows) { vm.rows = rows }; if !specSame(vm.striped, striped) { vm.striped = striped }; if !specSame(vm.emphasisKey, emphasisKey) { vm.emphasisKey = emphasisKey }; if !specSame(vm.header, header) { vm.header = header } }
  }
}
