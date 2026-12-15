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
  var hours: Any = 12
  var minutes: Any = 0
  var ampm: Any = "AM"
  var displayHours: Any { (specEq(format, "12") ? (specEq((specDouble(hours) .truncatingRemainder(dividingBy: specDouble(12))), 0) ? 12 : (specDouble(hours) .truncatingRemainder(dividingBy: specDouble(12)))) : hours) }
  var formattedH: Any { ((specLt(displayHours, 10)) as? Bool ?? false ? "0\(specString(displayHours))" : "\(specString(displayHours))") }
  var formattedM: Any { ((specLt(minutes, 10)) as? Bool ?? false ? "0\(specString(minutes))" : "\(specString(minutes))") }
  var timeString: Any { (specEq(format, "12") ? "\(specString(formattedH)):\(specString(formattedM)) \(specString(ampm))" : "\(specString(formattedH)):\(specString(formattedM))") }
  func seedFromValue() {
    var p: Any = _tpParse(value)
    if (specGet(p, "ok")) as? Bool ?? false {
      minutes = specGet(p, "m")
      if specEq(format, "12") {
        hours = (specDouble(specGet(p, "h")) .truncatingRemainder(dividingBy: specDouble(12)))
        ampm = ((specGte(specGet(p, "h"), 12)) as? Bool ?? false ? "PM" : "AM")
      } else {
        hours = specGet(p, "h")
      }
    } else {
      minutes = 0
      hours = (specEq(format, "12") ? 0 : 12)
      ampm = "AM"
    }
  }
  func convertFormat() {
    if specEq(format, "12") {
      if (specGt(hours, 11)) as? Bool ?? false {
        ampm = "PM"
        hours = (specDouble(hours) - specDouble(12))
      } else {
        ampm = "AM"
      }
    } else {
      hours = (specEq(ampm, "PM") ? specAdd((specDouble(hours) .truncatingRemainder(dividingBy: specDouble(12))), 12) : (specDouble(hours) .truncatingRemainder(dividingBy: specDouble(12))))
    }
  }
  func incHour() {
    hours = (specEq(format, "24") ? (specDouble(specAdd(hours, 1)) .truncatingRemainder(dividingBy: specDouble(24))) : (specDouble(specAdd(hours, 1)) .truncatingRemainder(dividingBy: specDouble(12))))
    dispatch("change", [timeString] as [Any])
  }
  func decHour() {
    hours = (specEq(format, "24") ? (specDouble(specAdd(hours, 23)) .truncatingRemainder(dividingBy: specDouble(24))) : (specDouble(specAdd(hours, 11)) .truncatingRemainder(dividingBy: specDouble(12))))
    dispatch("change", [timeString] as [Any])
  }
  func incMinute() {
    minutes = (specDouble(specAdd(minutes, minuteStep)) .truncatingRemainder(dividingBy: specDouble(60)))
    dispatch("change", [timeString] as [Any])
  }
  func decMinute() {
    minutes = (specDouble(specAdd((specDouble(minutes) - specDouble(minuteStep)), 60)) .truncatingRemainder(dividingBy: specDouble(60)))
    dispatch("change", [timeString] as [Any])
  }
  func toggleAmPm() {
    ampm = (specEq(ampm, "AM") ? "PM" : "AM")
    dispatch("change", [timeString] as [Any])
  }
  func _specWatch_value() async {
    seedFromValue()
  }
  func _specWatch_format() async {
    if (specGet(_tpParse(value), "ok")) as? Bool ?? false {
      seedFromValue()
    } else {
      convertFormat()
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
  @State private var _specWatchRan_format = false
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.disabled = disabled; vm.format = format; vm.label = label; vm.minuteStep = minuteStep; vm.value = value }
    VStack(alignment: .leading, spacing: 0) {
      VStack(alignment: .leading, spacing: specPx(ThemeManager.shared.rawToken("spacing-2"))) {
        if specNeq(vm.label, "") {
        VStack(alignment: .leading, spacing: 0) {
          Text(verbatim: specString(vm.label))
            .font(.footnote)
            .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-sm-strong-fontWeight")))
            .foregroundStyle(ThemeManager.shared.color("text-secondary"))
        }

        }
        HStack(alignment: .center, spacing: specPx(ThemeManager.shared.rawToken("spacing-2"))) {
          VStack(alignment: .center, spacing: specPx(ThemeManager.shared.rawToken("spacing-1"))) {
            Text(verbatim: specString("Hr"))
              .font(.caption2)
              .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-caption-fontWeight")))
              .fixedSize(horizontal: false, vertical: true)
              .foregroundStyle(ThemeManager.shared.color("text-tertiary"))
            HStack(alignment: .center, spacing: specPx(ThemeManager.shared.rawToken("spacing-1"))) {
              Button(action: { specClick { if specEq(vm.disabled, false) {
  vm.decHour()
} } }) {
              VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: specString("▼"))
                  .font(.caption2)
                  .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-caption-fontWeight")))
                  .fixedSize(horizontal: false, vertical: true)
                  .foregroundStyle(ThemeManager.shared.color("text-secondary"))
              }
              .padding(specPx(ThemeManager.shared.rawToken("spacing-1")))
              .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-sm"))))
              .opacity(specPx(((vm.disabled) as? Bool ?? false ? 0.4 : 1)))
              .hoverEffect(.highlight)
                .contentShape(Rectangle())
              }
              .buttonStyle(.plain)
              HStack(alignment: .center, spacing: 0) {
                Text(verbatim: specString(vm.formattedH))
                  .font(.body)
                  .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-body-md-fontWeight")))
                  .fixedSize(horizontal: false, vertical: true)
                  .foregroundStyle(ThemeManager.shared.color("text-primary"))
              }
              .padding(specBorderWidth(ThemeManager.shared.rawToken("borders-default")))
              .padding(specPx(ThemeManager.shared.rawToken("spacing-2")))
              .frame(minWidth: CGFloat(40), alignment: .center)
              .background(ThemeManager.shared.color("surface-raised"), in: RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
              .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
              .specBorderAll(ThemeManager.shared.rawToken("borders-default"), radius: specPx(ThemeManager.shared.rawToken("radius-md")))
              Button(action: { specClick { if specEq(vm.disabled, false) {
  vm.incHour()
} } }) {
              VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: specString("▲"))
                  .font(.caption2)
                  .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-caption-fontWeight")))
                  .fixedSize(horizontal: false, vertical: true)
                  .foregroundStyle(ThemeManager.shared.color("text-secondary"))
              }
              .padding(specPx(ThemeManager.shared.rawToken("spacing-1")))
              .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-sm"))))
              .opacity(specPx(((vm.disabled) as? Bool ?? false ? 0.4 : 1)))
              .hoverEffect(.highlight)
                .contentShape(Rectangle())
              }
              .buttonStyle(.plain)
            }

          }

          Text(verbatim: specString(":"))
            .font(.title2)
            .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-heading-sm-fontWeight")))
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(ThemeManager.shared.color("text-primary"))
          VStack(alignment: .center, spacing: specPx(ThemeManager.shared.rawToken("spacing-1"))) {
            Text(verbatim: specString("Min"))
              .font(.caption2)
              .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-caption-fontWeight")))
              .fixedSize(horizontal: false, vertical: true)
              .foregroundStyle(ThemeManager.shared.color("text-tertiary"))
            HStack(alignment: .center, spacing: specPx(ThemeManager.shared.rawToken("spacing-1"))) {
              Button(action: { specClick { if specEq(vm.disabled, false) {
  vm.decMinute()
} } }) {
              VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: specString("▼"))
                  .font(.caption2)
                  .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-caption-fontWeight")))
                  .fixedSize(horizontal: false, vertical: true)
                  .foregroundStyle(ThemeManager.shared.color("text-secondary"))
              }
              .padding(specPx(ThemeManager.shared.rawToken("spacing-1")))
              .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-sm"))))
              .opacity(specPx(((vm.disabled) as? Bool ?? false ? 0.4 : 1)))
              .hoverEffect(.highlight)
                .contentShape(Rectangle())
              }
              .buttonStyle(.plain)
              HStack(alignment: .center, spacing: 0) {
                Text(verbatim: specString(vm.formattedM))
                  .font(.body)
                  .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-body-md-fontWeight")))
                  .fixedSize(horizontal: false, vertical: true)
                  .foregroundStyle(ThemeManager.shared.color("text-primary"))
              }
              .padding(specBorderWidth(ThemeManager.shared.rawToken("borders-default")))
              .padding(specPx(ThemeManager.shared.rawToken("spacing-2")))
              .frame(minWidth: CGFloat(40), alignment: .center)
              .background(ThemeManager.shared.color("surface-raised"), in: RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
              .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
              .specBorderAll(ThemeManager.shared.rawToken("borders-default"), radius: specPx(ThemeManager.shared.rawToken("radius-md")))
              Button(action: { specClick { if specEq(vm.disabled, false) {
  vm.incMinute()
} } }) {
              VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: specString("▲"))
                  .font(.caption2)
                  .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-caption-fontWeight")))
                  .fixedSize(horizontal: false, vertical: true)
                  .foregroundStyle(ThemeManager.shared.color("text-secondary"))
              }
              .padding(specPx(ThemeManager.shared.rawToken("spacing-1")))
              .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-sm"))))
              .opacity(specPx(((vm.disabled) as? Bool ?? false ? 0.4 : 1)))
              .hoverEffect(.highlight)
                .contentShape(Rectangle())
              }
              .buttonStyle(.plain)
            }

          }

          if specEq(vm.format, "12") {
          VStack(alignment: .center, spacing: specPx(ThemeManager.shared.rawToken("spacing-1"))) {
            Text(verbatim: specString(" "))
              .font(.caption2)
              .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-caption-fontWeight")))
              .fixedSize(horizontal: false, vertical: true)
              .foregroundStyle(Color.clear)
            Button(action: { specClick { if specEq(vm.disabled, false) {
  vm.toggleAmPm()
} } }) {
            HStack(alignment: .center, spacing: 0) {
              Spacer(minLength: 0)
              Text(verbatim: ({ () -> String in
          let _h0: String = specString(vm.ampm)
          let _h1: String = specString("AM")
          if _h0 == _h1 { return specString("AM") }
          return specString("PM")
        })())
                .font(.footnote)
                .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-sm-fontWeight")))
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(ThemeManager.shared.color("text-primary"))
              Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
            .padding(specBorderWidth(ThemeManager.shared.rawToken("borders-default")))
            .padding(specPx(ThemeManager.shared.rawToken("spacing-2")))
            .frame(minWidth: CGFloat(48), alignment: .center)
            .frame(minHeight: CGFloat(36), alignment: .center)
            .background(ThemeManager.shared.color("surface-raised"), in: RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
            .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
            .specBorderAll(ThemeManager.shared.rawToken("borders-default"), radius: specPx(ThemeManager.shared.rawToken("radius-md")))
            .opacity(specPx(((vm.disabled) as? Bool ?? false ? 0.4 : 1)))
            .hoverEffect(.highlight)
              .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
          }

          }
        }

      }
      .accessibilityElement(children: .contain)
      .accessibilityLabel(specString("Time picker"))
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
    .onChange(of: specChangeKey(value)) { _, _ in vm.value = value; Task { @MainActor in await vm._specWatch_value() } }
    .task { await vm._specWatch_value() }
    .onChange(of: specChangeKey(format)) { _, _ in vm.format = format; Task { @MainActor in await vm._specWatch_format() } }
    .task { if !_specWatchRan_format { _specWatchRan_format = true; if !specSame(format, "24") { await vm._specWatch_format() } } }
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.value, value) { vm.value = value }; if !specSame(vm.format, format) { vm.format = format }; if !specSame(vm.minuteStep, minuteStep) { vm.minuteStep = minuteStep }; if !specSame(vm.label, label) { vm.label = label }; if !specSame(vm.disabled, disabled) { vm.disabled = disabled } }
  }
}
