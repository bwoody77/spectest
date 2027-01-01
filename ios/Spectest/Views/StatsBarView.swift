import SwiftUI
import SpecRuntime

@Observable
@MainActor
final class StatsBarViewModel {
  var done: Any? = nil
  var inProgress: Any? = nil
  var todo: Any? = nil
  var total: Any? = nil
  var donePercent: Any { ((specGt(total, 0)) as? Bool ?? false ? (specDouble((specDouble(done) * specDouble(100))) / specDouble(total)) : 0) }
  var inProgressPercent: Any { ((specGt(total, 0)) as? Bool ?? false ? (specDouble((specDouble(inProgress) * specDouble(100))) / specDouble(total)) : 0) }
  var todoPercent: Any { ((specGt(total, 0)) as? Bool ?? false ? (specDouble((specDouble(todo) * specDouble(100))) / specDouble(total)) : 0) }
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

struct StatsBarView: View {
  @State private var vm = StatsBarViewModel()
  var done: Any? = nil
  var inProgress: Any? = nil
  var todo: Any? = nil
  var total: Any? = nil
  var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
  init(done: Any? = nil, inProgress: Any? = nil, todo: Any? = nil, total: Any? = nil, onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil) { let _m = StatsBarViewModel(); _m.done = done; _m.inProgress = inProgress; _m.todo = todo; _m.total = total; _m.onDispatch = onDispatch; self._vm = State(initialValue: _m); self.done = done; self.inProgress = inProgress; self.todo = todo; self.total = total; self.onDispatch = onDispatch }
  private var _specParamKey: String { specChangeKey(done) + "\u{1}" + specChangeKey(inProgress) + "\u{1}" + specChangeKey(todo) + "\u{1}" + specChangeKey(total) }
  var body: some View {
    let _ = vm._specTakeDispatch(onDispatch)
    let _ = vm._specTakeProps(_specParamKey) { vm.done = done; vm.inProgress = inProgress; vm.todo = todo; vm.total = total }
    SpecGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: specPx(ThemeManager.shared.rawToken("spacing-4")))], spacing: specPx(ThemeManager.shared.rawToken("spacing-4")), stretch: true) {
      VStack(alignment: .leading, spacing: specPx(ThemeManager.shared.rawToken("spacing-3"))) {
        HStack(alignment: .center, spacing: specPx(ThemeManager.shared.rawToken("spacing-3"))) {
          Image(systemName: specIconName(specString("list")))
            .font(.system(size: specPx(ThemeManager.shared.rawToken("icon-lg"))))
            .foregroundStyle(ThemeManager.shared.color("interactive"))
            .frame(minHeight: specPx(ThemeManager.shared.rawToken("icon-lg")))
          Text(verbatim: specString("Total Tasks"))
            .tracking(0.05 * specPx(ThemeManager.shared.rawToken("type-label-sm-fontSize")))
            .font(.footnote)
            .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-sm-fontWeight")))
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(ThemeManager.shared.color("text-secondary"))
            .textCase(.uppercase)
        }

        VStack(alignment: .center, spacing: 2) {
          Text(specString("tasks")).font(.body).textCase(.uppercase).tracking(0.8).foregroundStyle(ThemeManager.shared.color("text-secondary")).lineLimit(1).minimumScaleFactor(0.7)
          Text(specString("\(specString(vm.total))")).font(.title3.weight(.bold)).foregroundStyle(ThemeManager.shared.color("text-primary")).lineLimit(1).minimumScaleFactor(0.6)
          if specString("") != "" {
            let _tc: Color = specString("") == "up" ? Color(hex: "#22c55e") : (specString("") == "down" ? Color(hex: "#ef4444") : ThemeManager.shared.color("text-tertiary"))
            HStack(spacing: 4) {
              Text(specString("") == "up" ? "↑" : (specString("") == "down" ? "↓" : "→")).font(.footnote).foregroundStyle(_tc)
              if specString("") != "" { Text(specString("")).font(.footnote).foregroundStyle(_tc) }
            }
          }
          if specString("") != "" {
            Text(specString("")).font(.footnote).foregroundStyle(ThemeManager.shared.color("text-tertiary")).multilineTextAlignment(.center)
          }
        }
        .frame(maxWidth: .infinity)
      }
      .specColumnCap(inRow: true)
      .padding(specPx(ThemeManager.shared.rawToken("spacing-4")))
      .frame(maxWidth: .infinity, alignment: .leading)
      .frame(maxHeight: .infinity, alignment: .topLeading)
      .background(specFill(ThemeManager.shared.rawToken("gradient-stat-primary-subtle")), in: RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
      .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
      .hoverEffect(.highlight)
      VStack(alignment: .leading, spacing: specPx(ThemeManager.shared.rawToken("spacing-3"))) {
        HStack(alignment: .center, spacing: specPx(ThemeManager.shared.rawToken("spacing-3"))) {
          Image(systemName: specIconName(specString("check")))
            .font(.system(size: specPx(ThemeManager.shared.rawToken("icon-lg"))))
            .foregroundStyle(ThemeManager.shared.color("success"))
            .frame(minHeight: specPx(ThemeManager.shared.rawToken("icon-lg")))
          Text(verbatim: specString("Completed"))
            .tracking(0.05 * specPx(ThemeManager.shared.rawToken("type-label-sm-fontSize")))
            .font(.footnote)
            .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-sm-fontWeight")))
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(ThemeManager.shared.color("text-secondary"))
            .textCase(.uppercase)
        }

        VStack(alignment: .center, spacing: 2) {
          Text(specString("done")).font(.body).textCase(.uppercase).tracking(0.8).foregroundStyle(ThemeManager.shared.color("text-secondary")).lineLimit(1).minimumScaleFactor(0.7)
          Text(specString("\(specString(vm.done))")).font(.title3.weight(.bold)).foregroundStyle(ThemeManager.shared.color("text-primary")).lineLimit(1).minimumScaleFactor(0.6)
          if specString("") != "" {
            let _tc: Color = specString("") == "up" ? Color(hex: "#22c55e") : (specString("") == "down" ? Color(hex: "#ef4444") : ThemeManager.shared.color("text-tertiary"))
            HStack(spacing: 4) {
              Text(specString("") == "up" ? "↑" : (specString("") == "down" ? "↓" : "→")).font(.footnote).foregroundStyle(_tc)
              if specString("") != "" { Text(specString("")).font(.footnote).foregroundStyle(_tc) }
            }
          }
          if specString("") != "" {
            Text(specString("")).font(.footnote).foregroundStyle(ThemeManager.shared.color("text-tertiary")).multilineTextAlignment(.center)
          }
        }
        .frame(maxWidth: .infinity)
        ProgressView(value: specProgressValue(specDouble(vm.donePercent), 0, 100), total: 100)
          .tint(.accentColor)
          .accessibilityLabel(specString("completion"))
      }
      .specColumnCap(inRow: true)
      .padding(specPx(ThemeManager.shared.rawToken("spacing-4")))
      .frame(maxWidth: .infinity, alignment: .leading)
      .frame(maxHeight: .infinity, alignment: .topLeading)
      .background(specFill(ThemeManager.shared.rawToken("gradient-stat-success-subtle")), in: RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
      .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
      .hoverEffect(.highlight)
      VStack(alignment: .leading, spacing: specPx(ThemeManager.shared.rawToken("spacing-3"))) {
        HStack(alignment: .center, spacing: specPx(ThemeManager.shared.rawToken("spacing-3"))) {
          Image(systemName: specIconName(specString("loader")))
            .font(.system(size: specPx(ThemeManager.shared.rawToken("icon-lg"))))
            .foregroundStyle(ThemeManager.shared.color("warning"))
            .frame(minHeight: specPx(ThemeManager.shared.rawToken("icon-lg")))
          Text(verbatim: specString("In Progress"))
            .tracking(0.05 * specPx(ThemeManager.shared.rawToken("type-label-sm-fontSize")))
            .font(.footnote)
            .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-sm-fontWeight")))
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(ThemeManager.shared.color("text-secondary"))
            .textCase(.uppercase)
        }

        VStack(alignment: .center, spacing: 2) {
          Text(specString("active")).font(.body).textCase(.uppercase).tracking(0.8).foregroundStyle(ThemeManager.shared.color("text-secondary")).lineLimit(1).minimumScaleFactor(0.7)
          Text(specString("\(specString(vm.inProgress))")).font(.title3.weight(.bold)).foregroundStyle(ThemeManager.shared.color("text-primary")).lineLimit(1).minimumScaleFactor(0.6)
          if specString("") != "" {
            let _tc: Color = specString("") == "up" ? Color(hex: "#22c55e") : (specString("") == "down" ? Color(hex: "#ef4444") : ThemeManager.shared.color("text-tertiary"))
            HStack(spacing: 4) {
              Text(specString("") == "up" ? "↑" : (specString("") == "down" ? "↓" : "→")).font(.footnote).foregroundStyle(_tc)
              if specString("") != "" { Text(specString("")).font(.footnote).foregroundStyle(_tc) }
            }
          }
          if specString("") != "" {
            Text(specString("")).font(.footnote).foregroundStyle(ThemeManager.shared.color("text-tertiary")).multilineTextAlignment(.center)
          }
        }
        .frame(maxWidth: .infinity)
        ProgressView(value: specProgressValue(specDouble(vm.inProgressPercent), 0, 100), total: 100)
          .tint(.accentColor)
          .accessibilityLabel(specString("progress"))
      }
      .specColumnCap(inRow: true)
      .padding(specPx(ThemeManager.shared.rawToken("spacing-4")))
      .frame(maxWidth: .infinity, alignment: .leading)
      .frame(maxHeight: .infinity, alignment: .topLeading)
      .background(specFill(ThemeManager.shared.rawToken("gradient-stat-warning-subtle")), in: RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
      .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
      .hoverEffect(.highlight)
      VStack(alignment: .leading, spacing: specPx(ThemeManager.shared.rawToken("spacing-3"))) {
        HStack(alignment: .center, spacing: specPx(ThemeManager.shared.rawToken("spacing-3"))) {
          Image(systemName: specIconName(specString("circle")))
            .font(.system(size: specPx(ThemeManager.shared.rawToken("icon-lg"))))
            .foregroundStyle(ThemeManager.shared.color("text-muted"))
            .frame(minHeight: specPx(ThemeManager.shared.rawToken("icon-lg")))
          Text(verbatim: specString("Todo"))
            .tracking(0.05 * specPx(ThemeManager.shared.rawToken("type-label-sm-fontSize")))
            .font(.footnote)
            .fontWeight(specFontWeight(ThemeManager.shared.rawToken("type-label-sm-fontWeight")))
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(ThemeManager.shared.color("text-secondary"))
            .textCase(.uppercase)
        }

        VStack(alignment: .center, spacing: 2) {
          Text(specString("remaining")).font(.body).textCase(.uppercase).tracking(0.8).foregroundStyle(ThemeManager.shared.color("text-secondary")).lineLimit(1).minimumScaleFactor(0.7)
          Text(specString("\(specString(vm.todo))")).font(.title3.weight(.bold)).foregroundStyle(ThemeManager.shared.color("text-primary")).lineLimit(1).minimumScaleFactor(0.6)
          if specString("") != "" {
            let _tc: Color = specString("") == "up" ? Color(hex: "#22c55e") : (specString("") == "down" ? Color(hex: "#ef4444") : ThemeManager.shared.color("text-tertiary"))
            HStack(spacing: 4) {
              Text(specString("") == "up" ? "↑" : (specString("") == "down" ? "↓" : "→")).font(.footnote).foregroundStyle(_tc)
              if specString("") != "" { Text(specString("")).font(.footnote).foregroundStyle(_tc) }
            }
          }
          if specString("") != "" {
            Text(specString("")).font(.footnote).foregroundStyle(ThemeManager.shared.color("text-tertiary")).multilineTextAlignment(.center)
          }
        }
        .frame(maxWidth: .infinity)
        ProgressView(value: specProgressValue(specDouble(vm.todoPercent), 0, 100), total: 100)
          .tint(.accentColor)
          .accessibilityLabel(specString("backlog"))
      }
      .specColumnCap(inRow: true)
      .padding(specPx(ThemeManager.shared.rawToken("spacing-4")))
      .frame(maxWidth: .infinity, alignment: .leading)
      .frame(maxHeight: .infinity, alignment: .topLeading)
      .background(specFill(ThemeManager.shared.rawToken("gradient-stat-neutral-subtle")), in: RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
      .clipShape(RoundedRectangle(cornerRadius: specPx(ThemeManager.shared.rawToken("radius-md"))))
      .hoverEffect(.highlight)
    }
    .foregroundStyle(ThemeManager.shared.color("text-primary"))
    .onChange(of: _specParamKey) { _, _ in
      vm.onDispatch = onDispatch
      vm.done = done
      vm.inProgress = inProgress
      vm.todo = todo
      vm.total = total
      vm._specPropSynced = _specParamKey
    }
    .environment(\.font, ThemeManager.shared.themeFont())
    .fontDesign(ThemeManager.shared.fontDesign())
    .specAnchoredPanelHost()
    .onAppear { vm.onDispatch = onDispatch }
    .onAppear { if !specSame(vm.total, total) { vm.total = total }; if !specSame(vm.done, done) { vm.done = done }; if !specSame(vm.inProgress, inProgress) { vm.inProgress = inProgress }; if !specSame(vm.todo, todo) { vm.todo = todo } }
  }
}
