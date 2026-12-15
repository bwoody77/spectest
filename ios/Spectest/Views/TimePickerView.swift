import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class TimePickerViewModel {
  var disabled: Any = false
  var format: Any = "24"
  var label: Any = ""
  var minuteStep: Any = 1
  var value: Any = ""
  var cur: Any = ""
  var draft: Any = ""
  var editing: Any = false
  var open: Any = false
  var at: Any = -1
  var moved: Any = false
  var leftBad: Any = ""
  var twelve: Any { specEq(format, "12") }
  var amWord: Any { "AM" }
  var pmWord: Any { "PM" }
  var typedTrim: Any { specTrim(draft) }
  var typing: Any { ((editing) as? Bool ?? false && specNeq(typedTrim, "")) }
  var shownText: Any { ((editing) as? Bool ?? false ? draft : (specNeq(leftBad, "") ? leftBad : _tpShown(cur, twelve))) }
  var step: Any { ((specGte(minuteStep, 15)) as? Bool ?? false ? minuteStep : 30) }
  var dayRows: Any { _tpDayRows(step, twelve, amWord, pmWord) }
  var readings: Any { ((typing) as? Bool ?? false ? _tpReadings(draft, twelve, amWord, pmWord) : [] as [Any]) }
  var listRows: Any { ((typing) as? Bool ?? false ? readings : dayRows) }
  var showList: Any { (((open) as? Bool ?? false && ((!((disabled) as? Bool ?? false))) as? Bool ?? false) && (specGt(specLength(listRows), 0)) as? Bool ?? false) }
  var topLabel: Any { ((specGt(specLength(readings), 0)) as? Bool ?? false ? specGet((readings as? [Any])?[0], "label") : "") }
  var reading: Any { (((((typing) as? Bool ?? false && specEq(at, 0)) && specNeq(topLabel, "")) && specNeq(specToLowerCase(topLabel), specToLowerCase(typedTrim))) ? topLabel : "") }
  var showBad: Any { (specNeq(leftBad, "") && ((!((editing) as? Bool ?? false))) as? Bool ?? false) }
  var badWords: Any { ((twelve) as? Bool ?? false ? "Not a time. Try 530p or 5:30 PM." : "Not a time. Try 1730 or 17:30.") }
  var boxName: Any { (specNeq(label, "") ? label : "Time") }
  var caretIcon: Any { ((disabled) as? Bool ?? false ? "" : "chevron-down") }
  func enter() {
    if (disabled) as? Bool ?? false {
      return
    }
    editing = false
    moved = false
    open = true
    at = _tpOpenIndex(cur, step)
    if specNeq(shownText, "") {
      specSelectFocusedText(nil)
    }
  }
  func handleType(_ v: Any) {
    if (disabled) as? Bool ?? false {
      return
    }
    editing = true
    leftBad = ""
    moved = false
    open = true
    draft = _tpMask(v)
    at = (specNeq(specTrim(draft), "") ? 0 : _tpOpenIndex(cur, step))
  }
  func close() {
    editing = false
    draft = ""
    open = false
    at = -1
    moved = false
  }
  func setTime(_ hhmm: Any) {
    close()
    leftBad = ""
    var out: Any = (specEq(hhmm, "") ? "" : _tpEmitted(hhmm, twelve))
    var was: Any = cur
    cur = hhmm
    if (specNeq(hhmm, was) || specNeq(out, value)) {
      dispatch("change", [out] as [Any])
    }
  }
  func take() {
    if (typing) as? Bool ?? false {
      if ((specGte(at, 0)) as? Bool ?? false && (specLt(at, specLength(readings))) as? Bool ?? false) {
        setTime(specGet(specGet(readings, at), "value"))
        return
      }
      var r: Any = _tpResolve(draft, twelve)
      if (specGet(r, "ok")) as? Bool ?? false {
        setTime(specGet(r, "value"))
        return
      }
      var bad: Any = draft
      close()
      leftBad = ""
      leftBad = bad
      return
    }
    if (editing) as? Bool ?? false {
      if specNeq(cur, "") {
        setTime("")
        return
      }
      close()
      return
    }
    if (((moved) as? Bool ?? false && (specGte(at, 0)) as? Bool ?? false) && (specLt(at, specLength(dayRows))) as? Bool ?? false) {
      setTime(specGet(specGet(dayRows, at), "value"))
      return
    }
    close()
  }
  func moveBy(_ d: Any) {
    var n: Any = specLength(listRows)
    if specEq(n, 0) {
      return
    }
    open = true
    moved = true
    if (specLt(at, 0)) as? Bool ?? false {
      at = ((specGt(d, 0)) as? Bool ?? false ? 0 : (specDouble(n) - specDouble(1)))
      return
    }
    var next: Any = specAdd(at, d)
    at = ((specLt(next, 0)) as? Bool ?? false ? 0 : ((specGt(next, (specDouble(n) - specDouble(1)))) as? Bool ?? false ? (specDouble(n) - specDouble(1)) : next))
  }
  func handleKey(_ e: Any) {
    if specEq(specGet(e, "key"), "ArrowDown") {
      specDomNoop()
      moveBy(1)
    }
    if specEq(specGet(e, "key"), "ArrowUp") {
      specDomNoop()
      moveBy(-1)
    }
    if specEq(specGet(e, "key"), "Enter") {
      if (((showList) as? Bool ?? false && (specGte(at, 0)) as? Bool ?? false) && ((typing) as? Bool ?? false || (moved) as? Bool ?? false)) {
        specDomNoop()
      }
      take()
    }
    if specEq(specGet(e, "key"), "Escape") {
      if ((showList) as? Bool ?? false || (editing) as? Bool ?? false) {
        specDomNoop()
        specDomNoop()
        close()
      }
    }
  }
  func pickRow(_ e: Any, _ idx: Any) {
    specDomNoop()
    at = idx
    moved = true
    take()
  }
  func holdFocus(_ e: Any) {
    specDomNoop()
  }
  func _specWatch_value() async {
    var p: Any = _tpParse(value)
    cur = ((specGet(p, "ok")) as? Bool ?? false ? _tpHhmm(specGet(p, "h"), specGet(p, "m")) : "")
    leftBad = ""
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

struct TimePickerView: View {
  @State private var vm = TimePickerViewModel()
  var disabled: Any = false
  var format: Any = "24"
  var label: Any = ""
  var minuteStep: Any = 1
  var value: Any = ""
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  init(disabled: Any = false, format: Any = "24", label: Any = "", minuteStep: Any = 1, value: Any = "", onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil) { let _m = TimePickerViewModel(); _m.disabled = disabled; _m.format = format; _m.label = label; _m.minuteStep = minuteStep; _m.value = value; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.disabled = disabled; self.format = format; self.label = label; self.minuteStep = minuteStep; self.value = value; self.onDispatch = onDispatch }
  private var _specParamKey: String { specChangeKey(disabled) + "\u{1}" + specChangeKey(format) + "\u{1}" + specChangeKey(label) + "\u{1}" + specChangeKey(minuteStep) + "\u{1}" + specChangeKey(value) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.disabled = disabled; vm.format = format; vm.label = label; vm.minuteStep = minuteStep; vm.value = value }
    VStack(alignment: .leading, spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        VStack(alignment: .leading, spacing: 0) {
          VStack(alignment: .leading, spacing: 4) {
            Text(specString(vm.label)).font(.subheadline).foregroundStyle(.secondary).accessibilityHidden(specLabelNamesField(vm.boxName, vm.label))
            VStack(alignment: .leading, spacing: 4) {
            SpecTextField(specString("--:--"), text: Binding(get: { specString(vm.shownText) }, set: { newValue in let v: Any = newValue; vm.handleType(v) }), onBlur: { vm.take() })
            .keyboardType(.numberPad)
            .specAccessibilityLabel(specFieldName(vm.boxName, vm.label))
            .specFieldAdornments(suffix: vm.reading, trailingIcon: vm.caretIcon)
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(specTruthy(vm.showBad) ? ThemeManager.shared.color("destructive") : Color.clear, lineWidth: 1.5))
            .disabled(specTruthy(vm.disabled))
            if specTruthy(vm.showBad) && specString(((vm.showBad) as? Bool ?? false ? vm.badWords : "")) != "" {
              Text(specString(((vm.showBad) as? Bool ?? false ? vm.badWords : ""))).font(.footnote).foregroundStyle(ThemeManager.shared.color("destructive")).fixedSize(horizontal: false, vertical: true)
            }
          }
          }
        }

        .specAnchoredPanel(placement: "bottom", matchWidth: true) {
          if (vm.showList) as? Bool ?? false {
            _specArm0
          }
        }
      }
      .frame(width: CGFloat(170), alignment: .leading)
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.disabled = disabled
      vm.format = format
      vm.label = label
      vm.minuteStep = minuteStep
      vm.value = value
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .specAnchoredPanelHost()
    .onChange(of: specChangeKey(value)) { _, _ in vm.value = value; Task { @MainActor in await vm._specWatch_value() } }
    .task { await vm._specWatch_value() }
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.value, value) { vm.value = value }; if !specSame(vm.format, format) { vm.format = format }; if !specSame(vm.minuteStep, minuteStep) { vm.minuteStep = minuteStep }; if !specSame(vm.label, label) { vm.label = label }; if !specSame(vm.disabled, disabled) { vm.disabled = disabled } }
  }

  private var _specArm0: AnyView {
    AnyView(Group {
          ScrollViewReader { _sp0 in
          SpecHugScroll(maxHeight: CGFloat(240)) {
          VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(specArr(vm.listRows).enumerated()), id: \.offset) { idx, r in
              HStack(alignment: .center, spacing: CGFloat(8)) {
                Text(verbatim: specString(specGet(r, "label")))
                  .font(({ () -> Font? in switch specString((specEq(idx, vm.at) ? "body-md-strong" : "body-md")) { case "display-lg": return Font.largeTitle.weight(.bold); case "display-md": return Font.largeTitle.weight(.bold); case "heading-xl": return Font.largeTitle.weight(.bold); case "heading-lg": return Font.largeTitle.weight(.bold); case "heading-md": return Font.title.weight(.semibold); case "heading-sm": return Font.title2.weight(.semibold); case "heading-xs": return Font.title3.weight(.semibold); case "body-lg": return Font.title3; case "body-md": return Font.body; case "body-sm": return Font.footnote; case "caption": return Font.caption2; case "label-lg": return Font.title3.weight(.medium); case "label-md": return Font.body.weight(.medium); case "label-sm": return Font.footnote.weight(.medium); case "label-xs": return Font.caption2.weight(.medium); case "button-sm": return Font.subheadline.weight(.medium); case "mono-lg": return Font.title3; case "mono-md": return Font.body; case "mono-sm": return Font.footnote; case "body-lg-strong": return Font.title3.weight(.semibold); case "body-md-strong": return Font.body.weight(.semibold); case "body-sm-strong": return Font.footnote.weight(.semibold); case "caption-strong": return Font.caption2.weight(.semibold); case "label-lg-strong": return Font.title3.weight(.semibold); case "label-md-strong": return Font.body.weight(.semibold); case "label-sm-strong": return Font.footnote.weight(.semibold); case "label-xs-strong": return Font.caption2.weight(.semibold); case "mono-lg-strong": return Font.title3.weight(.semibold); case "mono-md-strong": return Font.body.weight(.semibold); case "mono-sm-strong": return Font.footnote.weight(.semibold); default: return nil } })())
                  .lineLimit(1)
                  .fixedSize(horizontal: true, vertical: false)
                  .foregroundStyle((specEq(idx, vm.at) ? ThemeManager.shared.color("interactive") : ThemeManager.shared.color("text-primary")))
                Spacer(minLength: 0)
                if (specEq(idx, vm.at) && ((vm.typing) as? Bool ?? false || (vm.moved) as? Bool ?? false)) {
                VStack(alignment: .leading, spacing: 0) {
                  Text(verbatim: specString("↵"))
                    .font(.footnote)
                    .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-sm-fontWeight")))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
                    .foregroundStyle(ThemeManager.shared.color("text-tertiary"))
                }

                }
              }
              .frame(maxWidth: .infinity)
              .padding(.top, specBorderWidth(({ () -> Any in switch specString(specEq(specGet(r, "sep"), true)) {
case specString(true): return specAdd("1px solid ", ThemeManager.shared.rawToken("border"))
default: return "none"
} })()))
              .padding(.leading, CGFloat(11))
              .padding(.trailing, CGFloat(11))
              .frame(minHeight: CGFloat(36), alignment: .center)
              .frame(maxWidth: .infinity, alignment: .center)
              .background { Color.clear.specBorderSides(nil, top: ({ () -> Any in switch specString(specEq(specGet(r, "sep"), true)) {
case specString(true): return specAdd("1px solid ", ThemeManager.shared.rawToken("border"))
default: return "none"
} })(), right: nil, bottom: nil, left: nil, radius: CGFloat(0)) }
              .background(({ () -> Color in switch specString(specEq(idx, vm.at)) {
case specString(true): return ThemeManager.shared.color("select-optionHover")
default: return Color.clear
} })())
              .accessibilityAddTraits(specAriaChecked(specEq(idx, vm.at)) ? .isSelected : [])
              .hoverEffect(.highlight)
              .specScrollTo(specEq(idx, vm.at), id: "_st0-\(idx)", proxy: _sp0)
            }
          }
          }
          .specFormFieldScroll()
          }
          .padding(specBorderWidth(specAdd(specAdd(ThemeManager.shared.rawToken("input-borderWidth"), " solid "), ThemeManager.shared.rawToken("border"))))
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(ThemeManager.shared.color("select-bg"), in: RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("select-radius"))))
          .specBorderAll(specAdd(specAdd(ThemeManager.shared.rawToken("input-borderWidth"), " solid "), ThemeManager.shared.rawToken("border")), radius: specPx(ThemeManager.shared.rawToken("select-radius")))
          .specBoxShadow("0 8px 24px rgba(14,22,38,0.14)", radius: specPx(ThemeManager.shared.rawToken("select-radius")))
          .accessibilityElement(children: .contain)
          .specAriaLabel("Suggested times")
    })
  }
}
