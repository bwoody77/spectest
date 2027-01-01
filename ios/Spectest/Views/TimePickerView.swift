import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class TimePickerViewModel {
  var anchor: Any = ""
  var ariaLabel: Any = ""
  var boxWidth: Any = ""
  var dayEnd: Any = 21
  var dayStart: Any = 7
  var disabled: Any = false
  var error: Any = false
  var errorMessage: Any = ""
  var format: Any = "24"
  var label: Any = ""
  var maxWidth: Any = "170px"
  var minuteStep: Any = 1
  var options: Any = [] as [Any]
  var picks: Any = ""
  var placeholder: Any = "--:--"
  var presets: Any = [] as [Any]
  var relativeTo: Any = ""
  var size: Any = "md"
  var tone: Any = "default"
  var touch: Any = false
  var touchDevice: Any = false
  var tzOffset: Any = ""
  var value: Any = ""
  var _liveSets: [String: Int] = [:]
  var cur: Any = ""
  var draft: Any = ""
  var _live_editing: Any = false
  var editing: Any { get { _live_editing } set { if specLiveTurned(_live_editing, newValue) { _liveSets["editing", default: 0] += 1 }; _live_editing = newValue } }
  var open: Any = false
  var at: Any = -1
  var moved: Any = false
  var _live_leftBad: Any = ""
  var leftBad: Any { get { _live_leftBad } set { if specLiveTurned(_live_leftBad, newValue) { _liveSets["leftBad", default: 0] += 1 }; _live_leftBad = newValue } }
  var kept: Any = ""
  var pickRows: Any = [] as [Any]
  var twelve: Any { specEq(format, "12") }
  var amWord: Any { "AM" }
  var pmWord: Any { "PM" }
  var nowWord: Any { "Now" }
  var typedTrim: Any { specTrim(draft) }
  var typing: Any { ((editing) as? Bool ?? false && specNeq(typedTrim, "")) }
  var restText: Any { (specNeq(leftBad, "") ? leftBad : (specNeq(cur, "") ? _tpShown(cur, twelve) : ((specGet(_tpParse(specCoalesce(value, "")), "ok")) as? Bool ?? false ? "" : specCoalesce(value, "")))) }
  var shownText: Any { ((editing) as? Bool ?? false ? draft : restText) }
  var shownPlaceholder: Any { _tpPlaceholder(placeholder, twelve) }
  var step: Any { ((specGte(minuteStep, 15)) as? Bool ?? false ? minuteStep : 30) }
  var optionList: Any { ((specIsList(options)) as? Bool ?? false ? options : [] as [Any]) }
  var hasOptions: Any { specGt(specLength(optionList), 0) }
  var pickMode: Any { (specNeq(picks, "") ? picks : "day") }
  var timedRows: Any { ((hasOptions) as? Bool ?? false ? optionList : (specEq(pickMode, "day") ? pickRows : [] as [Any])) }
  var openValue: Any { _tpOpenValue(cur, anchor, relativeTo, dayStart, step) }
  var openIndex: Any { ((specGt(specLength(timedRows), 0)) as? Bool ?? false ? _tpRowAt(timedRows, openValue) : -1) }
  var readings: Any { ((typing) as? Bool ?? false ? _tpReadings(draft, twelve, relativeTo, dayStart, dayEnd, tzOffset, amWord, pmWord) : [] as [Any]) }
  var restRows: Any { ((hasOptions) as? Bool ?? false ? optionList : pickRows) }
  var listRows: Any { ((typing) as? Bool ?? false ? readings : restRows) }
  var showList: Any { (((open) as? Bool ?? false && ((!((disabled) as? Bool ?? false))) as? Bool ?? false) && (specGt(specLength(listRows), 0)) as? Bool ?? false) }
  var enterShows: Any { (((!((touchDevice) as? Bool ?? false))) as? Bool ?? false && ((typing) as? Bool ?? false || (moved) as? Bool ?? false)) }
  var fits: Any { _tpReadingFits(maxWidth, boxWidth) }
  var topLabel: Any { ((specGt(specLength(readings), 0)) as? Bool ?? false ? specGet((readings as? [Any])?[0], "label") : "") }
  var reading: Any { ((((((typing) as? Bool ?? false && (fits) as? Bool ?? false) && specEq(at, 0)) && specNeq(topLabel, "")) && specNeq(specToLowerCase(topLabel), specToLowerCase(typedTrim))) ? topLabel : "") }
  var ownBad: Any { ((specNeq(leftBad, "") && ((!((editing) as? Bool ?? false))) as? Bool ?? false) && ((!((error) as? Bool ?? false))) as? Bool ?? false) }
  var badWords: Any { ((twelve) as? Bool ?? false ? ((touchDevice) as? Bool ?? false ? "Not a time. Try 215 or 2:15 PM." : "Not a time. Try 530p or 5:30 PM.") : "Not a time. Try 1730 or 17:30.") }
  var showError: Any { ((error) as? Bool ?? false || (ownBad) as? Bool ?? false) }
  var errorWords: Any { ((error) as? Bool ?? false ? errorMessage : ((ownBad) as? Bool ?? false ? badWords : "")) }
  var boxName: Any { (specNeq(ariaLabel, "") ? ariaLabel : (specNeq(label, "") ? label : "Time")) }
  var caretIcon: Any { ((((!((touchDevice) as? Bool ?? false))) as? Bool ?? false && ((!((disabled) as? Bool ?? false))) as? Bool ?? false) ? "chevron-down" : "") }
  var panelW: Any { ((fits) as? Bool ?? false ? "" : "128px") }
  var rowMinH: Any { ((touchDevice) as? Bool ?? false ? "44px" : "36px") }
  var boxW: Any { (specNeq(boxWidth, "") ? boxWidth : "auto") }
  var boxMinW: Any { (specNeq(boxWidth, "") ? boxWidth : "92px") }
  var presetList: Any { ((specIsList(presets)) as? Bool ?? false ? presets : [] as [Any]) }
  var hasPresets: Any { specGt(specLength(presetList), 0) }
  func enter() {
    if (disabled) as? Bool ?? false {
      return
    }
    kept = specCoalesce(value, "")
    editing = false
    moved = false
    pickRows = _tpQuickPicks(pickMode, _tpNow(tzOffset), relativeTo, twelve, step, amWord, pmWord, nowWord)
    open = true
    at = openIndex
    if specNeq(shownText, "") {
      specSelectFocusedText(nil)
    }
  }
  func relightOpenRow() {
    if ((((open) as? Bool ?? false && ((!((moved) as? Bool ?? false))) as? Bool ?? false) && ((!((editing) as? Bool ?? false))) as? Bool ?? false) && (specGte(openIndex, 0)) as? Bool ?? false) {
      at = -1
      at = openIndex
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
    at = (specNeq(specTrim(draft), "") ? 0 : openIndex)
    dispatch("input", [draft] as [Any])
  }
  func close() {
    editing = false
    draft = ""
    open = false
    at = -1
    moved = false
  }
  func setTime(_ hhmm: Any, _ raw: Any, _ inferred: Any) {
    close()
    leftBad = ""
    var out: Any = (specEq(hhmm, "") ? "" : _tpEmitted(hhmm, twelve))
    var was: Any = cur
    cur = hhmm
    if (specNeq(hhmm, was) || specNeq(out, value)) {
      dispatch("change", [out] as [Any])
    }
    dispatch("commit", [["value": hhmm as Any, "display": _tpShown(hhmm, twelve) as Any, "raw": raw as Any, "valid": true as Any, "inferred": inferred as Any] as [String: Any]] as [Any])
  }
  func takeRest(_ row: Any) {
    if (hasOptions) as? Bool ?? false {
      var r: Any = _tpResolve(specGet(row, "value"), twelve, relativeTo, dayStart, dayEnd, tzOffset)
      if (specGet(r, "ok")) as? Bool ?? false {
        setTime(specGet(r, "value"), specGet(row, "value"), false)
      }
      return
    }
    setTime(specGet(row, "value"), specGet(row, "value"), false)
  }
  func take() {
    if (typing) as? Bool ?? false {
      var r: Any = _tpResolve(draft, twelve, relativeTo, dayStart, dayEnd, tzOffset)
      if ((specGte(at, 0)) as? Bool ?? false && (specLt(at, specLength(readings))) as? Bool ?? false) {
        var row: Any = specGet(readings, at)
        var same: Any = ((specGet(r, "ok")) as? Bool ?? false && specEq(specGet(r, "value"), specGet(row, "value")))
        setTime(specGet(row, "value"), ((same) as? Bool ?? false ? draft : _tpShown(specGet(row, "value"), twelve)), ((same) as? Bool ?? false && (specGet(r, "inferred")) as? Bool ?? false))
        return
      }
      if (specGet(r, "ok")) as? Bool ?? false {
        setTime(specGet(r, "value"), draft, specGet(r, "inferred"))
        return
      }
      var bad: Any = draft
      close()
      leftBad = ""
      leftBad = bad
      dispatch("commit", [["value": "" as Any, "display": "" as Any, "raw": bad as Any, "valid": false as Any, "inferred": false as Any] as [String: Any]] as [Any])
      return
    }
    if (editing) as? Bool ?? false {
      if specNeq(cur, "") {
        setTime("", "", false)
        return
      }
      close()
      dispatch("commit", [["value": "" as Any, "display": "" as Any, "raw": "" as Any, "valid": true as Any, "inferred": false as Any] as [String: Any]] as [Any])
      return
    }
    if (((moved) as? Bool ?? false && (specGte(at, 0)) as? Bool ?? false) && (specLt(at, specLength(restRows))) as? Bool ?? false) {
      takeRest(specGet(restRows, at))
      return
    }
    var text: Any = shownText
    close()
    var q: Any = _tpResolve(text, twelve, relativeTo, dayStart, dayEnd, tzOffset)
    dispatch("commit", [["value": ((specGet(q, "ok")) as? Bool ?? false ? specGet(q, "value") : "") as Any, "display": ((specGet(q, "ok")) as? Bool ?? false ? _tpShown(specGet(q, "value"), twelve) : "") as Any, "raw": text as Any, "valid": (specEq(specTrim(text), "") || (specGet(q, "ok")) as? Bool ?? false) as Any, "inferred": ((specGet(q, "ok")) as? Bool ?? false && (specGet(q, "inferred")) as? Bool ?? false) as Any] as [String: Any]] as [Any])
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
  func cancel() {
    var typed: Any = ((editing) as? Bool ?? false && specNeq(draft, kept))
    close()
    leftBad = ""
    if (typed) as? Bool ?? false {
      dispatch("input", [kept] as [Any])
    }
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
        cancel()
      } else {
        open = false
        at = -1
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
  func pickPreset(_ p: Any) {
    var q: Any = _tpParse(specCoalesce(specGet(p, "value"), ""))
    if (specGet(q, "ok")) as? Bool ?? false {
      setTime(_tpHhmm(specGet(q, "h"), specGet(q, "m")), specGet(p, "value"), false)
    }
  }
  func _specWatch_value() async {
    if ((!((editing) as? Bool ?? false))) as? Bool ?? false {
      var p: Any = _tpParse(specCoalesce(value, ""))
      cur = ((specGet(p, "ok")) as? Bool ?? false ? _tpHhmm(specGet(p, "h"), specGet(p, "m")) : "")
      leftBad = ""
    }
  }
  func _specWatch_restRows() async {
    relightOpenRow()
  }
  func _specWatch_openIndex() async {
    relightOpenRow()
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
  @Environment(\.specLiveSets) private var specLiveSets
  var anchor: Any = ""
  var ariaLabel: Any = ""
  var boxWidth: Any = ""
  var dayEnd: Any = 21
  var dayStart: Any = 7
  var disabled: Any = false
  var error: Any = false
  var errorMessage: Any = ""
  var format: Any = "24"
  var label: Any = ""
  var maxWidth: Any = "170px"
  var minuteStep: Any = 1
  var options: Any = [] as [Any]
  var picks: Any = ""
  var placeholder: Any = "--:--"
  var presets: Any = [] as [Any]
  var relativeTo: Any = ""
  var size: Any = "md"
  var tone: Any = "default"
  var touch: Any = false
  var touchDevice: Any = false
  var tzOffset: Any = ""
  var value: Any = ""
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  init(anchor: Any = "", ariaLabel: Any = "", boxWidth: Any = "", dayEnd: Any = 21, dayStart: Any = 7, disabled: Any = false, error: Any = false, errorMessage: Any = "", format: Any = "24", label: Any = "", maxWidth: Any = "170px", minuteStep: Any = 1, options: Any = [] as [Any], picks: Any = "", placeholder: Any = "--:--", presets: Any = [] as [Any], relativeTo: Any = "", size: Any = "md", tone: Any = "default", touch: Any = false, touchDevice: Any = false, tzOffset: Any = "", value: Any = "", onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil) { let _m = TimePickerViewModel(); _m.anchor = anchor; _m.ariaLabel = ariaLabel; _m.boxWidth = boxWidth; _m.dayEnd = dayEnd; _m.dayStart = dayStart; _m.disabled = disabled; _m.error = error; _m.errorMessage = errorMessage; _m.format = format; _m.label = label; _m.maxWidth = maxWidth; _m.minuteStep = minuteStep; _m.options = options; _m.picks = picks; _m.placeholder = placeholder; _m.presets = presets; _m.relativeTo = relativeTo; _m.size = size; _m.tone = tone; _m.touch = touch; _m.touchDevice = touchDevice; _m.tzOffset = tzOffset; _m.value = value; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.anchor = anchor; self.ariaLabel = ariaLabel; self.boxWidth = boxWidth; self.dayEnd = dayEnd; self.dayStart = dayStart; self.disabled = disabled; self.error = error; self.errorMessage = errorMessage; self.format = format; self.label = label; self.maxWidth = maxWidth; self.minuteStep = minuteStep; self.options = options; self.picks = picks; self.placeholder = placeholder; self.presets = presets; self.relativeTo = relativeTo; self.size = size; self.tone = tone; self.touch = touch; self.touchDevice = touchDevice; self.tzOffset = tzOffset; self.value = value; self.onDispatch = onDispatch }
  private var _specParamKey: String { specChangeKey(anchor) + "\u{1}" + specChangeKey(ariaLabel) + "\u{1}" + specChangeKey(boxWidth) + "\u{1}" + specChangeKey(dayEnd) + "\u{1}" + specChangeKey(dayStart) + "\u{1}" + specChangeKey(disabled) + "\u{1}" + specChangeKey(error) + "\u{1}" + specChangeKey(errorMessage) + "\u{1}" + specChangeKey(format) + "\u{1}" + specChangeKey(label) + "\u{1}" + specChangeKey(maxWidth) + "\u{1}" + specChangeKey(minuteStep) + "\u{1}" + specChangeKey(options) + "\u{1}" + specChangeKey(picks) + "\u{1}" + specChangeKey(placeholder) + "\u{1}" + specChangeKey(presets) + "\u{1}" + specChangeKey(relativeTo) + "\u{1}" + specChangeKey(size) + "\u{1}" + specChangeKey(tone) + "\u{1}" + specChangeKey(touch) + "\u{1}" + specChangeKey(touchDevice) + "\u{1}" + specChangeKey(tzOffset) + "\u{1}" + specChangeKey(value) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.anchor = anchor; vm.ariaLabel = ariaLabel; vm.boxWidth = boxWidth; vm.dayEnd = dayEnd; vm.dayStart = dayStart; vm.disabled = disabled; vm.error = error; vm.errorMessage = errorMessage; vm.format = format; vm.label = label; vm.maxWidth = maxWidth; vm.minuteStep = minuteStep; vm.options = options; vm.picks = picks; vm.placeholder = placeholder; vm.presets = presets; vm.relativeTo = relativeTo; vm.size = size; vm.tone = tone; vm.touch = touch; vm.touchDevice = touchDevice; vm.tzOffset = tzOffset; vm.value = value }
    VStack(alignment: .leading, spacing: 0) {
      VStack(alignment: .leading, spacing: CGFloat(6)) {
        VStack(alignment: .leading, spacing: 0) {
          VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
              Text(specString(vm.label)).font(.subheadline).foregroundStyle(.secondary).accessibilityHidden(specLabelNamesField(vm.boxName, vm.label))
              VStack(alignment: .leading, spacing: 4) {
              SpecTextField(specString(vm.shownPlaceholder), text: Binding(get: { specString(vm.shownText) }, set: { newValue in let v: Any = newValue; vm.handleType(v) }), onBlur: { vm.take() })
              .keyboardType(.numberPad)
              .specAccessibilityLabel(specFieldName(vm.boxName, vm.label))
              .specFieldAdornments(suffix: vm.reading, trailingIcon: vm.caretIcon)
              .overlay(RoundedRectangle(cornerRadius: 6).stroke(specTruthy(vm.showError) ? ThemeManager.shared.color("destructive") : Color.clear, lineWidth: 1.5))
              .disabled(specTruthy(vm.disabled))
              if specTruthy(vm.showError) && specString(vm.errorWords) != "" {
                Text(specString(vm.errorWords)).font(.footnote).foregroundStyle(ThemeManager.shared.color("destructive")).fixedSize(horizontal: false, vertical: true)
                  .specLiveRegion([specString(vm.errorWords)], assertive: true, sets: specLiveCount(vm._liveSets, ["editing", "leftBad"]) + specLiveCount(specLiveSets, ["TimePicker.error", "TimePicker.errorMessage", "TimePicker.format", "TimePicker.touchDevice"]))
              }
            }
            }
          }
          .specFrameWidth(vm.boxW, alignment: .leading)
          .frame(minWidth: specPx(vm.boxMinW), alignment: .leading)
          .specFullBasis(specString(vm.boxW) == "100%")
          .specAnchoredPanel(placement: "bottom", matchWidth: false) {
            if (vm.showList) as? Bool ?? false {
              _specArm0
            }
          }
        }
        .specPercentHost()
        .specColumnCap()
        if (vm.hasPresets) as? Bool ?? false {
        SpecFlowLayout(spacing: CGFloat(6)) {
          ForEach(specKeyed(specArr(vm.presetList), { p in specGet(p, "value") }), id: \.key) { _e1 in
            let p = _e1.element
            Button(action: { specClick { Task { @MainActor in await vm.pickPreset(p) } } }) {
              Text(specString(specGet(p, "label")))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .font(.footnote.weight(.medium))
                .foregroundStyle(ThemeManager.shared.color("text-secondary"))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
            }
            .disabled(vm.disabled as? Bool ?? false)
            .opacity((vm.disabled as? Bool ?? false) ? 0.5 : 1)
          }
        }

        }
      }
      .specColumnCap()
      .frame(maxWidth: specMaxPx(vm.maxWidth), alignment: .leading)
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.anchor = anchor
      vm.ariaLabel = ariaLabel
      vm.boxWidth = boxWidth
      vm.dayEnd = dayEnd
      vm.dayStart = dayStart
      vm.disabled = disabled
      vm.error = error
      vm.errorMessage = errorMessage
      vm.format = format
      vm.label = label
      vm.maxWidth = maxWidth
      vm.minuteStep = minuteStep
      vm.options = options
      vm.picks = picks
      vm.placeholder = placeholder
      vm.presets = presets
      vm.relativeTo = relativeTo
      vm.size = size
      vm.tone = tone
      vm.touch = touch
      vm.touchDevice = touchDevice
      vm.tzOffset = tzOffset
      vm.value = value
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .specAnchoredPanelHost()
    .onChange(of: specChangeKey(value)) { _, _ in vm.value = value; Task { @MainActor in await vm._specWatch_value() } }
    .task { await vm._specWatch_value() }
    .onChange(of: specChangeKey(vm.restRows)) { _, _ in Task { @MainActor in await vm._specWatch_restRows() } }
    .onChange(of: specChangeKey(vm.openIndex)) { _, _ in Task { @MainActor in await vm._specWatch_openIndex() } }
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.value, value) { vm.value = value }; if !specSame(vm.format, format) { vm.format = format }; if !specSame(vm.minuteStep, minuteStep) { vm.minuteStep = minuteStep }; if !specSame(vm.label, label) { vm.label = label }; if !specSame(vm.disabled, disabled) { vm.disabled = disabled }; if !specSame(vm.placeholder, placeholder) { vm.placeholder = placeholder }; if !specSame(vm.ariaLabel, ariaLabel) { vm.ariaLabel = ariaLabel }; if !specSame(vm.error, error) { vm.error = error }; if !specSame(vm.errorMessage, errorMessage) { vm.errorMessage = errorMessage }; if !specSame(vm.tone, tone) { vm.tone = tone }; if !specSame(vm.size, size) { vm.size = size }; if !specSame(vm.touch, touch) { vm.touch = touch }; if !specSame(vm.touchDevice, touchDevice) { vm.touchDevice = touchDevice }; if !specSame(vm.maxWidth, maxWidth) { vm.maxWidth = maxWidth }; if !specSame(vm.boxWidth, boxWidth) { vm.boxWidth = boxWidth }; if !specSame(vm.options, options) { vm.options = options }; if !specSame(vm.picks, picks) { vm.picks = picks }; if !specSame(vm.anchor, anchor) { vm.anchor = anchor }; if !specSame(vm.relativeTo, relativeTo) { vm.relativeTo = relativeTo }; if !specSame(vm.dayStart, dayStart) { vm.dayStart = dayStart }; if !specSame(vm.dayEnd, dayEnd) { vm.dayEnd = dayEnd }; if !specSame(vm.tzOffset, tzOffset) { vm.tzOffset = tzOffset }; if !specSame(vm.presets, presets) { vm.presets = presets } }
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
                  if (specEq(idx, vm.at) && (vm.enterShows) as? Bool ?? false) {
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
                .frame(minHeight: specPx(vm.rowMinH), alignment: .center)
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
            .specFrameWidth(vm.panelW, alignment: .leading)
            .background(ThemeManager.shared.color("select-bg"), in: RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("select-radius"))))
            .specBorderAll(specAdd(specAdd(ThemeManager.shared.rawToken("input-borderWidth"), " solid "), ThemeManager.shared.rawToken("border")), radius: specPx(ThemeManager.shared.rawToken("select-radius")))
            .specBoxShadow("0 8px 24px rgba(14,22,38,0.14)", radius: specPx(ThemeManager.shared.rawToken("select-radius")))
            .accessibilityElement(children: .contain)
            .specAriaLabel("Suggested times")
            .specFullBasis(specString(vm.panelW) == "100%")
    })
  }
}
