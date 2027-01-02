// SpecRuntime.swift — Minimal helpers for Spec-compiled pure functions.
// Drop this file into your Xcode project alongside the generated Swift code.
// These bridge Spec's dynamically-typed fn model to Swift's type system.

import Foundation
import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import AudioToolbox
import os
@_exported import SpecRuntime

// MARK: - Navigation stub

/// The global navigate() and navigateReplace() a page that is not the @router
/// surface calls, as the web's are module-level (Vector #3843). Both write
/// SpecRouteStore, which the router's view reads and a native shell watches
/// (`revision`), so the screen moves. This used to be a no-op, and
/// navigateReplace() had no global at all, so a page calling it did not build.
@MainActor func navigate(_ path: Any) { specNavigate(path) }
@MainActor func navigateReplace(_ path: Any) { specNavigate(path, replace: true) }

/// One navigate(), from the router or any page: the bare path, the params its
/// patterns capture and the parsed query, written to SpecRouteStore in one
/// step. `routes` is the router's own table; a page passes none and the table
/// the router registered is used. `replace` keeps no entry for back().
@MainActor func specNavigate(_ to: Any, _ routes: [(String, [String])]? = nil, replace: Bool = false) {
    let store = SpecRouteStore.shared
    let bare = specRouteBarePath(to)
    store.go(target: specString(to), path: bare, params: specRouteParams(bare, routes ?? store.routes),
             query: specRouteQuery(to), replace: replace)
}

// MARK: - link(url)

/// The URL a `link(url)` tap opens (spec#400), or nil when there is none to
/// open: nil, NSNull, an empty or blank string, or text that is not an
/// absolute URL (no scheme). A relative path such as `/settings` is the web's
/// same-site link; a phone has no site to resolve it against, so it is not opened.
func specLinkURL(_ value: Any?) -> URL? {
    let s = specString(value).trimmingCharacters(in: .whitespacesAndNewlines)
    guard !s.isEmpty, let url = URL(string: s), let scheme = url.scheme, !scheme.isEmpty else { return nil }
    return url
}

/// How a link's URL is opened: the system's handler (Safari for https, Mail
/// for mailto:). A test sets its own to see what a tap would open.
@MainActor var specLinkOpener: (URL) -> Void = { url in
    #if canImport(UIKit)
    UIApplication.shared.open(url)
    #elseif canImport(AppKit)
    NSWorkspace.shared.open(url)
    #endif
}

/// A tapped `link(url)` (spec#400): opens the URL as it is NOW, read when the
/// tap happens, and does nothing for one specLinkURL refuses. Never throws:
/// a URL no app can open is the system's to ignore.
@MainActor func specOpenURL(_ value: Any?) {
    guard let url = specLinkURL(value) else { return }
    specLinkOpener(url)
}

/// The path a route compares: a navigate() target with its query and hash cut
/// off, as the web's `_specNavigate` stores `_routePath` (Vector #3646).
/// `/page?id=3#top` → `/page`; a path with neither is returned as is.
func specRouteBarePath(_ target: Any?) -> String {
    let s = specString(target)
    if let cut = s.firstIndex(where: { $0 == "?" || $0 == "#" }) { return String(s[..<cut]) }
    return s
}

/// A navigate() target's query as `_routeQuery` holds it on the web
/// (`URLSearchParams`): `+` is a space, `%xx` decoded, a key with no `=` is
/// "", the last of a repeated key wins. The hash is not part of it, and a `?`
/// after the `#` belongs to the hash.
func specRouteQuery(_ target: Any?) -> [String: Any] {
    let s = specString(target)
    var out: [String: Any] = [:]
    guard let q = s.firstIndex(of: "?") else { return out }
    if let h = s.firstIndex(of: "#"), h < q { return out }
    var query = s[s.index(after: q)...]
    if let h = query.firstIndex(of: "#") { query = query[..<h] }
    func decode(_ part: Substring) -> String {
        let spaced = part.replacingOccurrences(of: "+", with: " ")
        return spaced.removingPercentEncoding ?? spaced
    }
    for pair in query.split(separator: "&") {
        let kv = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
        out[decode(kv[0])] = kv.count > 1 ? decode(kv[1]) : ""
    }
    return out
}

/// `_routeParams` for a bare path, as the web's `_matchRoute` fills it: the
/// first @router pattern whose regex matches gives its `:name` captures, and
/// a path no pattern matches gives none (Vector #3654). `routes` is the table
/// the emitter builds (`swiftRouteTable`), the same regexes the web uses.
func specRouteParams(_ path: String, _ routes: [(String, [String])]) -> [String: Any] {
    let ns = path as NSString
    for (pattern, names) in routes {
        guard let re = try? NSRegularExpression(pattern: pattern),
              let m = re.firstMatch(in: path, range: NSRange(location: 0, length: ns.length)) else { continue }
        var out: [String: Any] = [:]
        for (i, name) in names.enumerated() where i + 1 < m.numberOfRanges {
            let r = m.range(at: i + 1)
            if r.location != NSNotFound { out[name] = ns.substring(with: r) }
        }
        return out
    }
    return [:]
}

// MARK: - Theme Picker

struct SpecThemePickerView: View {
    var body: some View {
        LazyVStack(spacing: 8) {
            ForEach(SpecThemeRegistry.allThemeNames, id: \.self) { name in
                SpecThemeRow(name: name, isActive: name == ThemeManager.shared.activeTheme)
            }
        }
    }
}

private struct SpecThemeRow: View {
    let name: String
    let isActive: Bool
    private var tokens: [String: String] { SpecThemeRegistry.tokens(for: name) }

    var body: some View {
        Button {
            ThemeManager.shared.applyThemeByName(name)
        } label: {
            HStack(spacing: 12) {
                HStack(spacing: 3) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: tokens["semantic.surface"] ?? "#f7f7f8"))
                        .frame(width: 20, height: 28)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: tokens["semantic.interactive"] ?? "#3b82f6"))
                        .frame(width: 20, height: 28)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: tokens["semantic.text-primary"] ?? "#202732"))
                        .frame(width: 20, height: 28)
                }
                .padding(4)
                .background(Color(hex: tokens["semantic.background"] ?? "#f7f7f8"), in: RoundedRectangle(cornerRadius: 6))

                VStack(alignment: .leading, spacing: 2) {
                    Text(name.capitalized.replacingOccurrences(of: "-", with: " "))
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    if isActive {
                        Text("Active").font(.caption).foregroundStyle(.blue)
                    }
                }
                Spacer()
                if isActive {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.blue).font(.title3)
                }
            }
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Chart (Swift Charts)

import Charts

/// Wraps Swift Charts to render line, bar, area, pie, and donut charts from Spec data.
struct SpecChartView: View {
    let type: String
    let data: Any
    let xKey: String
    let yKey: String
    let labelKey: String
    let valueKey: String
    let series: Any
    let color: String
    let colors: Any
    let title: String
    let height: CGFloat
    let showGrid: Bool
    var showAxes: Bool = true
    var showDots: Bool = true
    let showValues: Bool
    let showLegend: Bool
    let yMin: Double?
    let yMax: Double?
    let connectNulls: Bool
    let colorKey: String
    let formatX: String
    let formatY: String
    /// N > 0 names exactly categories 0, N, 2N…: no thinning, no forced last (chart.spec's xLabelEvery).
    var xLabelEvery: Int = 0
    /// "ends" marks the y axis only at the bottom and top of the data's domain (chart.spec's yTicks).
    var yTicks: String = ""
    @Environment(\.dynamicTypeSize) private var typeSize

    private var yEnds: Bool { yTicks == "ends" }

    private var rows: [[String: Any]] { data as? [[String: Any]] ?? [] }
    private var colorList: [String] {
        if let arr = colors as? [Any] { return arr.compactMap { $0 as? String } }
        return []
    }
    private static let defaultColors: [Color] = [.indigo, .green, .orange, .red, .blue, .purple, .pink, .teal, .yellow, .mint]
    private func chartColor(_ index: Int) -> Color {
        if index < colorList.count, let hex = colorList[index] as String? { return Color(hex: hex) }
        if !color.isEmpty && index == 0 { return Color(hex: color) }
        return Self.defaultColors[index % Self.defaultColors.count]
    }

    private var seriesList: [(key: String, label: String, color: Color, dashed: Bool)] {
        if let arr = series as? [[String: Any]], !arr.isEmpty {
            return arr.enumerated().map { i, s in
                (key: s["key"] as? String ?? "y",
                 label: s["label"] as? String ?? s["key"] as? String ?? "Series \(i)",
                 color: (s["color"] as? String).map { Color(hex: $0) } ?? chartColor(i),
                 dashed: (s["dashed"] as? Bool) ?? false)
            }
        }
        return [(key: yKey, label: yKey, color: chartColor(0), dashed: false)]
    }

    /// Read a numeric value from a row, returning nil if missing or NaN.
    private func readY(_ row: [String: Any], _ key: String) -> Double? {
        specChartNumber(row[key])
    }

    /// Read bar color — per-bar via colorKey, falling back to series color.
    private func barColor(_ row: [String: Any], _ seriesColor: Color) -> Color {
        if !colorKey.isEmpty, let hex = row[colorKey] as? String {
            return Color(hex: hex)
        }
        return seriesColor
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !title.isEmpty {
                Text(title).font(.headline)
            }
            Group {
                switch type {
                case "pie", "donut":
                    pieChart
                default:
                    cartesianChart
                }
            }
            .frame(height: height > 0 ? height : 300)

            if showLegend && (type == "pie" || type == "donut" || seriesList.count > 1) {
                legendBar
            }
        }
    }

    // MARK: - Cartesian (line, bar, area)

    /// Compute the effective Y domain. When yMin/yMax are unset, we derive
    /// from data (mimicking Swift Charts' automatic scaling but allowing
    /// override when the user specifies bounds).
    private var effectiveYDomain: ClosedRange<Double> {
        var allY: [Double] = []
        for row in rows {
            for s in seriesList {
                if let v = readY(row, s.key) { allY.append(v) }
            }
        }
        let dataMin = allY.min() ?? 0
        let dataMax = allY.max() ?? 1
        let lo = yMin ?? min(dataMin, 0)
        let hi = yMax ?? max(dataMax, 0)
        return lo...(hi > lo ? hi : lo + 1)
    }

    /// True when the user explicitly set yMin or yMax; suppresses auto-scale.
    private var hasExplicitYDomain: Bool { yMin != nil || yMax != nil }

    /// `v` held inside the Y domain. A bar runs from this of zero to this of its
    /// value: Swift Charts does not clip, so one drawn from a zero below `yMin`
    /// hung over the view under the chart. As the web's barY (chart.ts) and
    /// Android's SpecChartPlot.bar (ChartMath.kt).
    private func barY(_ v: Double) -> Double {
        let domain = effectiveYDomain
        return min(max(v, domain.lowerBound), domain.upperBound)
    }

    /// The x axis's categories, in the order Swift Charts lays them out, each
    /// with its label: a row every series leaves out has no mark, so no category.
    private var xCategories: [(value: String, label: String)] {
        var seen = Set<String>()
        var out: [(value: String, label: String)] = []
        for row in rows where seriesList.contains(where: { readY(row, $0.key) != nil }) {
            let x = specString(row[xKey])
            if seen.insert(x).inserted { out.append((x, specChartFormat(formatX, row[xKey]))) }
        }
        return out
    }

    /// The x labels to draw in a chart `width` wide, by category. Swift Charts
    /// tells an axis nothing of the plot's width, so the y labels' is taken as
    /// the wider end of the domain's. A few points out moves a label by less.
    private func xLabels(_ categories: [(value: String, label: String)], width: CGFloat) -> [String: SpecChartXLabel] {
        guard showAxes else { return [:] }
        let domain = effectiveYDomain
        let yWidth = [domain.lowerBound, domain.upperBound]
            .map { specChartLabelWidth(specChartFormat(formatY, $0), typeSize) }.max() ?? 0
        let widths = categories.map { specChartLabelWidth($0.label, typeSize) }
        let labels = specChartXLabels(widths, plotWidth: width - yWidth - 5, chartWidth: width, every: xLabelEvery)
        return Dictionary(uniqueKeysWithValues: labels.map { (categories[$0.index].value, $0) })
    }

    private var cartesianChart: some View {
        GeometryReader { geo in cartesianChart(width: geo.size.width) }
            .frame(idealWidth: 100)  // a Chart's own, where nothing offers a width
    }

    private func cartesianChart(width: CGFloat) -> some View {
        let categories = xCategories
        let labels = xLabels(categories, width: width)
        // Every label its own value, in its own place: Swift Charts' own label.
        // With xLabelEvery every picked label is drawn, so Swift Charts may not drop one.
        let plain = xLabelEvery <= 0 && formatX.isEmpty && labels.count == categories.count && labels.values.allSatisfy { $0.shift == 0 }
        return Chart {
            ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                let xVal = specString(row[xKey])
                ForEach(Array(seriesList.enumerated()), id: \.offset) { sIdx, s in
                    // Read value; skip null points (Swift Charts naturally creates gaps)
                    if let yVal = readY(row, s.key) {
                        switch type {
                        case "bar":
                            if hasExplicitYDomain {
                                BarMark(x: .value(xKey, xVal), yStart: .value(s.label, barY(0)), yEnd: .value(s.label, barY(yVal)))
                                    .foregroundStyle(barColor(row, s.color))
                                    .position(by: .value("Series", s.label))
                            } else {
                                BarMark(x: .value(xKey, xVal), y: .value(s.label, yVal))
                                    .foregroundStyle(barColor(row, s.color))
                                    .position(by: .value("Series", s.label))
                            }
                        case "area":
                            AreaMark(x: .value(xKey, xVal), y: .value(s.label, yVal))
                                .foregroundStyle(s.color.opacity(0.3))
                            LineMark(x: .value(xKey, xVal), y: .value(s.label, yVal))
                                .foregroundStyle(s.color)
                                .lineStyle(s.dashed ? StrokeStyle(lineWidth: 2, dash: [5, 5]) : StrokeStyle(lineWidth: 2))
                        default: // line
                            if showDots {
                                LineMark(x: .value(xKey, xVal), y: .value(s.label, yVal))
                                    .foregroundStyle(s.color)
                                    .lineStyle(s.dashed ? StrokeStyle(lineWidth: 2, dash: [5, 5]) : StrokeStyle(lineWidth: 2))
                                    .symbol(Circle())
                            } else {
                                LineMark(x: .value(xKey, xVal), y: .value(s.label, yVal))
                                    .foregroundStyle(s.color)
                                    .lineStyle(s.dashed ? StrokeStyle(lineWidth: 2, dash: [5, 5]) : StrokeStyle(lineWidth: 2))
                            }
                        }
                        if showValues {
                            PointMark(x: .value(xKey, xVal), y: .value(s.label, type == "bar" ? barY(yVal) : yVal))
                                .annotation(position: .top) {
                                    Text(specChartFormat(formatY, yVal)).font(.caption2).foregroundStyle(.secondary)
                                }
                        }
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: categories.map { $0.value }) { value in
                if plain {
                    AxisValueLabel()
                } else if let x = value.as(String.self), let label = labels[x] {
                    AxisValueLabel(collisionResolution: xLabelEvery > 0 ? .disabled : .automatic) {
                        Text(categories[label.index].label)
                            .lineLimit(1)
                            .frame(width: label.width)
                            .offset(x: label.shift)
                    }
                }
                if showGrid { AxisGridLine() }
            }
        }
        .chartYAxis {
            if yEnds {
                // The axis is exactly the data's (the scale below), so the top label is the tallest value.
                AxisMarks(values: [effectiveYDomain.lowerBound, effectiveYDomain.upperBound]) { value in
                    if !formatY.isEmpty, let d = value.as(Double.self) {
                        AxisValueLabel { Text(specChartFormat(formatY, d)) }
                    } else {
                        AxisValueLabel()
                    }
                    if showGrid { AxisGridLine() }
                }
            } else {
                AxisMarks { value in
                    if !formatY.isEmpty, let d = value.as(Double.self) {
                        AxisValueLabel { Text(specChartFormat(formatY, d)) }
                    } else {
                        AxisValueLabel()
                    }
                    if showGrid { AxisGridLine() }
                }
            }
        }
        .modifier(SpecChartYScaleModifier(domain: hasExplicitYDomain || yEnds ? effectiveYDomain : nil))
        .modifier(SpecChartAxesModifier(show: showAxes))
    }

    // MARK: - Pie / Donut

    @ViewBuilder
    private var pieChart: some View {
        Chart {
            ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                let label = specString(row[labelKey])
                let value = (row[valueKey] as? Double) ?? (row[valueKey] as? Int).map(Double.init) ?? 0
                SectorMark(angle: .value(label, value), innerRadius: type == "donut" ? .ratio(0.5) : .ratio(0), angularInset: 1.5)
                    .foregroundStyle(chartColor(idx))
                    .annotation(position: .overlay) {
                        if showValues {
                            Text(specChartFormat(formatY, value)).font(.caption2.bold()).foregroundStyle(.white)
                        }
                    }
            }
        }
    }

    // MARK: - Legend

    @ViewBuilder
    private var legendBar: some View {
        let items: [(label: String, color: Color)] = {
            if type == "pie" || type == "donut" {
                return rows.enumerated().map { i, row in (specString(row[labelKey]), chartColor(i)) }
            }
            return seriesList.map { ($0.label, $0.color) }
        }()
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 4) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(spacing: 4) {
                    Circle().fill(item.color).frame(width: 8, height: 8)
                    Text(item.label).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}

/// A number a Chart plots or is bounded by: an Int or a Double, nil for
/// anything else (null, NaN, a missing field).
func specChartNumber(_ v: Any?) -> Double? {
    if let d = v as? Double { return d.isNaN ? nil : d }
    if let i = v as? Int { return Double(i) }
    return nil
}

/// The printf subset `formatX` / `formatY` take, as the web's applyFormatSpec
/// (chart.ts) and Android's chartFormat (ChartMath.kt) read it: %d, %i, %f,
/// %.Nf, %s and %%. A spec with none of them, or a value %d or %f cannot read
/// as a number, prints the value alone. Never `String(format:)`: it reads a
/// Double's bits as the Int `%d` asks for, so every label was 0 (spec#486).
func specChartFormat(_ spec: String, _ v: Any?) -> String {
    let at: Range<String.Index>
    let text: String
    if let m = spec.range(of: #"%(\.[0-9]+)?[dif]"#, options: .regularExpression) {
        let n = specNum(v)
        if n.isNaN { return specString(v) }
        at = m
        text = spec[m].hasSuffix("f")
            ? specToFixed(n, Int(spec[m].dropFirst(2).dropLast()) ?? 0)
            : specString(specRound(n))
    } else if let m = spec.range(of: "%s") {
        at = m
        text = specString(v)
    } else {
        return specString(v)
    }
    return spec.replacingCharacters(in: at, with: text).replacingOccurrences(of: "%%", with: "%")
}

/// One x label a chart draws: its category, the width it takes, and how far it
/// moves off its category's middle to stay inside the chart.
struct SpecChartXLabel {
    let index: Int
    let width: CGFloat
    let shift: CGFloat
}

/// The x labels a chart draws, given each one's width. All of them while none
/// touch. Else as the web and Android's chartXLabels: one per 55pt at most and
/// always the last, the one before it dropped when the two touch. Wider labels
/// (a full date) thin further, until none do.
func specChartXLabels(_ widths: [CGFloat], plotWidth: CGFloat, chartWidth: CGFloat, every: Int = 0) -> [SpecChartXLabel] {
    let count = widths.count
    guard count > 0, plotWidth > 0 else { return [] }
    let labels = widths.enumerated().map { i, full in
        let w = min(full, chartWidth)
        let middle = plotWidth / CGFloat(count) * (CGFloat(i) + 0.5)
        return SpecChartXLabel(index: i, width: w, shift: min(max(middle, w / 2), chartWidth - w / 2) - middle)
    }
    // xLabelEvery: exactly 0, every, 2 * every…, as the web's and Android's.
    if every > 0 { return labels.filter { $0.index % every == 0 } }
    func touch(_ a: Int, _ b: Int) -> Bool {
        let apart = plotWidth / CGFloat(count) * CGFloat(b - a) + labels[b].shift - labels[a].shift
        return apart < (labels[a].width + labels[b].width) / 2 + 4
    }
    func clear(_ picked: [Int]) -> Bool { !zip(picked, picked.dropFirst()).contains { touch($0, $1) } }

    if clear(Array(0..<count)) { return labels }
    let fit = Int(plotWidth / 55)
    var step = fit == 0 ? count : max(1, (count + fit - 1) / fit)
    while true {
        var picked = (0..<count).filter { $0 % step == 0 || $0 == count - 1 }
        if picked.count > 1, touch(picked[picked.count - 2], picked[picked.count - 1]) { picked.remove(at: picked.count - 2) }
        if picked.count < 2 || clear(picked) { return picked.map { labels[$0] } }
        step += 1
    }
}

/// How wide an axis label draws: caption2, the size Swift Charts gives one.
func specChartLabelWidth(_ text: String, _ size: DynamicTypeSize) -> CGFloat {
    #if canImport(UIKit)
    let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
    let font = UIFont.preferredFont(forTextStyle: .caption2, compatibleWith: traits)
    return (text as NSString).size(withAttributes: [.font: font]).width.rounded(.up)
    #else
    return CGFloat(text.count) * 7
    #endif
}

/// Conditionally apply chartYScale domain. When domain is nil, the view
/// passes through unchanged (Swift Charts uses automatic scaling).
struct SpecChartYScaleModifier: ViewModifier {
    let domain: ClosedRange<Double>?

    func body(content: Content) -> some View {
        if let d = domain {
            content.chartYScale(domain: d)
        } else {
            content
        }
    }
}

/// `showAxes: false` hides both axes: the labels, the lines and the margin
/// they take. Otherwise the view passes through unchanged.
struct SpecChartAxesModifier: ViewModifier {
    let show: Bool

    func body(content: Content) -> some View {
        if show {
            content
        } else {
            content.chartXAxis(.hidden).chartYAxis(.hidden)
        }
    }
}

// MARK: - Color(hex:) helper — used by vector primitives and native components

extension Color {
    init(hex: String) {
        let h = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        if h == "transparent" || h == "none" || h.isEmpty { self = .clear; return }
        // Handle rgba(r, g, b, a) CSS format
        if hex.hasPrefix("rgba(") {
            let inner = hex.dropFirst(5).dropLast(1) // strip "rgba(" and ")"
            let parts = inner.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count >= 4,
               let r = Double(parts[0]), let g = Double(parts[1]),
               let b = Double(parts[2]), let a = Double(parts[3]) {
                self = Color(.sRGB, red: r / 255.0, green: g / 255.0, blue: b / 255.0, opacity: a)
                return
            }
            self = .clear; return
        }
        // Handle rgb(r, g, b) CSS format
        if hex.hasPrefix("rgb(") {
            let inner = hex.dropFirst(4).dropLast(1)
            let parts = inner.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count >= 3,
               let r = Double(parts[0]), let g = Double(parts[1]), let b = Double(parts[2]) {
                self = Color(.sRGB, red: r / 255.0, green: g / 255.0, blue: b / 255.0, opacity: 1.0)
                return
            }
            self = .clear; return
        }
        var rgb: UInt64 = 0
        Scanner(string: h).scanHexInt64(&rgb)
        let r, g, b: Double
        if h.count == 6 {
            r = Double((rgb >> 16) & 0xFF) / 255.0
            g = Double((rgb >> 8) & 0xFF) / 255.0
            b = Double(rgb & 0xFF) / 255.0
        } else if h.count == 3 {
            r = Double((rgb >> 8) & 0xF) / 15.0
            g = Double((rgb >> 4) & 0xF) / 15.0
            b = Double(rgb & 0xF) / 15.0
        } else {
            // Unknown format — clear instead of black
            self = .clear; return
        }
        self = Color(red: r, green: g, blue: b)
    }
}

// MARK: - Borders

/// One line of a CSS `border` shorthand, parsed.
struct SpecBorderSpec {
    var width: CGFloat
    var style: String
    var color: Color
}

private let specBorderStyleWords: Set<String> = [
    "solid", "dashed", "dotted", "double", "groove", "ridge", "inset", "outset",
    "none", "hidden",
]

/// Split a CSS value on whitespace, keeping parenthesised groups whole.
///
/// `rgba(0, 0, 0, 0.1)` is ONE token. Splitting on spaces alone turns it into
/// four, and the colour of every translucent border becomes unparseable — which
/// is the common case for a hairline rule, not an exotic one.
func specCssTokens(_ value: String) -> [String] {
    var out: [String] = []
    var cur = ""
    var depth = 0
    for ch in value {
        if ch == "(" { depth += 1; cur.append(ch) }
        else if ch == ")" { depth -= 1; cur.append(ch) }
        else if (ch == " " || ch == "\t") && depth == 0 {
            if !cur.isEmpty { out.append(cur); cur = "" }
        } else { cur.append(ch) }
    }
    if !cur.isEmpty { out.append(cur) }
    return out
}

/// Parse a CSS border shorthand — `1px solid #e2e8f0`, `2px dashed rgba(…)`,
/// `none`. Order-independent, because CSS is.
func specParseBorder(_ value: Any?) -> SpecBorderSpec {
    // ONLY A STRING. Deliberately not `specString(value)`, whose last resort is
    // `Mirror(reflecting:)` — and reflecting a theme `TokenValue` enum here
    // crashed the app outright (EXC_BAD_ACCESS on the stack guard page, the
    // stack exhausted inside swift_getTypeByMangledName) rather than drawing
    // the wrong border.
    //
    // A border whose value is not text cannot be drawn, and the honest answer
    // to that is no border. The emitter is responsible for passing the declared
    // string — see emitBorderVal — and this is the backstop that keeps the next
    // mistake of that shape a missing hairline instead of a dead app.
    let raw = (value as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    if raw.isEmpty || raw == "none" {
        return SpecBorderSpec(width: 0, style: "none", color: .clear)
    }
    var width: CGFloat = 1
    var style = "solid"
    var colorParts: [String] = []
    for token in specCssTokens(raw) {
        let lower = token.lowercased()
        if specBorderStyleWords.contains(lower) { style = lower; continue }
        if lower.hasSuffix("px"), let n = Double(lower.dropLast(2)) {
            width = CGFloat(n); continue
        }
        if colorParts.isEmpty, !lower.hasPrefix("#"), let n = Double(lower) {
            width = CGFloat(n); continue
        }
        colorParts.append(token)
    }
    if style == "none" || style == "hidden" {
        return SpecBorderSpec(width: 0, style: style, color: .clear)
    }
    let color = colorParts.isEmpty ? Color.clear : Color(hex: colorParts.joined(separator: " "))
    return SpecBorderSpec(width: width, style: style, color: color)
}

/// The SwiftUI dash pattern for a border style. Empty means a solid line.
func specBorderDash(_ spec: SpecBorderSpec) -> [CGFloat] {
    switch spec.style {
    case "dashed": return [spec.width * 3, spec.width * 2]
    case "dotted": return [spec.width, spec.width * 2]
    default: return []
    }
}

// MARK: - One-side borders: the twin of runtime-android's BorderMath.kt

/// The four sides (top, right, bottom, left) once any of `border-top` /
/// `-right` / `-bottom` / `-left` is set: each side's own value where it has
/// one, else the `border` shorthand's, as the CSS cascade merges a later side
/// over the shorthand. A side set to `none` (or no width) draws nothing. A
/// side that is '' is the shorthand's, the web's `bindBorder` rule. Nil when
/// no side is set, so the shorthand alone draws as one border (Vector #2743).
func specMergeBorderSides(_ border: Any?, _ top: Any?, _ right: Any?, _ bottom: Any?, _ left: Any?) -> [SpecBorderSpec?]? {
    func given(_ v: Any?) -> String? {
        guard let s = v as? String, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return s
    }
    let sides = [top, right, bottom, left].map(given)
    if sides.allSatisfy({ $0 == nil }) { return nil }
    func drawn(_ v: Any?) -> SpecBorderSpec? {
        let b = specParseBorder(v)
        return b.width > 0 ? b : nil
    }
    let all = drawn(border)
    return sides.map { $0 != nil ? drawn($0) : all }
}

/// Corner radii (top-left, top-right, bottom-right, bottom-left) scaled down
/// together until each pair fits its side, as CSS does: 9999 on a 20pt box
/// is 10, a circle.
func specClampBorderRadii(_ w: CGFloat, _ h: CGFloat, _ radii: [CGFloat]) -> [CGFloat] {
    let r = (0..<4).map { $0 < radii.count ? max(radii[$0], 0) : 0 }
    var f: CGFloat = 1
    func fit(_ len: CGFloat, _ sum: CGFloat) { if sum > 0 { f = min(f, len / sum) } }
    fit(w, r[0] + r[1]); fit(w, r[3] + r[2]); fit(h, r[0] + r[3]); fit(h, r[1] + r[2])
    return r.map { $0 * f }
}

/// One piece of a side's stroke centerline. Degrees, 0 = +x, clockwise (y down).
enum SpecBorderSeg: Equatable {
    case line(CGPoint, CGPoint)
    case arc(CGPoint, CGFloat, CGFloat, CGFloat)  // center, radius, start, sweep
}

/// The centerline of `side`'s stroke (0 top, 1 right, 2 bottom, 3 left) on a
/// `w` x `h` box, `inset` from the edge (half the stroke width). A side owns
/// the half of each corner arc next to it and the straight run between, so
/// on a circle each side is the 90° arc centered on it. A corner no rounder
/// than `inset` is square: the side runs out to the box edge there.
func specBorderSideSegments(_ side: Int, _ w: CGFloat, _ h: CGFloat, _ radii: [CGFloat], _ inset: CGFloat) -> [SpecBorderSeg] {
    let r = specClampBorderRadii(w, h, radii)
    let round = r.map { $0 > inset }
    let cx = [r[0], w - r[1], w - r[2], r[3]]
    let cy = [r[0], r[1], h - r[2], h - r[3]]
    func arc(_ c: Int, _ start: CGFloat) -> SpecBorderSeg? {
        round[c] ? .arc(CGPoint(x: cx[c], y: cy[c]), r[c] - inset, start, 45) : nil
    }
    func line(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> SpecBorderSeg? {
        .line(CGPoint(x: x0, y: y0), CGPoint(x: x1, y: y1))
    }
    let segs: [SpecBorderSeg?]
    switch side {
    case 0: segs = [arc(0, 225), line(round[0] ? cx[0] : 0, inset, round[1] ? cx[1] : w, inset), arc(1, 270)]
    case 1: segs = [arc(1, 315), line(w - inset, round[1] ? cy[1] : 0, w - inset, round[2] ? cy[2] : h), arc(2, 0)]
    case 2: segs = [arc(2, 45), line(round[2] ? cx[2] : w, h - inset, round[3] ? cx[3] : 0, h - inset), arc(3, 90)]
    default: segs = [arc(3, 135), line(inset, round[3] ? cy[3] : h, inset, round[0] ? cy[0] : 0), arc(0, 180)]
    }
    // Drop a run of no length; join two arcs that continue one another (a circle's side).
    var out: [SpecBorderSeg] = []
    for s in segs.compactMap({ $0 }) {
        if case let .line(a, b) = s, a == b { continue }
        if case let .arc(c, rr, start, sweep) = s, case let .arc(pc, pr, pstart, psweep)? = out.last,
           pc == c, pr == rr, abs((pstart + psweep - start).truncatingRemainder(dividingBy: 360)) < 0.001 {
            out[out.count - 1] = .arc(c, rr, pstart, psweep + sweep)
            continue
        }
        out.append(s)
    }
    return out
}

/// One side's stretch of a rounded box's outline, as a stroke centerline, so
/// it can carry its own color and dash (the charter active-leg card draws its
/// route as `border-top: 2px dashed …`).
struct SpecBorderSidePath: Shape {
    let side: Int
    let radius: CGFloat
    let inset: CGFloat
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let o = rect.origin
        for s in specBorderSideSegments(side, rect.width, rect.height, [radius, radius, radius, radius], inset) {
            switch s {
            case let .line(a, b):
                let from = CGPoint(x: o.x + a.x, y: o.y + a.y)
                if p.isEmpty { p.move(to: from) } else { p.addLine(to: from) }
                p.addLine(to: CGPoint(x: o.x + b.x, y: o.y + b.y))
            case let .arc(c, r, start, sweep):
                // y runs down, so an increasing angle turns clockwise on
                // screen, which is SwiftUI's `clockwise: false`.
                p.addArc(center: CGPoint(x: o.x + c.x, y: o.y + c.y), radius: r,
                         startAngle: .degrees(Double(start)), endAngle: .degrees(Double(start + sweep)),
                         clockwise: false)
            }
        }
        return p
    }
}

extension View {
    /// A full `border:` as a stroked overlay.
    ///
    /// `strokeBorder` rather than `stroke`: stroke straddles the edge, so half
    /// a 2px border lands outside the background it is supposed to outline.
    ///
    /// NOT `@ViewBuilder`, AND NO `if`. That is the whole reason this reads the
    /// way it does, and it is not style.
    ///
    /// A `@ViewBuilder` branch returns `_ConditionalContent<A, B>`, so every
    /// border applied to a subtree roughly DOUBLES the size of that subtree's
    /// generic type. Vector's charter views apply these up to nine times each,
    /// and the type grew past what the runtime can instantiate: SwiftUI died in
    /// `__swift_instantiateConcreteTypeFromMangledNameV2` with EXC_BAD_ACCESS
    /// on the stack guard page — the whole app, on the first tap that mounted
    /// a catering card.
    ///
    /// An absent border is therefore drawn, as a zero-width clear stroke, which
    /// renders nothing and keeps ONE concrete return type however many times it
    /// is applied.
    func specBorderAll(_ value: Any?, radius: CGFloat = 0) -> some View {
        let spec = specParseBorder(value)
        return self.overlay(
            RoundedRectangle(cornerRadius: radius)
                .strokeBorder(
                    spec.width > 0 ? spec.color : Color.clear,
                    style: StrokeStyle(lineWidth: spec.width, dash: specBorderDash(spec))
                )
        )
    }

    /// A box with any side border (`border-top:` and friends), the shorthand
    /// beside them (Vector #2743). Each side is its own value or the
    /// shorthand's (specMergeBorderSides) and strokes its own stretch of the
    /// rounded outline in its own color, so a side follows the corners, and a
    /// transparent side (a loading Button's ring) leaves a gap instead of the
    /// shorthand's line. With every side '' at runtime the shorthand draws as
    /// specBorderAll would. Branchless for the same reason as specBorderAll:
    /// the five layers are always there, an absent one a clear zero stroke.
    /// The ROOM a side takes is a padding the emitter puts before the
    /// background (`specBorderWidth`); this draws the lines only.
    func specBorderSides(_ border: Any?, top: Any?, right: Any?, bottom: Any?, left: Any?, radius: CGFloat = 0) -> some View {
        let sides = specMergeBorderSides(border, top, right, bottom, left)
        let all = sides == nil ? specParseBorder(border) : SpecBorderSpec(width: 0, style: "none", color: .clear)
        func layer(_ i: Int) -> some View {
            let b = sides?[i] ?? SpecBorderSpec(width: 0, style: "none", color: .clear)
            return SpecBorderSidePath(side: i, radius: max(radius, 0), inset: b.width / 2)
                .stroke(b.width > 0 ? b.color : Color.clear,
                        style: StrokeStyle(lineWidth: b.width, dash: specBorderDash(b)))
        }
        return self.overlay(
            ZStack {
                RoundedRectangle(cornerRadius: max(radius, 0))
                    .strokeBorder(all.width > 0 ? all.color : Color.clear,
                                  style: StrokeStyle(lineWidth: all.width, dash: specBorderDash(all)))
                layer(0)
                layer(1)
                layer(2)
                layer(3)
            }
            // Left and right are logical on iOS, as `align:` is: a side keeps
            // to its edge in a right-to-left layout.
            .flipsForRightToLeftLayoutDirection(true)
        )
    }
}

/// How far a one-side border insets the content: its width, as on the web,
/// where a border takes room. `none` and an unreadable value are 0.
func specBorderWidth(_ value: Any?) -> CGFloat {
    max(specParseBorder(value).width, 0)
}

/// The room the `border:` shorthand takes on an edge that also has a side
/// value (Vector #2111): its width when that side is absent or '' (the
/// shorthand draws there, specMergeBorderSides' rule), else 0, since the
/// side's own padding (specBorderWidth) already holds the edge.
func specBorderShorthandWidth(_ border: Any?, unless side: Any?) -> CGFloat {
    if let s = side as? String, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return 0 }
    return specBorderWidth(border)
}

// MARK: - Box shadow

/// One layer of a CSS `box-shadow`, in SwiftUI's terms.
struct SpecShadowLayer {
    var color: Color
    var radius: CGFloat
    var x: CGFloat
    var y: CGFloat
    static let none = SpecShadowLayer(color: .clear, radius: 0, x: 0, y: 0)
}

/// A CSS length in a shadow: `0`, `2px`, `-4px`. Nil for anything else.
private func specShadowLength(_ token: String) -> CGFloat? {
    let t = token.lowercased()
    if t.hasSuffix("px"), let n = Double(t.dropLast(2)) { return CGFloat(n) }
    if let n = Double(t) { return CGFloat(n) }
    return nil
}

/// Parse a CSS `box-shadow` (Vector #2095): `0 2px 8px rgba(…)`, several
/// layers separated by commas, or `none`.
///
/// What SwiftUI's `.shadow` cannot draw is left out rather than drawn wrong:
/// an `inset` layer (the grid lines are `inset -1px 0 0 #e6ebf2`), and a
/// layer with no blur and no offset, which is a pure `spread` ring (drawn as
/// a stroke instead: specParseBoxRings, Vector #2619). The CSS
/// blur is twice the Gaussian's deviation, and SwiftUI's radius reads closest
/// to the web at half the CSS blur. Only a string is read, as for borders: a
/// theme TokenValue is never reflected.
func specParseBoxShadow(_ value: Any?) -> [SpecShadowLayer] {
    var out: [SpecShadowLayer] = []
    for layer in specShadowLayers(value) {
        if layer.inset || layer.nums.count < 2 { continue }
        let blur = layer.nums.count > 2 ? max(layer.nums[2], 0) : 0
        if blur == 0 && layer.nums[0] == 0 && layer.nums[1] == 0 { continue }
        out.append(SpecShadowLayer(color: layer.color, radius: blur / 2, x: layer.nums[0], y: layer.nums[1]))
    }
    return out
}

/// One `box-shadow` layer, split into its lengths and its color.
struct SpecShadowParts {
    var nums: [CGFloat]
    var color: Color
    var inset: Bool
}

/// The layers of a CSS `box-shadow`, split at the top-level commas (a comma
/// inside `rgba(…)` is not a layer break). `none` and empty are no layers.
func specShadowLayers(_ value: Any?) -> [SpecShadowParts] {
    let raw = (value as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    if raw.isEmpty || raw.lowercased() == "none" { return [] }
    var layers: [String] = []
    var cur = ""
    var depth = 0
    for ch in raw {
        if ch == "(" { depth += 1 } else if ch == ")" { depth -= 1 }
        if ch == "," && depth == 0 { layers.append(cur); cur = "" } else { cur.append(ch) }
    }
    layers.append(cur)
    var out: [SpecShadowParts] = []
    for layer in layers {
        var nums: [CGFloat] = []
        var colorParts: [String] = []
        var inset = false
        for token in specCssTokens(layer) {
            if token.lowercased() == "inset" { inset = true; continue }
            if colorParts.isEmpty, let n = specShadowLength(token) { nums.append(n); continue }
            colorParts.append(token)
        }
        let color = colorParts.isEmpty ? Color.black.opacity(0.25) : Color(hex: colorParts.joined(separator: " "))
        out.append(SpecShadowParts(nums: nums, color: color, inset: inset))
    }
    return out
}

/// A spread ring: a `box-shadow` layer with no blur and no offset
/// (`0 0 0 2px <color>`), which is how the web draws a field's error ring
/// and a chip's selection ring (Vector #2619).
struct SpecRingLayer {
    var color: Color
    var width: CGFloat
    static let none = SpecRingLayer(color: .clear, width: 0)
}

/// The spread rings of a CSS `box-shadow`, in CSS order (the first is drawn
/// on top). An inset layer, one with blur or an offset, and a spread of 0
/// are not rings: the blurred and offset ones are `.shadow`s
/// (specParseBoxShadow), and SwiftUI cannot draw their spread.
func specParseBoxRings(_ value: Any?) -> [SpecRingLayer] {
    var out: [SpecRingLayer] = []
    for layer in specShadowLayers(value) {
        if layer.inset || layer.nums.count < 4 { continue }
        let n = layer.nums
        if n[0] != 0 || n[1] != 0 || n[2] != 0 || n[3] <= 0 { continue }
        out.append(SpecRingLayer(color: layer.color, width: n[3]))
    }
    return out
}

/// One ring around a box: a rounded rectangle stroked inward by `width`,
/// pushed out by `width`, so it lies wholly outside the box edge, follows its
/// corners (radius + width, as CSS rounds a spread) and takes no room. An
/// absent ring is a zero-width clear stroke: branchless, like specBorderAll.
private func specRingShape(_ ring: SpecRingLayer, radius: CGFloat) -> some View {
    let w = max(ring.width, 0)
    return RoundedRectangle(cornerRadius: max(radius, 0) + w)
        .strokeBorder(w > 0 ? ring.color : Color.clear, lineWidth: w)
        .padding(-w)
        .allowsHitTesting(false)
}

extension View {
    /// A block's `shadow:`, drawn around the box (Vector #2095).
    ///
    /// Over a COMPOSITING GROUP, so the box casts one shadow: `.shadow` on a
    /// stack is applied to every view in it, and each line of text on a card
    /// cast its own. The emitter puts this after the rounded clip, which
    /// would otherwise cut the shadow off at the box's edge.
    ///
    /// Branchless, with two layers always applied (an absent one is clear and
    /// zero-sized), for the reason `specBorderAll` gives: a conditional view
    /// per box doubles the subtree's generic type. Vector's two-layer tokens
    /// (`shadow.card-soft`, `shadow.modal`) fit; a third layer is dropped.
    ///
    /// SPREAD RINGS (`0 0 0 2px <color>`, Vector #2619) have no `.shadow`
    /// form, so they are drawn as outset strokes over the box, up to two
    /// (the color picker's white-then-blue ring is two), after the shadows so
    /// a ring casts none of its own. `radius` is the box's corner radius.
    func specBoxShadow(_ value: Any?, radius: CGFloat = 0) -> some View {
        let layers = specParseBoxShadow(value)
        let a = layers.count > 0 ? layers[0] : SpecShadowLayer.none
        let b = layers.count > 1 ? layers[1] : SpecShadowLayer.none
        let rings = specParseBoxRings(value)
        let r1 = rings.count > 0 ? rings[0] : SpecRingLayer.none
        let r2 = rings.count > 1 ? rings[1] : SpecRingLayer.none
        return self
            .compositingGroup()
            .shadow(color: a.color, radius: a.radius, x: a.x, y: a.y)
            .shadow(color: b.color, radius: b.radius, x: b.x, y: b.y)
            // CSS paints the first layer on top, so the second goes under.
            .overlay(specRingShape(r2, radius: radius))
            .overlay(specRingShape(r1, radius: radius))
    }
}

// MARK: - Font weight

/// A CSS font-weight, resolved at runtime for a `weight:` bound to state.
/// Keep in step with `swiftFontWeight` in ir-to-swift-ui.ts, which handles
/// the static case at compile time.
func specFontWeight(_ value: Any?) -> Font.Weight {
    let weight = specString(value).trimmingCharacters(in: .whitespaces).lowercased()
    switch weight {
    case "normal": return .regular
    case "bold", "bolder": return .bold
    case "lighter": return .light
    default: break
    }
    guard let n = Double(weight) else { return .regular }
    let steps: [Font.Weight] = [.ultraLight, .thin, .light, .regular, .medium, .semibold, .bold, .heavy, .black]
    let i = min(8, max(0, Int((n / 100).rounded()) - 1))
    return steps[i]
}

// MARK: - Badge & Alert helpers

// "success" draws as neutral (spec#440, Vector rule 74: a fine state is gray).
func specBadgeForeground(_ variant: String) -> Color {
    switch variant {
    case "warning": return .orange
    case "error": return .red
    case "info": return .blue
    default: return .secondary
    }
}

func specBadgeBackground(_ variant: String) -> Color {
    switch variant {
    case "warning": return .orange.opacity(0.12)
    case "error": return .red.opacity(0.12)
    case "info": return .blue.opacity(0.12)
    default: return Color(.tertiarySystemFill)
    }
}

/// An Alert's `tone` (info | success | warning | destructive) or a Toast's
/// `severity` (info | success | warning | error): destructive is error.
func specAlertIcon(_ severity: String) -> String {
    switch severity {
    case "error", "destructive": return "exclamationmark.triangle.fill"
    case "warning": return "exclamationmark.circle.fill"
    case "success": return "checkmark.circle.fill"
    default: return "info.circle.fill"
    }
}

func specAlertColor(_ severity: String) -> Color {
    switch severity {
    case "error", "destructive": return .red
    case "warning": return .orange
    case "success": return .green
    default: return .blue
    }
}

/// A Toast's or Snackbar's timer: `perform` runs `ms` after the banner
/// appears, and not at all if it goes away first (its `.task` is cancelled).
/// A banner shown again starts a new count, as the web's delay() does.
struct SpecAutoDismiss: ViewModifier {
    let ms: Double
    let perform: @MainActor () -> Void
    func body(content: Content) -> some View {
        content.task {
            guard ms > 0, !ms.isNaN, ms.isFinite else { return }
            try? await Task.sleep(nanoseconds: UInt64(ms * 1_000_000))
            if Task.isCancelled { return }
            await MainActor.run { perform() }
        }
    }
}

extension View {
    func specAutoDismiss(after ms: Any?, perform: @escaping @MainActor () -> Void) -> some View {
        modifier(SpecAutoDismiss(ms: specDouble(ms), perform: perform))
    }
}

// MARK: - ConfirmDialog with `loading` (Vector #2974)

/// A theme color by its `semantic.*` name without the prefix (`accent`,
/// `interactive`, `destructive`: the keys the theme registry holds), else
/// `fallback` when the app's theme has no such color.
func specThemeColor(_ key: String, _ fallback: Color) -> Color {
    if case .color(let c) = ThemeManager.shared.resolve(key) { return c }
    return fallback
}

/// A ConfirmDialog whose call site passes `loading`: a fitted bottom sheet
/// that stays up until the caller closes it. Apple's `.confirmationDialog`
/// (the shape a dialog without `loading` keeps) dismisses on every button,
/// so the W&B "Save your weight?" closed before its save began and showed
/// no "Saving…". This follows the web ConfirmDialog (ai-reference 1.67.55):
/// while `loading` both buttons are disabled, the confirm reads
/// `loadingLabel` beside a spinner, and a swipe cannot close it. A confirm
/// whose handler sets no loading closes the dialog itself, as the web does;
/// the check waits one main-actor turn, so the handler's Task runs first.
/// Cancel and a swipe run `on cancel` and close it. "Close" writes a
/// writable `open` false (`onClosed`) and hides the sheet locally, which is
/// the web's own `showing`, so an `open:` expression closes too.
struct SpecBusyConfirmDialog: View {
    let isPresented: Bool
    let title: String
    let message: String
    let confirmLabel: String
    let cancelLabel: String
    let loadingLabel: String
    let destructive: Bool
    let loading: Bool
    /// Cancel and the confirm side by side at equal width (I-9542), as the
    /// web's `largeButtons` row; off, the confirm stacks over Cancel.
    var largeButtons: Bool = false
    let isLoading: @MainActor () -> Bool
    let onConfirm: @MainActor () -> Void
    let onCancel: @MainActor () -> Void
    let onClosed: @MainActor () -> Void
    @State private var hidden = false

    var body: some View {
        Color.clear.frame(width: 0, height: 0)
            .sheet(isPresented: Binding(
                get: { isPresented && !hidden },
                set: { shown in if !shown && isPresented && !hidden { cancel() } }
            )) {
                SpecBusyConfirmPanel(title: title, message: message, confirmLabel: confirmLabel,
                                     cancelLabel: cancelLabel, loadingLabel: loadingLabel,
                                     destructive: destructive, loading: loading,
                                     largeButtons: largeButtons,
                                     confirm: confirm, cancel: cancel)
            }
            .onChange(of: isPresented) { _, now in if !now { hidden = false } }
    }

    private func close() {
        hidden = true
        onClosed()
    }

    private func cancel() {
        if isLoading() { return }
        onCancel()
        close()
    }

    private func confirm() {
        if isLoading() { return }
        onConfirm()
        Task { @MainActor in
            await Task.yield()
            if !isLoading() { close() }
        }
    }
}

/// The sheet's body: title, message, a full-width confirm over a full-width
/// Cancel, sized to its content; with `largeButtons`, Cancel on the left and
/// the confirm on the right in two equal halves of one row, as the web draws
/// them. The confirm is filled as the web's primary Button
/// (`semantic.interactive`), or its destructive one.
struct SpecBusyConfirmPanel: View {
    let title: String
    let message: String
    let confirmLabel: String
    let cancelLabel: String
    let loadingLabel: String
    let destructive: Bool
    let loading: Bool
    var largeButtons: Bool = false
    let confirm: @MainActor () -> Void
    let cancel: @MainActor () -> Void
    @State private var height: CGFloat = 0

    private var confirmText: String { loading && !loadingLabel.isEmpty ? loadingLabel : confirmLabel }

    var body: some View {
        VStack(spacing: 12) {
            Text(verbatim: title).font(.headline).multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            if !message.isEmpty {
                Text(verbatim: message).font(.subheadline).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Group {
                if largeButtons {
                    HStack(spacing: 8) {
                        cancelButton
                        confirmButton
                    }
                } else {
                    VStack(spacing: 8) {
                        confirmButton
                        cancelButton
                    }
                }
            }
            .controlSize(.large)
            .padding(.top, 4)
        }
        .padding(.horizontal, 20)
        .padding(.top, 28)
        .padding(.bottom, 12)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
            let next = ceil(h)
            if abs(next - height) >= 1 { height = next }
        }
        .presentationDetents(height > 0 ? [.height(height)] : [.medium])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(loading)
    }

    private var confirmButton: some View {
        Button(action: { confirm() }) {
            HStack(spacing: 8) {
                if loading { ProgressView().tint(.white) }
                // One line, shrunk to fit: beside Cancel at half width
                // (largeButtons), the spinner pushed "Deleting…" onto two.
                Text(verbatim: confirmText).fontWeight(.semibold)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity, minHeight: 30)
        }
        .buttonStyle(.borderedProminent)
        .tint(destructive ? specThemeColor("destructive", .red) : specThemeColor("interactive", .accentColor))
        // Busy, not disabled: a disabled prominent button is drawn
        // nearly blank (iOS 26), and "Saving…" must stay readable.
        // It takes no taps while loading, and confirm() refuses one.
        .allowsHitTesting(!loading)
        .opacity(loading ? 0.85 : 1)
        .accessibilityLabel(Text(verbatim: confirmText))
        .accessibilityAddTraits(loading ? .updatesFrequently : [])
    }

    private var cancelButton: some View {
        Button(action: { cancel() }) {
            Text(verbatim: cancelLabel).frame(maxWidth: .infinity, minHeight: 30)
        }
        .buttonStyle(.bordered)
        .disabled(loading)
    }
}

// MARK: - Snackbar (Vector #2973)

/// The web Snackbar's bar: rgb(30, 30, 30), 8 pt corners, the message in
/// white, `actionLabel` in white at semibold (the theme's accent may not read
/// on that ground) inside a 32 pt outline of 50% white with 8 pt corners, so
/// it reads as a button (spec#550), and a × at 70% white, with no outline,
/// unless `dismissible` is false. Both have a 44 pt touch box inside a bar no
/// taller than its text asks. No
/// severity icon: that is the Toast's look, which iOS drew here before.
struct SpecSnackbarBar: View {
    let message: String
    let actionLabel: String
    let dismissible: Bool
    let onAction: @MainActor () -> Void
    let onClose: @MainActor () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(verbatim: message).font(.subheadline).foregroundStyle(Color.white)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            if !actionLabel.isEmpty {
                Button(action: { onAction() }) {
                    Text(verbatim: actionLabel).font(.subheadline.weight(.semibold)).foregroundStyle(Color.white)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 32)
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.white.opacity(0.5), lineWidth: 1))
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
            }
            if dismissible {
                Button(action: { onClose() }) {
                    Text(verbatim: "\u{00D7}").font(.title3).foregroundStyle(Color.white.opacity(0.7))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Text(verbatim: "Close"))
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, dismissible || !actionLabel.isEmpty ? 6 : 16)
        .padding(.vertical, 2)
        .background(Color(red: 30 / 255, green: 30 / 255, blue: 30 / 255), in: RoundedRectangle(cornerRadius: 8))
        .shadow(color: .black.opacity(0.25), radius: 9, y: 6)
        .environment(\.colorScheme, .dark)
    }
}

/// A mounted Snackbar. It draws nothing where it is mounted: the bar goes in
/// a window of its own at the bottom of the screen, 16 pt above the tab bar
/// or the home indicator, as the web's is `position: fixed` 16px from the
/// bottom. A Snackbar can be mounted anywhere in a screen (a row, a sheet),
/// and no view there can reach the screen's bottom edge. One bar shows at a
/// time; the newest mounted one wins, and it leaves when it unmounts.
struct SpecSnackbar: View {
    let message: String
    let actionLabel: String
    var dismissible: Bool = true
    /// On a screen wider than the bar's 560 pt: in its middle, else at its leading side.
    var centered: Bool = false
    /// Points to leave free under the bar's usual place: an app's own tab bar.
    var above: Any? = 0
    let duration: Any?
    let onAction: @MainActor () -> Void
    let onClose: @MainActor () -> Void
    @State private var token = UUID()
    @State private var closed = false

    var body: some View {
        #if canImport(UIKit)
        Color.clear.frame(width: 0, height: 0)
            .onAppear { closed = false; publish() }
            .onChange(of: message) { _, _ in publish() }
            .onChange(of: actionLabel) { _, _ in publish() }
            .onChange(of: dismissible) { _, _ in publish() }
            .onChange(of: centered) { _, _ in publish() }
            .onChange(of: lift) { _, _ in publish() }
            .onDisappear { SpecSnackbarPresenter.hide(token) }
            .specAutoDismiss(after: duration) { close() }
        #else
        if !closed {
            bar.specAutoDismiss(after: duration) { close() }
        }
        #endif
    }

    private var bar: SpecSnackbarBar {
        SpecSnackbarBar(message: message, actionLabel: actionLabel, dismissible: dismissible,
                        onAction: { onAction(); close() }, onClose: { close() })
    }

    /// The web's doClose: the bar goes whether or not the caller listens,
    /// then `on close` runs (and the emitter's close writes `open` false).
    private func close() {
        if closed { return }
        closed = true
        #if canImport(UIKit)
        SpecSnackbarPresenter.hide(token)
        #endif
        onClose()
    }

    #if canImport(UIKit)
    private func publish() {
        if closed { return }
        SpecSnackbarPresenter.show(token, AnyView(bar), announce: message, align: centered ? .center : .leading, lift: lift)
    }
    private var lift: CGFloat { CGFloat(specDouble(above)) }
    #endif
}

#if canImport(UIKit)
/// The Snackbar's window: exactly the bar's frame, above the app's window
/// (sheets included), so the screen around it keeps its taps. A ToastHost's
/// cards use it too (bwoody77/menu#5).
@MainActor
enum SpecSnackbarPresenter {
    /// Where the bar sits across the screen.
    enum Align { case leading, center, trailing }

    private static var window: UIWindow?
    private static var host: UIHostingController<AnyView>?
    private static var owner: UUID?

    /// `maxWidth`: the bar's widest (the Snackbar's 560 pt; nil, the screen's
    /// width less 16 pt each side).
    static func show(_ id: UUID, _ bar: AnyView, announce: String, align: Align, lift: CGFloat, maxWidth: CGFloat? = 560) {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
        else { return }
        let fresh = owner != id || window?.isHidden != false
        owner = id
        let w: UIWindow
        if let existing = window, existing.windowScene === scene { w = existing } else {
            w = UIWindow(windowScene: scene)
            w.windowLevel = .normal + 1
            w.backgroundColor = .clear
            window = w
            host = nil
        }
        if let h = host { h.rootView = bar } else {
            let h = UIHostingController(rootView: bar)
            h.view.backgroundColor = .clear
            // Its window is made as tall as the screen, so the first bar was laid
            // out inside the screen's safe area and sat about 38 pt low, over the
            // tab bar (bwoody77/discgolf#21). The bar's window has no edge to avoid.
            h.safeAreaRegions = []
            host = h
            w.rootViewController = h
        }
        place(w, in: scene, align: align, lift: lift, maxWidth: maxWidth)
        w.isHidden = false
        if fresh {
            let reduce = UIAccessibility.isReduceMotionEnabled
            w.alpha = 0
            w.transform = reduce ? .identity : CGAffineTransform(translationX: 0, y: 24)
            UIView.animate(withDuration: 0.22) { w.alpha = 1; w.transform = .identity }
            UIAccessibility.post(notification: .announcement, argument: announce)
        }
    }

    static func hide(_ id: UUID) {
        guard owner == id, let w = window else { return }
        owner = nil
        UIView.animate(withDuration: 0.18, animations: { w.alpha = 0 }) { _ in
            if owner == nil { w.isHidden = true }
        }
    }

    /// 16 pt in from each side and 16 pt above whatever the bottom edge
    /// holds: a visible tab bar's top, else the safe area's bottom.
    private static func place(_ w: UIWindow, in scene: UIWindowScene, align: Align, lift: CGFloat, maxWidth: CGFloat?) {
        guard let h = host else { return }
        let appWindow = scene.windows.first(where: { $0.isKeyWindow && $0 !== w })
            ?? scene.windows.first(where: { $0 !== w && !$0.isHidden && $0.windowLevel == .normal })
        let screen = appWindow?.bounds ?? scene.screen.bounds
        var floor = screen.maxY - (appWindow?.safeAreaInsets.bottom ?? 0)
        if let root = appWindow, let bar = visibleTabBar(in: root) {
            floor = min(floor, bar.convert(bar.bounds, to: root).minY)
        }
        let width = min(screen.width - 32, maxWidth ?? .greatestFiniteMagnitude)
        let size = h.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
        let height = max(ceil(size.height), 44)
        let x: CGFloat
        switch align {
        case .leading: x = screen.minX + 16
        case .center: x = screen.midX - width / 2
        case .trailing: x = screen.maxX - 16 - width
        }
        w.frame = CGRect(x: x, y: floor - 16 - lift - height, width: width, height: height)
    }

    private static func visibleTabBar(in v: UIView) -> UITabBar? {
        if let bar = v as? UITabBar, bar.window != nil, !bar.isHidden, bar.alpha > 0.01, bar.bounds.height > 0 {
            return bar
        }
        for sub in v.subviews where !sub.isHidden {
            if let bar = visibleTabBar(in: sub) { return bar }
        }
        return nil
    }
}
#endif

/// A ToastHost's card (toast.spec's ToastCard): the tone's icon, the message
/// and its detail line, the action and a ✕, on the tone's tint.
struct SpecToastCard: View {
    let message: String
    let detail: String
    let severity: String
    let actionLabel: String
    let onAction: @MainActor () -> Void
    let onDismiss: @MainActor () -> Void

    /// The web's semantic colours: background, border and text.
    private var tone: (bg: Color, border: Color, fg: Color, icon: String) {
        switch severity {
        case "success": return (Color(hex: "#ecfdf5"), Color(hex: "#10b981"), Color(hex: "#047857"), "checkmark")
        case "error": return (Color(hex: "#fef2f2"), Color(hex: "#dc2626"), Color(hex: "#b91c1c"), "exclamationmark.triangle")
        case "warning": return (Color(hex: "#fffbeb"), Color(hex: "#f59e0b"), Color(hex: "#b45309"), "exclamationmark.triangle")
        default: return (Color(hex: "#eff6ff"), Color(hex: "#3fa1ff"), Color(hex: "#1d4ed8"), "info.circle")
        }
    }

    var body: some View {
        let t = tone
        HStack(spacing: 12) {
            Image(systemName: t.icon).font(.subheadline.weight(.semibold)).foregroundStyle(t.fg)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: message).font(.subheadline.weight(.semibold)).foregroundStyle(t.fg)
                    .fixedSize(horizontal: false, vertical: true)
                if !detail.isEmpty {
                    Text(verbatim: detail).font(.caption).foregroundStyle(t.fg)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !actionLabel.isEmpty {
                Button(action: { onAction() }) {
                    Text(verbatim: actionLabel).font(.subheadline.weight(.semibold)).foregroundStyle(Color.primary)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 32)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.black.opacity(0.15), lineWidth: 1))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
            }
            Button(action: { onDismiss() }) {
                Image(systemName: "xmark").font(.footnote.weight(.semibold)).foregroundStyle(t.fg.opacity(0.8))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(Text(verbatim: "Dismiss"))
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .padding(.vertical, 4)
        .background(t.bg, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(t.border, lineWidth: 1))
        .shadow(color: Color(red: 14 / 255, green: 22 / 255, blue: 38 / 255).opacity(0.16), radius: 12, y: 8)
        .environment(\.colorScheme, .light)
    }
}

/// A ToastHost's cards, newest last, 8 pt apart.
struct SpecToastStack: View {
    let items: [[String: Any]]
    let onAction: @MainActor (String) -> Void
    let onDismiss: @MainActor (String) -> Void

    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, t in
                let id = specString(t["id"] ?? "")
                SpecToastCard(message: specString(t["message"] ?? ""), detail: specString(t["detail"] ?? ""),
                              severity: specString(t["severity"] ?? "info"), actionLabel: specString(t["actionLabel"] ?? ""),
                              onAction: { onAction(id) }, onDismiss: { onDismiss(id) })
            }
        }
    }
}

/// ToastHost (toast.spec) on iOS (bwoody77/menu#5). The web's host is a
/// `position: fixed` stack at the bottom of the window; mounted inside a page
/// here, its body drew the cards in the page's flow. This draws nothing where
/// it is mounted and puts the cards in the Snackbar's window, above the tab
/// bar or the home indicator, `liftAbove` higher: across the screen for
/// 'wide', else at most 400 pt at the right (or the left). As on the web,
/// `message` is one card with id 'single', else `toasts` ({ id, message,
/// detail, severity, actionLabel }); the action and the ✕ raise `action` and
/// `dismiss` with the card's id, and the page clears the message.
struct SpecToastHost: View {
    var message: Any? = ""
    var detail: Any? = ""
    var severity: Any? = "info"
    var toasts: Any? = nil
    var liftAbove: Any? = 0
    var anchor: Any? = "right"
    var actionLabel: Any? = ""
    var onDispatch: ((Any?, Any?) -> Void)? = nil
    @State private var token = UUID()

    private var items: [[String: Any]] {
        let m = specString(_unwrapOptional(message) ?? "")
        if !m.isEmpty {
            return [["id": "single", "message": m, "detail": specString(_unwrapOptional(detail) ?? ""),
                     "severity": specString(_unwrapOptional(severity) ?? "info"),
                     "actionLabel": specString(_unwrapOptional(actionLabel) ?? "")]]
        }
        return specArr(toasts).compactMap { $0 as? [String: Any] }
    }

    /// What a redraw is keyed on: the cards' words, the anchor and the lift.
    private var key: String {
        items.map { t in ["id", "message", "detail", "severity", "actionLabel"].map { specString(t[$0] ?? "") }.joined(separator: "\u{1F}") }
            .joined(separator: "\u{1E}") + "|" + specString(_unwrapOptional(anchor) ?? "") + "|" + specString(_unwrapOptional(liftAbove) ?? 0)
    }

    private var stack: SpecToastStack {
        SpecToastStack(items: items,
                       onAction: { id in onDispatch?("action", [id] as [Any]) },
                       onDismiss: { id in onDispatch?("dismiss", [id] as [Any]) })
    }

    var body: some View {
        #if canImport(UIKit)
        Color.clear.frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .onAppear { publish() }
            .onChange(of: key) { _, _ in publish() }
            .onDisappear { SpecSnackbarPresenter.hide(token) }
        #else
        stack
        #endif
    }

    #if canImport(UIKit)
    private func publish() {
        let shown = items
        if shown.isEmpty { SpecSnackbarPresenter.hide(token); return }
        let a = specString(_unwrapOptional(anchor) ?? "right")
        SpecSnackbarPresenter.show(token, AnyView(stack), announce: specString(shown[0]["message"] ?? ""),
                                   align: a == "left" || a == "wide" ? .leading : .trailing,
                                   lift: CGFloat(specDouble(liftAbove)), maxWidth: a == "wide" ? nil : 400)
    }
    #endif
}

// MARK: - Native Status/Priority Pills

// MARK: - Icon Mapping (Lucide → SF Symbols)

/// The keyboard for a BOUND `inputMode:` (the web attribute's words), resolved
/// at runtime: numeric → the digits pad, decimal → digits with a point, tel →
/// the phone pad, email / url their keyboards, anything else the default.
#if canImport(UIKit)
func specKeyboardType(_ mode: Any?) -> UIKeyboardType {
    switch specString(_unwrapOptional(mode) ?? "") {
    case "numeric": return .numberPad
    case "decimal": return .decimalPad
    case "tel": return .phonePad
    case "email": return .emailAddress
    case "url": return .URL
    default: return .default
    }
}
#endif

#if canImport(UIKit)
/// A text field whose keystrokes stay LOCAL until typing pauses (150 ms) or
/// the field loses focus; then the binding is written once. Every emitted
/// field used to write the ViewModel on each keystroke, and a ViewModel is
/// one ObservableObject for the whole surface, so a keystroke re-evaluated a
/// 3,000-line screen and the keyboard lagged behind the thumb (the shop app's
/// squawk findings, on the phone, 2026-10-15). A Done sits above the keyboard:
/// the number pads have no Return, and a multi-line field's Return is a newline.
///
/// The debounce is the keyboard's, not the author's: an external write while
/// the field is NOT focused replaces the buffer at once, and losing focus
/// flushes before anything reads the value.
/// A text field's async per-keystroke handler, in keystroke order (Vector
/// #1881). The emitter used to start a bare Task per write, and unstructured
/// Tasks do not start in the order they were made, so an earlier keystroke's
/// handler could run last and write the older text back (the flight-school
/// Users search ended on "greg@s" after "greg@skyline" was typed). Here each
/// field (owner + call site) runs one handler at a time, and a run that a newer
/// keystroke overtook before it began is dropped: the newest text is always the
/// last one handled.
@MainActor enum SpecLatestRuns {
    static var gen: [String: Int] = [:]
    static var tail: [String: Task<Void, Never>] = [:]
}

@MainActor func specLatest(_ owner: AnyObject, file: StaticString = #fileID, line: UInt = #line, column: UInt = #column, _ run: @escaping @MainActor () async -> Void) {
    let key = "\(ObjectIdentifier(owner).hashValue):\(file):\(line):\(column)"
    let g = (SpecLatestRuns.gen[key] ?? 0) + 1
    SpecLatestRuns.gen[key] = g
    let prev = SpecLatestRuns.tail[key]
    SpecLatestRuns.tail[key] = Task { @MainActor in
        _ = await prev?.value
        guard SpecLatestRuns.gen[key] == g else { return }
        await run()
        // The newest run finished and every older one was before it: forget the field.
        if SpecLatestRuns.gen[key] == g { SpecLatestRuns.gen[key] = nil; SpecLatestRuns.tail[key] = nil }
    }
}

/// The text field holding focus, as a way to blur it before a tap's click
/// (Vector #2696). A SwiftUI Button takes no focus, so a tap on one left the
/// field focused and its `on change` waited for a later blur, after the click
/// had read the old value. Now a tap blurs it first: the field commits, its
/// blur runs, and the click after them, as the web's press blurs the input
/// before `click` and Android's SpecFocusedField does (InputCommit.kt, #2663).
/// [owner] is the field's own identity, so a field that blurs after another
/// took focus forgets nothing.
@MainActor enum SpecFocusedField {
    private static var owner: UUID?
    private static var blurIt: (() -> Bool)?

    static func focused(_ owner: UUID, blur: @escaping () -> Bool) { self.owner = owner; blurIt = blur }

    static func blurred(_ owner: UUID) { if self.owner == owner { self.owner = nil; blurIt = nil } }

    /// Blurs the focused field now. True when that queued a handler (its
    /// change or blur), which runs a beat later (SpecTextField.commit).
    static func blur() -> Bool {
        guard let b = blurIt else { return false }
        owner = nil; blurIt = nil
        return b()
    }
}

/// A tap's click (a Button's action, a clicked block's): the focused field
/// blurs first, and when that queued its change or blur the click runs after
/// them, on the same beat's delay, so it reads what they wrote (Vector #2696).
/// With no field focused, or one with nothing to say, the click runs at once.
@MainActor func specClick(_ run: @escaping () -> Void) {
    if SpecFocusedField.blur() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { run() }
    } else {
        run()
    }
}

/// A screen sheet's swipe-down dismiss (Vector #2755): the focused field
/// commits first, as for a tap (specClick), but a turn of the run loop LATER.
/// The sheet's binding is set from inside SwiftUI's own sheet update, and the
/// blur dismisses the keyboard, whose layout re-enters that update: run there,
/// it crashed the app with an exclusivity fault in SheetBridge (measured on
/// the simulator, Mx's Report Squawk sheet, 2026-10-27).
@MainActor func specSheetDismiss(_ run: @escaping () -> Void) {
    DispatchQueue.main.async { specClick(run) }
}

/// Which value a text field keeps when its binding moves under it (Vector
/// #6630). The field writes what the user types to its binding a beat later
/// (SpecTextField.deferWrite), and a page that hands the text back as a prop
/// (the registry TextInput inside a component: `TextInput(value: text)` with
/// `on change(v): emit("change", v)`) echoes EVERY one of those writes back,
/// through its parent and its own prop re-sync, some of them after the next
/// write. The field adopted any binding value that arrived with no write in
/// flight, so an echo of "96" landing after "96.2" was written put "96" in the
/// box and wrote it back: the crew app's engine report filed Ng 96.2 as 96.
///
/// So a value this field itself wrote a moment ago, other than its newest
/// write, is a stale echo and is never shown. Anything else still lands: a
/// value the page sets (a stepper's +/-, a reset) is not one the field just
/// wrote, and an old write is forgotten after `window` seconds, so a page that
/// later sets the box back to an earlier text is obeyed.
struct SpecFieldEcho {
    var window: Double = 1.5
    /// What the field wrote, oldest first, with when.
    private(set) var sent: [(text: String, at: Double)] = []

    mutating func wrote(_ text: String, at now: Double) {
        sent.removeAll { now - $0.at > window || $0.text == text }
        sent.append((text, now))
    }

    /// True when `text`, arriving now on the binding, is an echo of an older
    /// write of this field's, to be ignored.
    mutating func isStale(_ text: String, at now: Double) -> Bool {
        sent.removeAll { now - $0.at > window }
        guard let i = sent.lastIndex(where: { $0.text == text }) else { return false }
        return i < sent.count - 1
    }

    /// The page set the text itself: earlier writes no longer say anything.
    mutating func reset() { sent.removeAll() }
}

struct SpecTextField: View {
    let placeholder: String
    @Binding var text: String
    let autofocus: Bool
    let selectTail: Bool
    let onBlur: (() -> Void)?
    let onCommit: ((String) -> Void)?
    let maxLength: Int?
    /// `enterKeyHint: "next"` (bwoody77/discgolf#116): the bar over the keyboard
    /// shows Next beside Done, and a text keyboard's return key says Next.
    /// Either moves the cursor to the next text field (SpecKeyboardDone.focusNext).
    let nextKey: Bool
    @State private var local: String = ""
    @State private var seeded = false
    @State private var pending: Task<Void, Never>? = nil
    /// The text at the last commit, at focus, or as the page last set it.
    @State private var commitBase: String = ""
    /// This field's name in SpecFocusedField, and whether a tap's blur has
    /// already run its blur, so the focus edge that follows does not run it twice.
    @State private var focusId = UUID()
    @State private var blurRan = false
    @State private var echo = SpecFieldEcho()
    @FocusState private var focused: Bool

    init(_ placeholder: String, text: Binding<String>, autofocus: Bool = false, selectTail: Bool = false, maxLength: Int? = nil, onBlur: (() -> Void)? = nil, onCommit: ((String) -> Void)? = nil, nextKey: Bool = false) {
        self.placeholder = placeholder
        self._text = text
        self.autofocus = autofocus
        self.selectTail = selectTail
        self.maxLength = maxLength
        self.onBlur = onBlur
        self.onCommit = onCommit
        self.nextKey = nextKey
    }

    // `maxLength:` (Vector #1441): the web input refuses the 11th character of
    // a 10-character field; here the edit lands and is cut back before it is
    // written, so the box never keeps it and the signal never holds it. A
    // negative cap is the DOM's "no limit".
    private func clipped(_ v: String) -> String {
        if let m = maxLength, m >= 0, v.count > m { return String(v.prefix(m)) }
        return v
    }

    // `on blur` (Vector #980: TimeField commits a typed time on blur). On the
    // web the input event lands before blur and both are synchronous; here
    // flush() has just written the text, and a component reading it back as a
    // PROP sees it only once SwiftUI re-renders that component. So the blur
    // runs a beat later, after the write has reached the props it reads.
    @discardableResult
    private func blurred() -> Bool {
        guard let onBlur else { return false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { onBlur() }
        return true
    }

    // `on change` (Vector #1954): the web fires it when the user COMMITS the
    // text, Return or focus leaving, and only when it moved since the last
    // commit; `on input` is the per-keystroke one, and runs from the Binding's
    // setter. Android's SpecCommitGate (InputCommit.kt) is the same rule. A
    // beat later, like the blur, so a component reading the value back as a
    // prop sees it; and before the blur, as on the web.
    @discardableResult
    private func commit() -> Bool {
        guard let onCommit else { return false }
        flush()
        if local == commitBase { return false }
        commitBase = local
        let v = local
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { onCommit(v) }
        return true
    }

    // A tap's blur (SpecFocusedField): commit and blur now, then give up the
    // keyboard. The focus edge that follows finds nothing left to commit, and
    // blurRan keeps it from running `on blur` again.
    private func blurForTap() -> Bool {
        flush()
        let changed = commit()
        let told = blurred()
        blurRan = true
        SpecKeyboardDone.dismiss()
        return changed || told
    }

    private func focusMoved(_ f: Bool) {
        if f {
            commitBase = local
            blurRan = false
            SpecFocusedField.focused(focusId) { blurForTap() }
            SpecKeyboardDone.fieldFocused(focusId, next: nextKey)
            if selectTail { SpecTailSelect.arm() }
            return
        }
        SpecFocusedField.blurred(focusId)
        flush(); commit()
        if blurRan { blurRan = false } else { blurred() }
        SpecKeyboardDone.fieldBlurred(focusId)
    }

    var body: some View {
        TextField(placeholder, text: $local)
            .focused($focused)
            .onAppear { if !seeded { local = text; commitBase = text; seeded = true }; SpecKeyboardDone.install(); if autofocus { focused = true } }
            .onSubmit { commit(); if nextKey { SpecKeyboardDone.focusNext() } }
            // While focused, a change to `text` is usually the echo of this
            // field's own deferred write and must not stomp newer keystrokes.
            // But one that arrives with NO write in flight came from somewhere
            // else — a stepper's +/- (Vector's W&B weight pad, #832) — and
            // ignoring it left the field showing 0 under a seat that read 10.
            // A value the page sets is never a change (commitBase).
            //
            // And a value this field wrote, older than its newest write, is
            // that echo arriving late (#6630: "96" after "96.2"): never shown.
            .onChange(of: text) { v in
                if v == local || echo.isStale(v, at: ProcessInfo.processInfo.systemUptime) { return }
                if !focused || pending == nil { echo.reset(); local = v; commitBase = v }
            }
            .onChange(of: local) { v in
                // The box took the binding's own value: nothing to write, and
                // a write still waiting holds older text (#6630).
                if v == text { pending?.cancel(); pending = nil; return }
                // Only what the user types: the web leaves a longer value the
                // page itself sets alone, and so does this.
                let c = focused ? clipped(v) : v
                if c != v { local = c; return }
                deferWrite(v)
            }
            .onChange(of: focused) { f in focusMoved(f) }
            .onChange(of: autofocus) { f in if f { focused = true } }
            .onChange(of: nextKey) { n in if focused { SpecKeyboardDone.fieldFocused(focusId, next: n) } }
            // A field that goes away focused (its sheet closed) is no one's to
            // blur, but its last keystrokes, still in the write's 150 ms
            // debounce, are written: a sheet swiped away a beat after typing
            // keeps what was typed (Vector #2755).
            .onDisappear { if pending != nil { flush() }; SpecFocusedField.blurred(focusId) }
            .onDisappear { SpecKeyboardDone.fieldBlurred(focusId) }
            // The box around it (`data-field:`) focuses it for focusFormField (spec#427).
            .specFormFieldControl { focused = true }
    }

    private func deferWrite(_ v: String) {
        pending?.cancel()
        pending = Task {
            try? await Task.sleep(nanoseconds: 150_000_000)
            if Task.isCancelled { return }
            await MainActor.run { if text != v { send(v) }; pending = nil }
        }
    }

    private func flush() {
        pending?.cancel()
        pending = nil
        if text != local { send(local) }
    }

    private func send(_ v: String) {
        echo.wrote(v, at: ProcessInfo.processInfo.systemUptime)
        text = v
    }
}

/// The registry TextInput's adornments (spec#499, spec#500): the leading
/// `icon` and the `prefix` before the field, the `suffix`, the `trailingIcon`
/// and the `unit` segment after it, all inside the box they share, in the
/// web's order. The system's rounded style boxes the field alone, so the box
/// is drawn here to the same measure: a hairline of the label color at a
/// fifth, 34 high, a faint gray when disabled. A blank icon name or an empty
/// text draws nothing, as on the web. A tap anywhere in the box starts the
/// edit, as the web's <label> around its input does.
///
/// The field keeps ONE place in the view tree whatever the adornments hold: a
/// bound suffix that appears as the user types must not swap the field for a
/// new one, which would drop the focus and the keyboard. So a bound adornment
/// with nothing to say still draws this box (to the system field's measure);
/// the compiler leaves the modifier off when every adornment is a blank literal.
///
/// `editor` is the textarea (SpecTextEditor), fixed per call site: its call
/// site draws the box, so this only sets the adornments beside the editor, at
/// its first line.
private struct SpecFieldAdornments: ViewModifier {
    let icon: String
    let prefix: String
    let suffix: String
    let trailingIcon: String
    let unit: String
    let editor: Bool
    @FocusState private var focused: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.displayScale) private var displayScale

    private static func blank(_ name: String) -> Bool { name.trimmingCharacters(in: .whitespaces).isEmpty }
    private var hairline: CGFloat { 1 / max(displayScale, 1) }

    /// An icon at the web's 16 and tertiary gray; decorative, as the web's
    /// unlabelled svg is (aria-hidden).
    @ViewBuilder private func glyph(_ name: String) -> some View {
        if !Self.blank(name) {
            Image(systemName: specIconName(name))
                .font(.system(size: 16))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private func words(_ s: String) -> some View {
        if !s.isEmpty {
            Text(s).foregroundStyle(.secondary).lineLimit(1).fixedSize(horizontal: true, vertical: false)
        }
    }

    /// The unit: its own segment at the right edge, behind a full-height
    /// divider, in the web's body-sm-strong. It shows whatever the field holds.
    @ViewBuilder private var unitSegment: some View {
        if !unit.isEmpty {
            Rectangle().fill(Color.primary.opacity(0.2)).frame(width: hairline)
            Text(unit)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 8)
        }
    }

    func body(content: Content) -> some View {
        if editor {
            HStack(alignment: .top, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    glyph(icon)
                    words(prefix)
                }
                .padding(.leading, Self.blank(icon) && prefix.isEmpty ? 0 : 8)
                .padding(.top, 8)
                content
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    words(suffix)
                    glyph(trailingIcon)
                }
                .padding(.trailing, suffix.isEmpty && Self.blank(trailingIcon) ? 0 : 8)
                .padding(.top, 8)
                unitSegment
            }
            .fixedSize(horizontal: false, vertical: true)
        } else {
            HStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    glyph(icon)
                    words(prefix)
                    content.textFieldStyle(.plain).focused($focused)
                    words(suffix)
                    glyph(trailingIcon)
                }
                .frame(minHeight: 22)
                .padding(.horizontal, 7)
                .padding(.vertical, 6)
                unitSegment
            }
            .fixedSize(horizontal: false, vertical: true)
            .background(Color.primary.opacity(isEnabled ? 0 : 0.02), in: RoundedRectangle(cornerRadius: 6))
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.primary.opacity(0.2), lineWidth: hairline))
            .contentShape(Rectangle())
            .onTapGesture { focused = true }
        }
    }
}

extension View {
    /// Each argument a String or a bound value; nil (the call site passed
    /// nothing) and "" both draw nothing.
    func specFieldAdornments(icon: Any? = nil, prefix: Any? = nil, suffix: Any? = nil, trailingIcon: Any? = nil, unit: Any? = nil, editor: Bool = false) -> some View {
        let s = { (v: Any?) in specString(_unwrapOptional(v) ?? "") }
        return modifier(SpecFieldAdornments(icon: s(icon), prefix: s(prefix), suffix: s(suffix), trailingIcon: s(trailingIcon), unit: s(unit), editor: editor))
    }
}

/// The editable tail of a reading: the ones digit, the point and every
/// decimal ("3225.4" → the "5.4"). The web's computeTailRange, in UTF-16
/// offsets (what UITextInput counts).
func specTailRange(_ s: String) -> (Int, Int) {
    let u = Array(s.utf16)
    let len = u.count
    let dot = u.firstIndex(of: 46)
    let tail = 1 + (dot != nil ? 1 + (len - dot! - 1) : 0)
    return (max(0, len - tail), len)
}

/// `data-select-tail:` on iOS (2026-10-18): the field gained focus, so once
/// UIKit has placed the caret from the tap, select the tail on whatever holds
/// the keyboard. Through UITextInput, not a UITextField cast — the class
/// behind a SwiftUI field is the platform's business (see SpecKeyboardDone).
/// A re-tap inside an already-focused field does not re-arm, so a caret the
/// user places by hand is kept.
enum SpecTailSelect {
    static func arm() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            guard let r = SpecKeyboardDone.currentResponder() as? UITextInput,
                  let all = r.textRange(from: r.beginningOfDocument, to: r.endOfDocument),
                  let s = r.text(in: all), !s.isEmpty else { return }
            let (a, b) = specTailRange(s)
            guard let from = r.position(from: r.beginningOfDocument, offset: a),
                  let to = r.position(from: r.beginningOfDocument, offset: b) else { return }
            r.selectedTextRange = r.textRange(from: from, to: to)
        }
    }
}

/// The Done above every keyboard, hung on the UIKit responder itself
/// (2026-10-15, the third attempt). SwiftUI's keyboard toolbar came and went
/// by screen — a TabView hid it, a hidden navigation bar hid it, an
/// `if focused` inside it hid it — and the UI test that said it was there reads
/// the accessibility tree, which reports a button the screen never drew. So
/// when a keyboard rises this finds the first responder and gives it an
/// accessory bar. A responder that is neither a UITextField nor a UITextView
/// (the class behind a SwiftUI field is the platform's business, and the
/// earlier UIKit attempt died on exactly that cast without saying so) gets the
/// same bar in a window of its own, parked on the keyboard's top edge, so no
/// screen can open a keyboard with no way to close it. Installed once, by the
/// first field that appears; the responder's class chain goes to the unified
/// log so the next reader can see what the platform handed us.
enum SpecKeyboardDone {
    private static var installed = false
    private static weak var current: UIResponder?
    private static var floating: UIWindow?
    /// The field focused now, and whether it asked for Next (`enterKeyHint:
    /// "next"`, bwoody77/discgolf#116). SwiftUI's focus edge and UIKit's
    /// editing notification arrive in either order, so both read this and the
    /// bar is redrawn from whichever comes last.
    private static var nextOwner: UUID? = nil
    private static var nextWanted = false
    /// The view that last began editing: a return key's submit may already have
    /// resigned it when Next asks where it was.
    private static weak var lastEditing: UIView?
    private static let log = Logger(subsystem: "spec.runtime", category: "keyboard")

    static func install() {
        if installed { return }
        installed = true
        NSLog("SpecKeyboardDone: installed")
        let nc = NotificationCenter.default
        // A UIKit field says when editing begins, keyboard or not (a hardware
        // keyboard keeps the software one off-screen and the show notification
        // with it — which is how the simulator hid the earlier attempt).
        nc.addObserver(forName: UITextField.textDidBeginEditingNotification, object: nil, queue: .main) { n in began(n.object as? UIResponder) }
        nc.addObserver(forName: UITextView.textDidBeginEditingNotification, object: nil, queue: .main) { n in began(n.object as? UIResponder) }
        nc.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: .main) { n in attach(n) }
        nc.addObserver(forName: UIResponder.keyboardDidShowNotification, object: nil, queue: .main) { n in attach(n) }
        nc.addObserver(forName: UIResponder.keyboardWillHideNotification, object: nil, queue: .main) { _ in floating?.isHidden = true }
        // The floating bar also goes when editing ENDS or the keyboard is
        // gone, whichever notification arrives: measured 2026-10-16 in the
        // shop app's Report squawk sheet, the bar outlived the keyboard and
        // sat over the sheet's Save button, taking its taps.
        nc.addObserver(forName: UIResponder.keyboardDidHideNotification, object: nil, queue: .main) { _ in floating?.isHidden = true }
        nc.addObserver(forName: UITextField.textDidEndEditingNotification, object: nil, queue: .main) { _ in floating?.isHidden = true }
        nc.addObserver(forName: UITextView.textDidEndEditingNotification, object: nil, queue: .main) { _ in floating?.isHidden = true }
    }

    /// Resigns whatever holds the keyboard; SwiftUI's FocusState follows, and
    /// the field's local buffer flushes on that edge.
    static func dismiss() {
        floating?.isHidden = true
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    static func currentResponder() -> UIResponder? { firstResponder() }

    private static func firstResponder() -> UIResponder? {
        current = nil
        UIApplication.shared.sendAction(#selector(UIResponder.spec_reportFirstResponder(_:)), to: nil, from: nil, for: nil)
        return current
    }

    fileprivate static func report(_ r: UIResponder) { current = r }

    private static func makeBar(width: CGFloat) -> SpecDoneBar {
        let bar = SpecDoneBar(frame: CGRect(x: 0, y: 0, width: width, height: 44))
        fill(bar)
        bar.sizeToFit()
        return bar
    }

    /// Done, and Next before it while the focused field asked for Next. A
    /// field that did not ask gets the bar it always had: Done alone.
    private static func fill(_ bar: SpecDoneBar) {
        if bar.showsNext == nextWanted && bar.items?.isEmpty == false { return }
        bar.showsNext = nextWanted
        var items = [UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)]
        if nextWanted { items.append(UIBarButtonItem(title: "Next", image: nil, primaryAction: UIAction { _ in focusNext() })) }
        items.append(UIBarButtonItem(title: "Done", image: nil, primaryAction: UIAction { _ in dismiss() }))
        bar.setItems(items, animated: false)
    }

    /// A SpecTextField took the focus; [next] is its `enterKeyHint == "next"`.
    static func fieldFocused(_ id: UUID, next: Bool) {
        nextOwner = id
        nextWanted = next
        refreshBar()
    }

    /// A SpecTextField lost the focus. Only the owner's leaving clears Next:
    /// the next field's focus edge may already have arrived.
    static func fieldBlurred(_ id: UUID) {
        guard nextOwner == id else { return }
        nextOwner = nil
        nextWanted = false
        refreshBar()
    }

    /// Redraws the bar on whatever holds the keyboard, and the floating one.
    private static func refreshBar() {
        if let v = firstResponder() as? UIView {
            if let tf = v as? UITextField, let bar = tf.inputAccessoryView as? SpecDoneBar { fill(bar) }
            if let tv = v as? UITextView, let bar = tv.inputAccessoryView as? SpecDoneBar { fill(bar) }
        }
        if let host = floating?.rootViewController?.view {
            for case let bar as SpecDoneBar in host.subviews { fill(bar) }
        }
    }

    /// Next: the cursor moves to the text field after this one in the view
    /// tree's order, which is the page's own order, as the web's is document
    /// order (a two-column list reads down the first column, then the
    /// second), skipping buttons, chips and any field that is hidden or
    /// disabled, and the keyboard stays up. With none after it the keyboard
    /// closes, as Done. Only fields in the same window count, so a sheet's
    /// field never moves to the page behind it.
    static func focusNext() {
        guard let from = (firstResponder() as? UIView) ?? lastEditing, let window = from.window else { dismiss(); return }
        var fields: [UIView] = []
        collectFields(window, into: &fields)
        var best: (view: UIView, at: CGRect)? = nil
        if let i = fields.firstIndex(where: { $0 === from }) {
            if i + 1 < fields.count { best = (fields[i + 1], .zero) }
        } else {
            // A field no longer in the tree's walk (hidden as it resigned): the
            // nearest after it on screen.
            let here = from.convert(from.bounds, to: window)
            for f in fields {
                let r = f.convert(f.bounds, to: window)
                if !specReadsBefore(here, r) { continue }
                if best == nil || specReadsBefore(r, best!.at) { best = (f, r) }
            }
        }
        guard let next = best?.view else { dismiss(); return }
        next.becomeFirstResponder()
        // Into view above the keyboard: the nearest scroll view brings the
        // box, with a little room around it, inside its visible part.
        DispatchQueue.main.async {
            var sv: UIView? = next.superview
            while let s = sv, !(s is UIScrollView) { sv = s.superview }
            guard let scroll = sv as? UIScrollView else { return }
            scroll.scrollRectToVisible(next.convert(next.bounds.insetBy(dx: 0, dy: -24), to: scroll), animated: true)
        }
    }

    /// The text fields in [v] a person can type into, in the tree's order.
    private static func collectFields(_ v: UIView, into out: inout [UIView]) {
        if v.isHidden || v.alpha < 0.01 || !v.isUserInteractionEnabled { return }
        if let tf = v as? UITextField { if tf.isEnabled { out.append(tf) }; return }
        if let tv = v as? UITextView { if tv.isEditable { out.append(tv) }; return }
        for s in v.subviews { collectFields(s, into: &out) }
    }

    private static func describe(_ r: UIResponder) -> String {
        var names: [String] = []
        var x: UIResponder? = r
        while let v = x, names.count < 5 { names.append(String(describing: type(of: v))); x = v.next }
        return names.joined(separator: " > ")
    }

    /// Hangs the bar on a UIKit text field or text view; false for any other
    /// responder, which the keyboard path then covers with the floating bar.
    @discardableResult
    private static func hang(on r: UIResponder) -> Bool {
        let width = (r as? UIView)?.window?.bounds.width ?? UIScreen.main.bounds.width
        if let v = r as? UIView { lastEditing = v }
        if let tf = r as? UITextField {
            if let bar = tf.inputAccessoryView as? SpecDoneBar { fill(bar) }
            else { tf.inputAccessoryView = makeBar(width: width); tf.reloadInputViews() }
            floating?.isHidden = true
            return true
        }
        if let tv = r as? UITextView {
            if let bar = tv.inputAccessoryView as? SpecDoneBar { fill(bar) }
            else { tv.inputAccessoryView = makeBar(width: width); tv.reloadInputViews() }
            floating?.isHidden = true
            return true
        }
        return false
    }

    private static func began(_ r: UIResponder?) {
        guard let r else { return }
        NSLog("SpecKeyboardDone: editing began in %@", describe(r))
        log.fault("SpecKeyboardDone: editing began in \(describe(r), privacy: .public)")
        hang(on: r)
    }

    private static func attach(_ n: Notification) {
        guard let r = firstResponder() else {
            NSLog("SpecKeyboardDone: a keyboard rose with no first responder")
            log.fault("SpecKeyboardDone: a keyboard rose with no first responder")
            return
        }
        NSLog("SpecKeyboardDone: keyboard %@ for %@", n.name.rawValue, describe(r))
        log.fault("SpecKeyboardDone: keyboard \(n.name.rawValue, privacy: .public) for \(describe(r), privacy: .public)")
        if hang(on: r) { return }
        guard let kb = (n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue,
              kb.height > 0, kb.minY < UIScreen.main.bounds.height else { return }
        showFloating(above: kb, scene: (r as? UIView)?.window?.windowScene)
    }

    /// The fallback: a 44 pt window whose bottom edge is the keyboard's top.
    /// `.normal + 1` is above the app's own window (sheets included) and well
    /// below the keyboard's, and below the status bar's, so it changes nothing
    /// about either.
    private static func showFloating(above kb: CGRect, scene: UIWindowScene?) {
        let scene = scene ?? UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        guard let scene else { return }
        let w: UIWindow
        if let f = floating, f.windowScene === scene { w = f } else {
            w = SpecPassThroughWindow(windowScene: scene)
            w.windowLevel = .normal + 1
            w.backgroundColor = .clear
            w.rootViewController = UIViewController()
            w.rootViewController?.view.backgroundColor = .clear
            floating = w
        }
        w.frame = CGRect(x: kb.minX, y: kb.minY - 44, width: kb.width, height: 44)
        let host = w.rootViewController!.view!
        host.subviews.forEach { $0.removeFromSuperview() }
        let bar = makeBar(width: kb.width)
        bar.frame = host.bounds
        bar.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(bar)
        w.isHidden = false
    }
}

/// The bar takes a touch only on a control in it (the Done button), and lets
/// every other point fall through to the window under the keyboard (Vector
/// #982). On iOS 26 a toolbar draws nothing but its glass button, so the rest
/// of its 44 pt strip shows the page beneath — the W&B pad's 190 lb chip sat
/// there, looked tappable, and its taps went to the bar. Returning nil from
/// hitTest is what makes UIKit try the next window down. Also how `attach`
/// tells its own bar from one somebody else installed.
final class SpecDoneBar: UIToolbar {
    /// Whether Next is among its items (SpecKeyboardDone.fill).
    var showsNext = false
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hit = super.hitTest(point, with: event) else { return nil }
        return specTouchesControl(hit, within: self) ? hit : nil
    }
}

/// True when [a] comes before [b] in reading order: top to bottom, and start
/// to end for two tops within 8 pt of each other (one row).
func specReadsBefore(_ a: CGRect, _ b: CGRect) -> Bool {
    abs(a.minY - b.minY) <= 8 ? a.minX < b.minX : a.minY < b.minY
}

/// TextInput's `focusNextField(e)` @extern (web: @spec/components/field-next.js).
/// The registry TextInput is lowered to SpecTextField here, whose Next moves
/// the focus itself, so a call that reaches iOS does nothing.
func specFocusNextField(_ e: Any? = nil) {}

/// TimePicker's `selectFocusedText()` @extern (web: field-next.js selects the
/// focused box's text so typing replaces it). Nothing to select here.
func specSelectFocusedText(_ e: Any? = nil) {}

/// True when `v`, or a view between it and `root`, is a control: the button
/// inside a bar, not the bar's own background.
func specTouchesControl(_ v: UIView, within root: UIView) -> Bool {
    var x: UIView? = v
    while let cur = x, cur !== root {
        if cur is UIControl { return true }
        x = cur.superview
    }
    return false
}

/// The fallback bar's window: the same rule, so the strip beside Done does
/// not swallow the page's taps either.
final class SpecPassThroughWindow: UIWindow {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hit = super.hitTest(point, with: event) else { return nil }
        return specTouchesControl(hit, within: self) ? hit : nil
    }
}


extension UIResponder {
    @objc func spec_reportFirstResponder(_ sender: Any?) { SpecKeyboardDone.report(self) }
}

/// An image's bitmap by URL: a `file://` source from disk (the camera's held
/// photo), anything else fetched with the session's headers, the way every
/// other request is (2026-10-15). AsyncImage sent none, so a squawk's
/// uploaded photo, served by the API behind the session, came back
/// unauthorized. A relative path is resolved against the API origin.
func specLoadUIImage(_ s: String) async -> UIImage? {
    if s.isEmpty { return nil }
    if s.hasPrefix("file://") {
        guard let u = URL(string: s) else { return nil }
        return specDrawableImage(UIImage(contentsOfFile: u.path))
    }
    guard let u = URL(string: SpecBaseURL.absolutize(s)) else { return nil }
    var req = URLRequest(url: u)
    applyAuthHeaders(to: &req)
    guard let (data, _) = try? await URLSession.shared.data(for: req) else { return nil }
    return specDrawableImage(UIImage(data: data))
}

/// The image, or nil when it has no area. A file read while it is being
/// rewritten (Scan a Form turns a page upright in place) can decode to 0 x 0,
/// and `.aspectRatio(contentMode:)` on one is 0 / 0: a NaN size that traps
/// the layout around it (a GeometryReader, a wrapping row).
func specDrawableImage(_ ui: UIImage?) -> UIImage? {
    guard let ui else { return nil }
    let w = ui.size.width, h = ui.size.height
    return w > 0 && h > 0 && w.isFinite && h.isFinite ? ui : nil
}

/// A bitmap's size in its own pixels: the web's naturalWidth / naturalHeight.
func specNaturalSize(_ ui: UIImage) -> CGSize {
    CGSize(width: ui.size.width * ui.scale, height: ui.size.height * ui.scale)
}

/// An image by URL (see specLoadUIImage). The loaded image is resizable and
/// fits (or fills) its box; the placeholder is clear so the box's own paint
/// shows while it loads.
///
/// `onLoad` is the web's `load` event (Vector I-5656): once per source, with
/// the bitmap's natural width and height, after it is decoded. Until then an
/// image fired none, so PanZoom never learned its image's size and drew it
/// at 0 x 0. `onError`: the source could not be read.
///
/// The last three are the registry Image's (spec#481): `ratio`, a CSS aspect
/// ratio (specCssRatio) that makes a box of that shape the picture fills;
/// `fallback`, read when `url` cannot be; `spinner`, a ProgressView while it
/// loads, and no room taken once nothing could be read.
struct SpecRemoteImage: View {
    let url: Any?
    let fill: Bool
    var onLoad: ((Double, Double) -> Void)? = nil
    var onError: (() -> Void)? = nil
    var ratio: Any? = nil
    var fallback: Any? = nil
    var spinner: Bool = false
    @State private var loaded: UIImage? = nil
    @State private var loadedFor: String = ""
    @State private var failedFor: String? = nil

    private var urlString: String { specString(_unwrapOptional(url) ?? "") }
    private var fallbackString: String { specString(_unwrapOptional(fallback) ?? "") }

    var body: some View {
        let s = urlString
        Group {
            if let shape = specCssRatio(ratio) {
                Color.clear
                    .aspectRatio(shape, contentMode: .fit)
                    .overlay { picture(s, fill: true) }
                    .clipped()
            } else {
                picture(s, fill: fill)
            }
        }
        .task(id: s) {
            guard !s.isEmpty else { return }
            var read = await specLoadUIImage(s)
            if read == nil, !Task.isCancelled { read = await specLoadUIImage(fallbackString) }
            guard let ui = read else {
                if !Task.isCancelled {
                    failedFor = s
                    onError?()
                }
                return
            }
            if Task.isCancelled { return }
            loaded = ui
            loadedFor = s
            let n = specNaturalSize(ui)
            onLoad?(Double(n.width), Double(n.height))
        }
    }

    @ViewBuilder private func picture(_ s: String, fill: Bool) -> some View {
        if let ui = loaded, loadedFor == s {
            Image(uiImage: ui).resizable().aspectRatio(contentMode: fill ? .fill : .fit)
        } else if s.hasPrefix("file://"), let u = URL(string: s), let ui = specDrawableImage(UIImage(contentsOfFile: u.path)) {
            // Drawn at once, before the task above has decoded it.
            Image(uiImage: ui).resizable().aspectRatio(contentMode: fill ? .fill : .fit)
        } else if spinner {
            if s.isEmpty || failedFor == s {
                Color.clear.frame(width: 0, height: 0)
            } else {
                ProgressView()
            }
        } else {
            Color.clear
        }
    }
}

// MARK: - PanZoom (Vector I-5656)
//
// The registry's PanZoom (look closely at an image: pinch, drag, double-tap),
// a hand-written twin as Android's PanZoom.kt is (#2222). The web body is
// pointer events on a DOM viewport and a CSS-transformed <img>; this target
// has no such gestures, so the emitter lowers a PanZoom mount here, with the same props and the same three events (`load`, `change`,
// `error`). The geometry is pan-zoom.spec's fns, held to their numbers: the
// image is drawn at its FIT size times `s`, centered in the viewport, then
// moved by (tx, ty); all in points, focal points from the viewport's top-left.
//
// The mount's body (Scan a Form's "read from" box) is drawn in a layer that
// exactly covers the image and is sized and moved with it, the web's
// data-pan-zoom-overlay. It takes no touches; with no body there is no layer.
//
// A command, a focus and a double tap move over 160 ms, as the web's
// transition; a finger moves the view directly; Reduce Motion moves every one
// at once. At fit a one-finger drag is left to whatever holds the viewer (a
// scroll view, a sheet), since there is nothing to pan.

struct SpecPzView: Equatable {
    var s: Double
    var tx: Double
    var ty: Double
    static let fit = SpecPzView(s: 1, tx: 0, ty: 0)
}

func specPzFitSize(_ vw: Double, _ vh: Double, _ natW: Double, _ natH: Double, _ allowUpscale: Bool) -> (w: Double, h: Double) {
    if vw <= 0 || vh <= 0 || natW <= 0 || natH <= 0 { return (0, 0) }
    if !(vw.isFinite && vh.isFinite && natW.isFinite && natH.isFinite) { return (0, 0) }
    let k = min(vw / natW, vh / natH)
    let k2 = allowUpscale ? k : min(k, 1)
    return (natW * k2, natH * k2)
}

func specPzMaxScale(_ fitW: Double, _ natW: Double, _ maxActual: Double) -> Double {
    if fitW <= 0 || natW <= 0 { return 1 }
    return max(maxActual * natW / fitW, 2)
}

func specPzClampPan(_ s: Double, _ tx: Double, _ ty: Double, _ fitW: Double, _ fitH: Double, _ vw: Double, _ vh: Double) -> (tx: Double, ty: Double) {
    let slackX = max((fitW * s - vw) / 2, 0)
    let slackY = max((fitH * s - vh) / 2, 0)
    return (min(max(tx, -slackX), slackX), min(max(ty, -slackY), slackY))
}

func specPzZoomAt(_ s: Double, _ tx: Double, _ ty: Double, _ factor: Double, _ x: Double, _ y: Double, _ vw: Double, _ vh: Double, _ fitW: Double, _ fitH: Double, _ maxS: Double) -> SpecPzView {
    let cur = s > 0 ? s : 1
    let ns = min(max(cur * factor, 1), max(maxS, 1))
    let fx = x - vw / 2
    let fy = y - vh / 2
    let p = specPzClampPan(ns, fx - (fx - tx) * ns / cur, fy - (fy - ty) * ns / cur, fitW, fitH, vw, vh)
    return SpecPzView(s: ns, tx: p.tx, ty: p.ty)
}

func specPzStep(_ s: Double, _ dir: Double, _ maxS: Double) -> Double {
    let top = max(maxS, 1)
    let n = dir > 0 ? s * 1.5 : s / 1.5
    if n < 1.02 { return 1 }
    if n > top * 0.98 { return top }
    return n
}

func specPzPercent(_ s: Double, _ fitW: Double, _ natW: Double) -> Double {
    if natW <= 0 { return 0 }
    return (100 * s * fitW / natW).rounded()
}

func specPzActualScale(_ fitW: Double, _ natW: Double, _ maxS: Double) -> Double {
    if fitW <= 0 || natW <= 0 { return 1 }
    return min(max(natW / fitW, 1), max(maxS, 1))
}

func specPzFinite(_ v: Double) -> Double { v.isFinite ? v : 0 }

private func specPzIsNumber(_ v: Any?) -> Bool {
    guard let u = _unwrapOptional(v) else { return false }
    if u is Bool { return false }
    if let n = u as? NSNumber { return CFGetTypeID(n) != CFBooleanGetTypeID() }
    return u is Double || u is Int || u is Float
}

/// pan-zoom.spec's pzFocusView: the view that frames `rect` (fractions of the
/// image) at about 80% of the viewport, between fit and min(ceiling, 2.6x).
func specPzFocusView(_ rect: Any?, _ vw: Double, _ vh: Double, _ fitW: Double, _ fitH: Double, _ maxS: Double) -> SpecPzView {
    guard let r = _unwrapOptional(rect), (r is [String: Any] || r is NSDictionary), vw > 0, vh > 0, fitW > 0, fitH > 0 else { return .fit }
    let x = specGet(r, "x"), y = specGet(r, "y"), w = specGet(r, "width"), h = specGet(r, "height")
    guard specPzIsNumber(x), specPzIsNumber(y), specPzIsNumber(w), specPzIsNumber(h) else { return .fit }
    let rw = max(specNum(w), 0)
    let rh = max(specNum(h), 0)
    let cx = specNum(x) + rw / 2
    let cy = specNum(y) + rh / 2
    let top = min(max(maxS, 1), 2.6)
    let sx = rw > 0 ? 0.8 * vw / (rw * fitW) : top
    let sy = rh > 0 ? 0.8 * vh / (rh * fitH) : top
    let s = max(min(min(sx, sy), top), 1)
    let p = specPzClampPan(s, (0.5 - cx) * fitW * s, (0.5 - cy) * fitH * s, fitW, fitH, vw, vh)
    return SpecPzView(s: s, tx: p.tx, ty: p.ty)
}

/// A length the web reads against a containing box: "12.5%" of `of`, "40px"
/// or a number in points, nil for empty / auto. A value that is not a finite
/// number ("NaN%", which `{x * 100}%` gives for a missing x) is nil too: the
/// web drops an invalid length, and SwiftUI traps placing a view at NaN.
func specLengthIn(_ v: Any?, of total: CGFloat) -> CGFloat? {
    guard let r = specLengthInRaw(v, of: total), r.isFinite else { return nil }
    return r
}

private func specLengthInRaw(_ v: Any?, of total: CGFloat) -> CGFloat? {
    guard let u = _unwrapOptional(v), !(u is NSNull) else { return nil }
    if u is String {
        let t = specString(u).trimmingCharacters(in: .whitespaces)
        if t.isEmpty || t == "auto" { return nil }
        if t.hasSuffix("%"), let d = Double(t.dropLast()) { return total * CGFloat(d) / 100 }
        let n = t.hasSuffix("px") ? String(t.dropLast(2)) : t
        if let d = Double(n) { return CGFloat(d) }
        return nil
    }
    let d = specNum(u)
    return d.isNaN ? nil : CGFloat(d)
}

/// The size of the layer SpecPercentPlaced children are placed in.
private struct SpecPlacedLayerSizeKey: EnvironmentKey {
    static let defaultValue: CGSize = .zero
}
extension EnvironmentValues {
    var specPlacedLayerSize: CGSize {
        get { self[SpecPlacedLayerSizeKey.self] }
        set { self[SpecPlacedLayerSizeKey.self] = newValue }
    }
}

/// An absolutely placed child of a layer, its `left` / `top` / `right` /
/// `bottom` / `width` / `height` read against the LAYER's size, as the web's
/// percentages are. The layer hands its size down as `specPlacedLayerSize`:
/// a positioned layer reads it with a GeometryReader (Vector #5472), and
/// SpecPanZoom gives its overlay the image's own box (PanZoom's read box,
/// I-5656), with no reader, so a size that animates with a zoom is read as
/// it is. The layer's alignment anchors the child to the corner of the edges
/// it names; `right` / `bottom` move it back from the far one. Between two
/// edges with no size it fills the span; with no size and no span it keeps
/// its content's width, as an absolute box sized in points does.
struct SpecPercentPlaced<Content: View>: View {
    var left: Any? = nil
    var top: Any? = nil
    var right: Any? = nil
    var bottom: Any? = nil
    var width: Any? = nil
    var height: Any? = nil
    @ViewBuilder let content: () -> Content
    @Environment(\.specPlacedLayerSize) private var layer

    var body: some View {
        let l = specLengthIn(left, of: layer.width)
        let r = specLengthIn(right, of: layer.width)
        let t = specLengthIn(top, of: layer.height)
        let b = specLengthIn(bottom, of: layer.height)
        var w = specLengthIn(width, of: layer.width)
        if w == nil, let l, let r { w = layer.width - l - r }
        var h = specLengthIn(height, of: layer.height)
        if h == nil, let t, let b { h = layer.height - t - b }
        return content()
            .fixedSize(horizontal: w == nil, vertical: false)
            .frame(width: w.map { max($0, 0) }, height: h.map { max($0, 0) }, alignment: .topLeading)
            .offset(x: l ?? r.map { -$0 } ?? 0, y: t ?? b.map { -$0 } ?? 0)
    }
}

// MARK: - on drag / on drag-end (Vector #7281)

/// A block's `on drag(d)` / `on drag-end(d)`, as the web's touch path and
/// Android's specDragModifier report them: `x` / `y` from where the finger
/// landed and the velocity, in points. No drag starts before the finger has
/// moved 4 pt, so a tap still reaches a button inside the block (and, unlike
/// the web, ends no drag). A drag ends once however it stops: the lift, or the
/// system taking the touch, which ends it at rest where it last was.
///
/// Measured on the SCREEN (`.global`), not in the block: a block its own drag
/// moves would otherwise move under the finger and shake.
///
/// `first` (spec#503): the block holds a button, which SwiftUI would give the
/// finger before the block's own gesture, so a Gantt bar dragged sideways was
/// a tap that selected it. Its drag is then a high-priority gesture: a finger
/// that moves 4 pt drags the block, and one that lifts where it landed still
/// taps the button. Without it the gesture keeps its normal priority, so a
/// scroller inside a block that wraps content (PullToRefresh) still scrolls.
private struct SpecDragModifier: ViewModifier {
    let first: Bool
    let onDrag: ((Any) -> Void)?
    let onEnd: ((Any) -> Void)?
    @State private var travel: CGSize? = nil
    @GestureState private var held = false

    private func delta(_ t: CGSize, _ v: CGSize) -> Any {
        return ["x": Double(t.width), "y": Double(t.height),
                "velocityX": Double(v.width), "velocityY": Double(v.height)] as [String: Any]
    }

    func body(content: Content) -> some View {
        let drag = DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .updating($held) { _, now, _ in now = true }
            .onChanged { g in
                travel = g.translation
                onDrag?(delta(g.translation, g.velocity))
            }
            .onEnded { g in
                if travel == nil { return }
                travel = nil
                onEnd?(delta(g.translation, g.velocity))
            }
        Group {
            if first {
                content.contentShape(Rectangle()).highPriorityGesture(drag)
            } else {
                content.contentShape(Rectangle()).gesture(drag)
            }
        }
            .onChange(of: held) { _, now in
                // Let go with no onEnded: the system took the touch.
                guard !now, let t = travel else { return }
                travel = nil
                onEnd?(delta(t, .zero))
            }
    }
}

extension View {
    func specDrag(first: Bool = false, onDrag: ((Any) -> Void)? = nil, onEnd: ((Any) -> Void)? = nil) -> some View {
        modifier(SpecDragModifier(first: first, onDrag: onDrag, onEnd: onEnd))
    }
}

// MARK: - Bound absolute edges in percent (Vector #5482)

/// Whether a bound length is a percent string ("30%").
func specIsPercentLength(_ v: Any?) -> Bool {
    guard let s = _unwrapOptional(v) as? String else { return false }
    return s.trimmingCharacters(in: .whitespaces).hasSuffix("%")
}

extension View {
    /// An absolute box with a BOUND edge or size. A px value keeps the
    /// caller's own modifiers (`px`: the offset or padding it always had); a
    /// percent one is placed by SpecAbsPercentLayout against the overlay's
    /// proposal, which is the layer's size, with no GeometryReader. A percent
    /// `width` / `height` is offered to the box as that share of the layer
    /// (Vector #5767): the box's own frame (specAbsFrameWidth/Height) only
    /// fills what it is offered, so the layer, not the nearest
    /// `specPercentHost` or the screen, decides its size.
    @ViewBuilder
    func specAbsEdges<P: View>(left: Any?, top: Any?, right: Any?, bottom: Any?, width: Any? = nil, height: Any? = nil, @ViewBuilder _ px: (Self) -> P) -> some View {
        if specIsPercentLength(left) || specIsPercentLength(top) || specIsPercentLength(right) || specIsPercentLength(bottom)
            || specIsPercentLength(width) || specIsPercentLength(height) {
            SpecAbsPercentLayout(left: left, top: top, right: right, bottom: bottom, width: width, height: height) { self }
        } else {
            px(self)
        }
    }
}

/// Places its one subview at the edges it names, each read against the
/// proposal (the positioned layer's size): one edge moves it (`right` /
/// `bottom` back from the far corner, which the layer's alignment anchors),
/// two on an axis inset it between them, as the px path's padding does. A
/// `width` / `height` it is given is offered to the subview as that length of
/// the proposal (Vector #5767), ahead of a span between two edges, as the web
/// lets a box's own width win over `right`.
struct SpecAbsPercentLayout: Layout {
    var left: Any?
    var top: Any?
    var right: Any?
    var bottom: Any?
    var width: Any? = nil
    var height: Any? = nil

    private struct Resolved { var l, r, t, b: CGFloat?; var sizedW, sizedH: Bool; var child: ProposedViewSize }

    private func resolve(_ p: ProposedViewSize) -> Resolved {
        let l = specLengthIn(left, of: p.width ?? 0), r = specLengthIn(right, of: p.width ?? 0)
        let t = specLengthIn(top, of: p.height ?? 0), b = specLengthIn(bottom, of: p.height ?? 0)
        var child = p
        let w = specLengthIn(width, of: p.width ?? 0), h = specLengthIn(height, of: p.height ?? 0)
        if let w { child.width = max(w, 0) } else if let l, let r, let pw = p.width { child.width = max(pw - l - r, 0) }
        if let h { child.height = max(h, 0) } else if let t, let b, let ph = p.height { child.height = max(ph - t - b, 0) }
        return Resolved(l: l, r: r, t: t, b: b, sizedW: w != nil, sizedH: h != nil, child: child)
    }

    /// A finite proposal on an axis: the layer's size there.
    private func layerAxis(_ v: CGFloat?) -> CGFloat? {
        guard let v, v.isFinite else { return nil }
        return v
    }

    /// The LAYER's size on an axis the overlay proposes one (Vector #5767).
    /// Reporting only the child's size let the overlay's ZStack shrink to it
    /// and place this layout again with THAT size as the proposal, so every
    /// percent was read a second time against the child: a '40%' bar in a
    /// 250 pt track drew 40 wide, not 100. A layout the layer's size keeps
    /// the stack the layer's size; the child is anchored inside it below.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let e = resolve(proposal)
        let s = subviews.first?.sizeThatFits(e.child) ?? .zero
        let w = layerAxis(proposal.width) ?? ((!e.sizedW && e.l != nil && e.r != nil) ? s.width + e.l! + e.r! : s.width)
        let h = layerAxis(proposal.height) ?? ((!e.sizedH && e.t != nil && e.b != nil) ? s.height + e.t! + e.b! : s.height)
        return CGSize(width: max(w, 0), height: max(h, 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let e = resolve(proposal)
        let s = subviews.first?.sizeThatFits(e.child) ?? .zero
        // Filling the layer, `right` / `bottom` count back from its far edge;
        // sized to the child, the layer's alignment anchored that edge.
        let x: CGFloat = e.l ?? e.r.map { layerAxis(proposal.width) != nil ? bounds.width - $0 - s.width : -$0 } ?? 0
        let y: CGFloat = e.t ?? e.b.map { layerAxis(proposal.height) != nil ? bounds.height - $0 - s.height : -$0 } ?? 0
        subviews.first?.place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + y), anchor: .topLeading, proposal: e.child)
    }
}

/// The registry PanZoom, as ir-to-swift-ui mounts it: its props as the call
/// site wrote them, its events through `onDispatch` (name, [payload]), its
/// body as `overlay`.
struct SpecPanZoom: View {
    var src: Any? = ""
    var alt: Any? = ""
    var allowUpscale: Any? = false
    var maxActual: Any? = 4
    var resetKey: Any? = ""
    var command: Any? = ""
    var focus: Any? = nil
    var focusKey: Any? = ""
    var onDispatch: ((Any?, Any?) -> Void)? = nil
    var overlay: AnyView? = nil

    @State private var image: UIImage? = nil
    @State private var imageFor: String = ""
    @State private var vw: Double = 0
    @State private var vh: Double = 0
    @State private var natW: Double = 0
    @State private var natH: Double = 0
    @State private var view: SpecPzView = .fit
    /// The view a pinch began from, and the drag's base (view minus travel).
    @State private var pinchBase: SpecPzView? = nil
    @State private var dragBase: CGPoint? = nil

    private var url: String { specString(_unwrapOptional(src) ?? "") }
    private var upscale: Bool { specTruthy(allowUpscale) }
    private var ceilingActual: Double {
        let m = specNum(maxActual)
        return m.isNaN || m <= 0 ? 4 : m
    }
    private var fit: (w: Double, h: Double) { specPzFitSize(vw, vh, natW, natH, upscale) }
    private var maxS: Double { specPzMaxScale(fit.w, natW, ceilingActual) }

    /// Every change of view goes through here, so the host's readout never
    /// falls behind the picture (the web's applyView).
    private func apply(_ v: SpecPzView, animated: Bool) {
        if !(v.s.isFinite && v.tx.isFinite && v.ty.isFinite) { return }
        if animated && !UIAccessibility.isReduceMotionEnabled {
            withAnimation(.easeOut(duration: 0.16)) { view = v }
        } else {
            view = v
        }
        // Before the image has a size there is no view to report.
        if natW <= 0 { return }
        let f = fit
        let m = maxS
        let change: [String: Any] = [
            "scale": v.s,
            "percent": specPzPercent(v.s, f.w, natW),
            "atFit": v.s <= 1.001,
            "atMax": v.s >= m - 0.001,
            "atActual": abs(v.s - specPzActualScale(f.w, natW, m)) < 0.001,
        ]
        onDispatch?("change", [change] as [Any])
    }

    private func runCommand(_ raw: String) {
        let c = raw.components(separatedBy: "#").first ?? ""
        let f = fit
        let m = maxS
        if c == "fit" { apply(.fit, animated: true); return }
        let target: Double
        switch c {
        case "in": target = specPzStep(view.s, 1, m)
        case "out": target = specPzStep(view.s, -1, m)
        case "actual": target = specPzActualScale(f.w, natW, m)
        default: return
        }
        apply(specPzZoomAt(view.s, view.tx, view.ty, target / view.s, vw / 2, vh / 2, vw, vh, f.w, f.h, m), animated: true)
    }

    private func resize(_ size: CGSize) {
        // A layout pass can offer an unbounded or unsettled size; a fit read
        // from one is infinite, and centering it is inf - inf = NaN, which
        // traps the next layout (a GeometryReader around it included).
        let w = specPzFinite(Double(size.width)), h = specPzFinite(Double(size.height))
        if w == vw && h == vh { return }
        vw = w
        vh = h
        // A resize or rotate keeps the scale and re-clamps the pan.
        let f = fit
        let p = specPzClampPan(view.s, view.tx, view.ty, f.w, f.h, w, h)
        apply(SpecPzView(s: view.s, tx: p.tx, ty: p.ty), animated: false)
    }

    private var zoomed: Bool { view.s > 1.001 }

    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { g in
                let base = pinchBase ?? view
                if pinchBase == nil { pinchBase = base }
                let f = fit
                let next = specPzZoomAt(base.s, base.tx, base.ty, Double(g.magnification), Double(g.startLocation.x), Double(g.startLocation.y), vw, vh, f.w, f.h, maxS)
                apply(next, animated: false)
                dragBase = nil
            }
            .onEnded { _ in
                pinchBase = nil
                dragBase = nil
            }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { g in
                if pinchBase != nil { return }
                let t = g.translation
                // Re-based on the first change after a pinch, so the image
                // does not jump back to where the drag began.
                let base = dragBase ?? CGPoint(x: view.tx - Double(t.width), y: view.ty - Double(t.height))
                if dragBase == nil { dragBase = base }
                let f = fit
                let p = specPzClampPan(view.s, Double(base.x) + Double(t.width), Double(base.y) + Double(t.height), f.w, f.h, vw, vh)
                // A pan alone reports no `change`, as on the web.
                view = SpecPzView(s: view.s, tx: p.tx, ty: p.ty)
            }
            .onEnded { _ in dragBase = nil }
    }

    private var doubleTap: some Gesture {
        SpatialTapGesture(count: 2)
            .onEnded { g in
                if zoomed { apply(.fit, animated: true); return }
                let f = fit
                apply(specPzZoomAt(view.s, view.tx, view.ty, 2.5 / view.s, Double(g.location.x), Double(g.location.y), vw, vh, f.w, f.h, maxS), animated: true)
            }
    }

    var body: some View {
        let s = url
        let f = fit
        // Never a non-finite size or offset: SwiftUI traps placing one.
        let w = specPzFinite(max(f.w * view.s, 0))
        let h = specPzFinite(max(f.h * view.s, 0))
        // The viewport's size is the proposal's, never the image's: the web
        // PanZoom fills its parent and draws the image inside it. Sized from
        // its content, a zoomed image widened the viewport, which widened the
        // fit, which widened the image (x1.5 a pass after Zoom In) until the
        // layout around it went to infinity and NaN and trapped.
        Color.clear
            .overlay {
                ZStack {
                    if let ui = image, imageFor == s {
                        ZStack(alignment: .topLeading) {
                            Image(uiImage: ui)
                                .resizable()
                                .frame(width: w, height: h)
                                .accessibilityLabel(specString(alt))
                            if let overlay {
                                overlay
                                    .frame(width: w, height: h, alignment: .topLeading)
                                    .environment(\.specPlacedLayerSize, CGSize(width: w, height: h))
                                    .allowsHitTesting(false)
                            }
                        }
                        .frame(width: w, height: h)
                        .offset(x: specPzFinite(view.tx), y: specPzFinite(view.ty))
                    }
                }
            }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .contentShape(Rectangle())
        .onGeometryChange(for: CGSize.self) { $0.size } action: { resize($0) }
        .gesture(doubleTap)
        .simultaneousGesture(pinch)
        .simultaneousGesture(drag, including: zoomed ? .all : .subviews)
        .task(id: s) {
            guard !s.isEmpty else { return }
            guard let ui = await specLoadUIImage(s) else {
                if !Task.isCancelled { onDispatch?("error", [] as [Any]) }
                return
            }
            if Task.isCancelled { return }
            let n = specNaturalSize(ui)
            // A decode with no size keeps what we have, as the web's onLoaded.
            if n.width <= 0 || n.height <= 0 { return }
            image = ui
            imageFor = s
            natW = Double(n.width)
            natH = Double(n.height)
            onDispatch?("load", [["naturalWidth": natW, "naturalHeight": natH] as [String: Any]] as [Any])
            apply(.fit, animated: false)
        }
        // The watches: each runs when its prop CHANGES, not as the view appears.
        .onChange(of: specChangeKey(resetKey)) { _, _ in apply(.fit, animated: false) }
        .onChange(of: specString(command)) { _, c in runCommand(c) }
        .onChange(of: specChangeKey(focusKey)) { _, _ in
            guard let r = _unwrapOptional(focus), !(r is NSNull) else { return }
            let f = fit
            apply(specPzFocusView(r, vw, vh, f.w, f.h, maxS), animated: true)
        }
    }
}

// MARK: - AvatarPicker (Vector I-5687)
//
// The registry AvatarPicker's four @extern helpers, as Swift, and the picker
// itself as a native view. The emitted body could not run here: its editor is
// a `position: fixed` dialog (drawn inline under the chip on iOS), its zoom a
// `slider`, and its pan and pinch `on drag` / `on zoom` handlers, none of
// which this target lowers. So a mount is lowered to
// SpecAvatarPicker, as PanZoom is to SpecPanZoom: the same props, `change` /
// `remove` through onDispatch, the same actions in the same order, and the
// crop geometry of avatar-picker-math.ts (previewFit / cropOffset /
// cropWindow), so what the circle shows is the square that is saved.
//
// The helpers answer as the JS ones do and never throw: '' / 0 / the input on
// any failure, because the actions that await them have no try/catch.

/// An image from a `data:` URL, a `file://` path or an API URL.
func specAvatarLoadImage(_ src: String) async -> UIImage? {
    if src.hasPrefix("data:") {
        guard let comma = src.firstIndex(of: ",") else { return nil }
        let head = src[..<comma]
        let body = String(src[src.index(after: comma)...])
        let data: Data?
        if head.hasSuffix(";base64") {
            data = Data(base64Encoded: body, options: .ignoreUnknownCharacters)
        } else {
            data = body.removingPercentEncoding?.data(using: .utf8)
        }
        guard let data else { return nil }
        return specDrawableImage(UIImage(data: data))
    }
    return await specLoadUIImage(src)
}

/// The bitmap upright, at one pixel per point: a phone photo carries its
/// rotation as EXIF, and the crop reads raw pixels, so it is drawn once the
/// way it is shown. `maxEdge` caps the longest side (0: no cap).
func specAvatarUpright(_ ui: UIImage, maxEdge: Double = 0) -> UIImage? {
    let px = specNaturalSize(ui)
    let w = Double(px.width), h = Double(px.height)
    if !(w > 0 && h > 0) { return nil }
    let k = maxEdge > 0 ? min(1, maxEdge / max(w, h)) : 1
    let size = CGSize(width: max(1, (w * k).rounded()), height: max(1, (h * k).rounded()))
    if k == 1 && ui.imageOrientation == .up && ui.scale == 1 && ui.cgImage != nil { return ui }
    let fmt = UIGraphicsImageRendererFormat()
    fmt.scale = 1
    fmt.opaque = true
    return UIGraphicsImageRenderer(size: size, format: fmt).image { _ in
        ui.draw(in: CGRect(origin: .zero, size: size))
    }
}

func specAvatarJpegDataUrl(_ ui: UIImage, _ quality: Double) -> String {
    guard let data = ui.jpegData(compressionQuality: CGFloat(quality)) else { return "" }
    return "data:image/jpeg;base64," + data.base64EncodedString()
}

/// avatar-picker-math.ts dataUrlBytes: the DECODED size of a base64 data URL.
func specAvatarDataUrlBytes(_ s: String) -> Int {
    guard s.hasPrefix("data:"), let r = s.range(of: ";base64,") else { return 0 }
    let body = s[r.upperBound...]
    if body.isEmpty { return 0 }
    let pad = body.hasSuffix("==") ? 2 : (body.hasSuffix("=") ? 1 : 0)
    return (body.count * 3) / 4 - pad
}

/// avatar-picker-math.ts cropWindow: the square of SOURCE pixels a zoom and an
/// offset in [-1, 1] select.
func specAvatarCropWindow(_ w: Double, _ h: Double, _ zoom: Double, _ offsetX: Double, _ offsetY: Double) -> (sx: Double, sy: Double, side: Double) {
    let z = max(1, zoom.isFinite && zoom > 0 ? zoom : 1)
    let ox = offsetX.isFinite ? min(max(offsetX, -1), 1) : 0
    let oy = offsetY.isFinite ? min(max(offsetY, -1), 1) : 0
    let side = min(w, h) / z
    let half = side / 2
    let cx = min(max(w / 2 + ox * (w - side) / 2, half), w - half)
    let cy = min(max(h / 2 + oy * (h - side) / 2, half), h - half)
    return (cx - half, cy - half, side)
}

/// avatar-picker-math.ts previewFit: the image laid out in a `side` circle at
/// `zoom`, short side `side * zoom`; the overflow is the pan range.
func specAvatarPreviewFit(_ aspect: Double, _ zoom: Double, _ side: Double) -> (w: Double, h: Double, panMaxX: Double, panMaxY: Double) {
    let a = aspect.isFinite && aspect > 0 ? aspect : 1
    let z = max(1, zoom.isFinite && zoom > 0 ? zoom : 1)
    let short = side * z
    let w = a >= 1 ? short * a : short
    let h = a >= 1 ? short : short / a
    return (w, h, max(0, (w - side) / 2), max(0, (h - side) / 2))
}

/// avatar-picker-math.ts cropOffset: a pan in points → the crop's [-1, 1]
/// offset. Sign-flipped: dragging the picture right shows its LEFT side.
func specAvatarCropOffset(_ pan: Double, _ panMax: Double) -> Double {
    if !(panMax.isFinite && panMax > 0) || !pan.isFinite { return 0 }
    let o = min(max(-pan / panMax, -1), 1)
    return o == 0 ? 0 : o
}

// The photo library, one image (PHPicker). Resolves a JPEG data URL, or ''
// when the user cancels or the image cannot be read.
@MainActor
private final class SpecAvatarPickDelegate: NSObject, PHPickerViewControllerDelegate {
    private var retain: SpecAvatarPickDelegate?
    private let done: (String) -> Void
    init(done: @escaping (String) -> Void) { self.done = done; super.init(); retain = self }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let item = results.first?.itemProvider, item.canLoadObject(ofClass: UIImage.self) else {
            finish(""); return
        }
        item.loadObject(ofClass: UIImage.self) { obj, _ in
            let ui = obj as? UIImage
            Task { @MainActor in
                // Upright and capped before it is held: a 48 MP photo is 190 MB
                // of bitmap, and downscaleToDataUrl caps it again for the server.
                guard let ui, let up = specAvatarUpright(ui, maxEdge: 4096) else { self.finish(""); return }
                self.finish(specAvatarJpegDataUrl(up, 0.92))
            }
        }
    }

    private func finish(_ s: String) {
        done(s)
        retain = nil
    }
}

@MainActor
private func specAvatarTopViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first
    var vc = window?.rootViewController
    while let presented = vc?.presentedViewController { vc = presented }
    return vc
}

#if DEBUG
/// A headless run cannot tap a photo in PHPicker. SPEC_DEV_PICK_IMAGE names an
/// image file to answer with instead ("1": a drawn 1200 x 800 test card with a
/// marker in each corner, so a crop's region can be read off the result).
private func specAvatarDevPick() -> String? {
    guard let v = ProcessInfo.processInfo.environment["SPEC_DEV_PICK_IMAGE"], !v.isEmpty else { return nil }
    if v != "1", let ui = UIImage(contentsOfFile: v), let up = specAvatarUpright(ui, maxEdge: 4096) {
        return specAvatarJpegDataUrl(up, 0.92)
    }
    return specAvatarJpegDataUrl(specDevTestCard(), 0.92)
}

/// SPEC_DEV_PICK_IMAGE=1's picture: a 1200 x 800 card with a marker in each corner.
func specDevTestCard() -> UIImage {
    let size = CGSize(width: 1200, height: 800)
    let fmt = UIGraphicsImageRendererFormat()
    fmt.scale = 1
    let ui = UIGraphicsImageRenderer(size: size, format: fmt).image { ctx in
        UIColor(red: 0.62, green: 0.76, blue: 0.9, alpha: 1).setFill()
        ctx.fill(CGRect(origin: .zero, size: size))
        let marks: [(UIColor, CGRect)] = [
            (.systemRed, CGRect(x: 0, y: 0, width: 200, height: 200)),
            (.systemGreen, CGRect(x: 1000, y: 0, width: 200, height: 200)),
            (.systemBlue, CGRect(x: 0, y: 600, width: 200, height: 200)),
            (.systemYellow, CGRect(x: 1000, y: 600, width: 200, height: 200)),
        ]
        for (c, r) in marks { c.setFill(); ctx.fill(r) }
        UIColor(red: 0.95, green: 0.79, blue: 0.65, alpha: 1).setFill()
        ctx.cgContext.fillEllipse(in: CGRect(x: 500, y: 250, width: 200, height: 200))
    }
    return ui
}
#endif

func pickImageFile() async -> Any? {
    #if DEBUG
    if let dev = specAvatarDevPick() { return dev }
    #endif
    return await withCheckedContinuation { (k: CheckedContinuation<Any?, Never>) in
        Task { @MainActor in
            guard let host = specAvatarTopViewController() else { k.resume(returning: ""); return }
            var config = PHPickerConfiguration()
            config.filter = .images
            config.selectionLimit = 1
            let picker = PHPickerViewController(configuration: config)
            let delegate = SpecAvatarPickDelegate { s in k.resume(returning: s) }
            picker.delegate = delegate
            host.present(picker, animated: true)
        }
    }
}

/// naturalWidth / naturalHeight, or 0 when the image cannot be read.
func imageAspect(_ src: Any? = nil) async -> Any? {
    guard let ui = await specAvatarLoadImage(specString(_unwrapOptional(src) ?? "")) else { return 0.0 }
    let n = specNaturalSize(ui)
    return n.width > 0 && n.height > 0 ? Double(n.width / n.height) : 0.0
}

/// A `size` square JPEG of the crop zoom / offsetX / offsetY select, or ''.
func cropAvatarToDataUrl(_ srcDataUrl: Any? = nil, _ zoom: Any? = nil, _ offsetX: Any? = nil, _ offsetY: Any? = nil, _ size: Any? = nil) async -> Any? {
    let src = specString(_unwrapOptional(srcDataUrl) ?? "")
    guard !src.isEmpty, let loaded = await specAvatarLoadImage(src), let ui = specAvatarUpright(loaded), let cg = ui.cgImage else { return "" }
    let sz = specNum(size)
    let out = max(16, (sz.isFinite && sz > 0 ? sz : 256).rounded(.down))
    let z = specNum(zoom)
    let ox = specNum(offsetX), oy = specNum(offsetY)
    let win = specAvatarCropWindow(Double(cg.width), Double(cg.height), z.isFinite ? z : 1, ox.isFinite ? ox : 0, oy.isFinite ? oy : 0)
    let fmt = UIGraphicsImageRendererFormat()
    fmt.scale = 1
    fmt.opaque = true
    let k = out / win.side
    let square = UIGraphicsImageRenderer(size: CGSize(width: out, height: out), format: fmt).image { _ in
        UIImage(cgImage: cg).draw(in: CGRect(x: -win.sx * k, y: -win.sy * k, width: Double(cg.width) * k, height: Double(cg.height) * k))
    }
    return specAvatarJpegDataUrl(square, 0.9)
}

/// Re-encoded down to `maxDim` on its longest edge and under `maxBytes`, or
/// the input when it already fits (avatar-picker.ts downscaleToDataUrl).
func downscaleToDataUrl(_ srcDataUrl: Any? = nil, _ maxDim: Any? = nil, _ quality: Any? = nil, _ maxBytes: Any? = nil) async -> Any? {
    let src = specString(_unwrapOptional(srcDataUrl) ?? "")
    guard !src.isEmpty, let ui = await specAvatarLoadImage(src) else { return src }
    let md = specNum(maxDim)
    let cap = max(64, (md.isFinite && md > 0 ? md : 1024).rounded(.down))
    let mb = specNum(maxBytes)
    let budget = max(50_000, Int(mb.isFinite && mb > 0 ? mb : 1_200_000))
    let qv = specNum(quality)
    let q = qv > 0 && qv <= 1 ? qv : 0.85
    let n = specNaturalSize(ui)
    let longest = Double(max(n.width, n.height))
    if !(longest > 0) { return src }
    let bytes = specAvatarDataUrlBytes(src)
    if longest <= cap && bytes <= budget && ui.imageOrientation == .up { return src }
    var edge = min(cap, longest)
    var best = src
    for _ in 0..<4 {
        guard let small = specAvatarUpright(ui, maxEdge: edge) else { break }
        let made = specAvatarJpegDataUrl(small, q)
        if made.isEmpty { break }
        best = made
        if specAvatarDataUrlBytes(made) <= budget || edge <= 320 { break }
        edge = max(320, (edge * 0.75).rounded(.down))
    }
    // A rotated original is always re-drawn upright, even when it grew.
    if ui.imageOrientation != .up { return best }
    let b = specAvatarDataUrlBytes(best)
    return b > 0 && b < specAvatarDataUrlBytes(src) ? best : src
}

// MARK: - Carousel (spec#218)

/// Carousel, lowered (spec#218). The web body's movement lives in the web-only
/// carousel-wire.ts; this view is that wire and the body together, matching
/// both rule for rule:
///
/// - A paged horizontal ScrollView, each slide as wide as the carousel, so one
///   swipe moves exactly one slide. Not a paged TabView: a TabView does not
///   size to its content, and inside a ScrollView it collapses or fills the
///   space. A horizontal ScrollView is as tall as its tallest slide; the dot
///   row adds 18pt under it when dots show.
/// - Dots in their own row under the slides, 8pt below them and 6pt apart:
///   the active one 20x8 in the accent, the rest 8x8 in `border-strong`
///   (discgolf#140). None, and no row, with `showDots` false or under 2
///   slides. A tap moves to that slide; each dot's tap cell is 44pt tall and
///   takes the gap beside it, since an 8x8 target never won the touch
///   (I-7016), but the row lays out only 18pt.
/// - `onSlideChange` runs once per new index, never on first appearance. A
///   jump across several slides reports its target once, up front, and not
///   the slides the scroll passes on the way (`pending`, the wire's rule).
/// - Autoplay every `interval` ms (never under 250), wrapping last to first.
///   It waits while a finger is on the carousel, restarts its wait after a
///   swipe or a dot tap, never runs under 2 slides or with Reduce Motion on,
///   and stops once the carousel is off screen (scrolled out on iOS 18,
///   removed on iOS 17).
struct SpecCarousel: View {
    let items: [Any]
    var autoPlay: Bool = false
    var interval: Double = 5000
    var showDots: Bool = true
    var onSlideChange: ((Int) -> Void)? = nil
    let slide: (Int, Any) -> AnyView

    /// The slide the scroll view is on, as `scrollPosition` reads and writes it.
    @State private var position: Int? = 0
    /// The index last reported: the web's `currentIndex`.
    @State private var current = 0
    /// The target of a programmatic scroll still in flight, or nil.
    @State private var pending: Int? = nil
    @State private var pendingToken = 0
    /// Bumped by a manual change, so autoplay waits a whole interval again.
    @State private var epoch = 0
    @State private var onScreen = true
    @GestureState private var touching = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let minInterval: Double = 250
    static let pendingMs: Double = 1000
    /// The space between two dots, and the height of a dot's tap cell.
    static let dotGap: CGFloat = 6
    static let dotHitHeight: CGFloat = 44
    /// The dot row's layout height: 8pt above a dot, the dot, 2pt below.
    static let dotRowHeight: CGFloat = 18

    private var count: Int { items.count }

    private struct AutoKey: Equatable {
        var count: Int, autoPlay: Bool, interval: Double, epoch: Int
        var touching: Bool, reduceMotion: Bool, onScreen: Bool
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(0..<count, id: \.self) { i in
                        slide(i, items[i])
                            .containerRelativeFrame(.horizontal, alignment: .topLeading)
                            .id(i)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $position)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0).updating($touching) { _, held, _ in held = true }
            )
            if showDots && count > 1 { dots }
        }
        .modifier(SpecOnScreen(onScreen: $onScreen))
        .onChange(of: position) { _, new in
            guard let new else { return }
            if let p = pending {
                // On the way to a target already reported: say nothing until it lands.
                if new == p { pending = nil }
                return
            }
            if new != current { report(new); epoch &+= 1 }
        }
        .onChange(of: touching) { _, held in
            // A hand on the track takes over from a programmatic scroll in flight;
            // letting go waits a whole interval again.
            if held { pending = nil } else { epoch &+= 1 }
        }
        .onChange(of: count) { _, n in
            // Slides removed: keep the index in range, and report it if it moved.
            guard n > 0, current > n - 1 else { return }
            pending = nil
            position = n - 1
            report(n - 1)
        }
        .task(id: AutoKey(count: count, autoPlay: autoPlay, interval: interval, epoch: epoch,
                          touching: touching, reduceMotion: reduceMotion, onScreen: onScreen)) {
            guard autoPlay, count > 1, !reduceMotion, !touching, onScreen else { return }
            let ms = max(Self.minInterval, interval.isFinite ? interval : 0)
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(Int(ms)))
                if Task.isCancelled { return }
                goTo((current + 1) % max(count, 1), manual: false)
            }
        }
    }

    private var dots: some View {
        // Each dot taps through a 44pt-tall cell that takes the 6pt gap (3pt a
        // side), not the 8x8 capsule (I-7016). SwiftUI weighs a touch by its
        // area, so an 8x8 target loses to the ScrollView even with the touch's
        // center on the dot: a tap on a dot never ran. The row sits under the
        // slides (discgolf#140): each cell starts at their bottom edge, so it
        // never covers a slide, holds the dot 8pt down, and reaches 44pt.
        // The row lays out only 18pt (8 above the dot, 2 below); the rest of
        // the cell hangs past it, under whatever follows, which is drawn
        // later and keeps its own taps.
        HStack(alignment: .top, spacing: 0) {
            ForEach(0..<count, id: \.self) { i in
                let active = i == current
                let width: CGFloat = active ? 20 : 8
                Capsule()
                    .fill(active ? specThemeColor("interactive", .accentColor) : specThemeColor("border-strong", Color(.systemGray3)))
                    .frame(width: width, height: 8)
                    .padding(.top, 8)
                    .frame(width: width + Self.dotGap, height: Self.dotHitHeight, alignment: .top)
                    .contentShape(Rectangle())
                    .onTapGesture { goTo(i, manual: true) }
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: "Slide \(i + 1) of \(count)"))
                    .accessibilityAddTraits(active ? [.isButton, .isSelected] : .isButton)
                    .accessibilityAction { goTo(i, manual: true) }
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: current)
        .frame(height: Self.dotRowHeight, alignment: .top)
    }

    private func report(_ i: Int) {
        guard i != current else { return }
        current = i
        // One main-queue turn later, in order, as the web wire reports from a
        // microtask: the host's state write then never lands inside the update
        // this view's own @State writes (current, position) have just started.
        guard let onSlideChange else { return }
        DispatchQueue.main.async { onSlideChange(i) }
    }

    /// Scroll to slide `index` (clamped) and report it. A dot tap is manual and
    /// restarts autoplay's wait; autoplay's own step is not.
    private func goTo(_ index: Int, manual: Bool) {
        guard count > 0 else { return }
        let i = min(max(index, 0), count - 1)
        if position != i {
            pending = i
            pendingToken &+= 1
            let token = pendingToken
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) { position = i }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(Int(Self.pendingMs)))
                // Never landed (a hand took over, or the view moved on): read where it rests.
                if pendingToken == token, pending != nil {
                    pending = nil
                    if let p = position, p != current { report(p); epoch &+= 1 }
                }
            }
        }
        report(i)
        if manual { epoch &+= 1 }
    }
}

/// Whether a view is on screen: scrolled into view on iOS 18, appeared on 17
/// (where a view scrolled out of a plain stack never disappears).
private struct SpecOnScreen: ViewModifier {
    @Binding var onScreen: Bool
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
                .onScrollVisibilityChange(threshold: 0.01) { onScreen = $0 }
                .onAppear { onScreen = true }
                .onDisappear { onScreen = false }
        } else {
            content
                .onAppear { onScreen = true }
                .onDisappear { onScreen = false }
        }
    }
}

/// A CSS radius ("50%", "12px", 8) on a box `side` points wide.
func specAvatarRadius(_ v: Any?, side: Double) -> Double {
    let t = specString(_unwrapOptional(v) ?? "").trimmingCharacters(in: .whitespaces)
    if t.hasSuffix("%"), let d = Double(t.dropLast()) { return side * d / 100 }
    let r = specLengthIn(v, of: CGFloat(side)).map { Double($0) } ?? side / 2
    return min(max(r, 0), side / 2)
}

/// SpecAvatarPicker's words (spec#177). Spec's native builds have no locale
/// yet, so the picker alone follows the phone's first language: any `es` reads
/// the Latin American Spanish below, anything else the English keys as they
/// are. The Spanish is avatar-picker.es-419.json's (the web picker's catalog;
/// the native casing "Replace Photo" reuses "Replace photo"), plus four strings
/// only the native editor shows. Kotlin's twin is AV_ES in AvatarPickerMath.kt;
/// swift-avatar-picker.test.ts holds both to the catalog and to each other.
enum SpecAvatarWords {
    static let es: [String: String] = [
        "Profile photo": "Foto de perfil",
        "{subjectName}'s photo": "Foto de {subjectName}",
        "Edit your photo": "Editar su foto",
        "Edit {subjectName}'s photo": "Editar la foto de {subjectName}",
        "Add a photo": "Agregar una foto",
        "Add a photo of {subjectName}": "Agregar una foto de {subjectName}",
        "Cancel": "Cancelar",
        "Close": "Cerrar",
        "Save": "Guardar",
        "Saving…": "Guardando…",
        "Drag to move it. Pinch or use the slider to zoom.": "Arrástrela para moverla. Pellizque o use el control deslizante para acercar o alejar.",
        "Replace it to reframe.": "Reemplácela para reencuadrarla.",
        "This photo was saved before reframing was available.": "Esta foto se guardó antes de que se pudiera reencuadrar.",
        "Couldn't process that photo. Try uploading it again.": "No se pudo procesar esa foto. Intente subirla de nuevo.",
        "Photo framing": "Encuadre de la foto",
        "Zoom {n}%": "Zoom {n}%",
        "Zoom": "Zoom",
        "Replace Photo": "Reemplazar foto",
        "Delete Photo": "Eliminar foto",
        "Delete this photo?": "¿Eliminar esta foto?",
        "Your initials will show instead.": "En su lugar se mostrarán sus iniciales.",
        "The placeholder icon will show instead.": "Se mostrará el ícono de marcador de posición en su lugar.",
        "Keep Photo": "Conservar foto",
        "Delete": "Eliminar",
    ]

    /// A BCP 47 tag ("es", "es-MX", "es_419") names Spanish.
    static func isSpanish(_ lang: String) -> Bool {
        let l = lang.lowercased()
        return l == "es" || l.hasPrefix("es-") || l.hasPrefix("es_")
    }

    /// `en` in the phone's language, with each `{name}` in it filled from `vars`.
    static func text(_ en: String, _ vars: [String: String] = [:], lang: String? = nil) -> String {
        let tag = lang ?? Locale.preferredLanguages.first ?? "en"
        var s = isSpanish(tag) ? (es[en] ?? en) : en
        for (k, v) in vars { s = s.replacingOccurrences(of: "{\(k)}", with: v) }
        return s
    }
}

/// The registry AvatarPicker, as ir-to-swift-ui mounts it. The chip draws in
/// place; the editor is a sheet: Cancel and Save in its bar, the circle with
/// drag and pinch, a zoom slider, Replace Photo and Delete Photo.
struct SpecAvatarPicker: View {
    var currentAvatarUrl: Any? = ""
    var sourceUrl: Any? = ""
    var initialZoom: Any? = 1
    var initialOffsetX: Any? = 0
    var initialOffsetY: Any? = 0
    var initials: Any? = ""
    var subjectName: Any? = ""
    var fallbackColor: Any? = "#7585a0"
    var buttonLabel: Any? = ""
    var removable: Any? = true
    var cropSize: Any? = 256
    var size: Any? = 64
    var sourceMaxDim: Any? = 1024
    var readOnly: Any? = false
    var radius: Any? = "50%"
    var fallbackIcon: Any? = ""
    var onDispatch: ((Any?, Any?) -> Void)? = nil

    /// The circle in the sheet, in points. Offsets are normalized, so this
    /// side and the web's 260 px frame the same square.
    static let side: Double = 300

    @State private var cropOpen = false
    @State private var confirmDelete = false
    @State private var framing = true
    @State private var imageSrc = ""
    @State private var image: UIImage? = nil
    @State private var pickedSrc = ""
    @State private var committedPick = ""
    @State private var srcAspect: Double = 1
    @State private var zoom: Double = 1
    @State private var panTx: Double = 0
    @State private var panTy: Double = 0
    @State private var dragBase: CGPoint? = nil
    @State private var pinchBase: (z: Double, tx: Double, ty: Double)? = nil
    @State private var cropError = ""
    @State private var busy = false
    @State private var chipImage: UIImage? = nil
    @State private var chipImageFor = ""

    private var current: String { specString(_unwrapOptional(currentAvatarUrl) ?? "") }
    private var source: String { specString(_unwrapOptional(sourceUrl) ?? "") }
    private var isReadOnly: Bool { specTruthy(readOnly) }
    private var hasAvatar: Bool { !current.isEmpty }
    private var adjustSrc: String { pickedSrc.isEmpty ? source : pickedSrc }
    private var chipSide: Double { let s = specNum(size); return s.isFinite && s > 0 ? s : 64 }
    private var subject: String { specString(_unwrapOptional(subjectName) ?? "") }
    private var iconName: String { specString(_unwrapOptional(fallbackIcon) ?? "") }
    private var canDelete: Bool { specTruthy(removable) && hasAvatar }
    private var fit: (w: Double, h: Double, panMaxX: Double, panMaxY: Double) {
        specAvatarPreviewFit(srcAspect, zoom, Self.side)
    }

    private var chipLabel: String {
        let who = ["subjectName": subject]
        if isReadOnly { return SpecAvatarWords.text(subject.isEmpty ? "Profile photo" : "{subjectName}'s photo", who) }
        if hasAvatar { return SpecAvatarWords.text(subject.isEmpty ? "Edit your photo" : "Edit {subjectName}'s photo", who) }
        return SpecAvatarWords.text(subject.isEmpty ? "Add a photo" : "Add a photo of {subjectName}", who)
    }

    private func chipColor() -> Color {
        let c = specString(_unwrapOptional(fallbackColor) ?? "")
        return c.isEmpty ? Color(hex: "#7585a0") : Color(hex: c)
    }

    // ── The actions, in AvatarPicker's order ───────────────────────────────

    private func applyInitialCrop() {
        let iz = specNum(initialZoom)
        zoom = iz.isFinite && iz > 1 ? iz : 1
        let f = fit
        let ix = specNum(initialOffsetX), iy = specNum(initialOffsetY)
        panTx = specPzFinite(0 - (ix.isFinite ? ix : 0) * f.panMaxX)
        panTy = specPzFinite(0 - (iy.isFinite ? iy : 0) * f.panMaxY)
    }

    private func resetCrop() {
        cropError = ""
        zoom = 1
        panTx = 0
        panTy = 0
    }

    private func show(_ src: String) async {
        imageSrc = src
        image = src.isEmpty ? nil : await specAvatarLoadImage(src)
    }

    @MainActor private func pickPhoto() async {
        busy = true
        let src = specString(await pickImageFile())
        if src.isEmpty { busy = false; return }
        let small = specString(await downscaleToDataUrl(src, sourceMaxDim, 0.85))
        let a = specNum(await imageAspect(small))
        busy = false
        srcAspect = a > 0 ? a : 1
        pickedSrc = small
        await show(small)
        resetCrop()
        framing = true
        confirmDelete = false
        cropOpen = true
    }

    @MainActor private func onChipTap() async {
        if isReadOnly { return }
        if hasAvatar { await openEditor(); return }
        await pickPhoto()
    }

    @MainActor private func openEditor() async {
        cropError = ""
        confirmDelete = false
        if adjustSrc.isEmpty {
            srcAspect = 1
            await show(current)
            framing = false
            resetCrop()
            cropOpen = true
            return
        }
        busy = true
        let src = adjustSrc
        let a = specNum(await imageAspect(src))
        busy = false
        srcAspect = a > 0 ? a : 1
        await show(src)
        framing = true
        applyInitialCrop()
        cropOpen = true
    }

    private func cancelCrop() {
        cropOpen = false
        confirmDelete = false
        pickedSrc = committedPick
        resetCrop()
    }

    @MainActor private func applyCrop() async {
        if !framing { return }
        cropError = ""
        busy = true
        let f = fit
        let ox = specAvatarCropOffset(panTx, f.panMaxX)
        let oy = specAvatarCropOffset(panTy, f.panMaxY)
        let dataUrl = specString(await cropAvatarToDataUrl(imageSrc, zoom, ox, oy, cropSize))
        busy = false
        if dataUrl.isEmpty {
            cropError = SpecAvatarWords.text("Couldn't process that photo. Try uploading it again.")
            return
        }
        cropOpen = false
        committedPick = pickedSrc
        let payload: [String: Any] = [
            "dataUrl": dataUrl,
            "source": pickedSrc,
            "zoom": zoom,
            "offsetX": ox,
            "offsetY": oy,
        ]
        onDispatch?("change", [payload] as [Any])
    }

    private func removePhoto() {
        confirmDelete = false
        cropOpen = false
        pickedSrc = ""
        committedPick = ""
        resetCrop()
        onDispatch?("remove", [] as [Any])
    }

    private func setZoom(_ v: Double) {
        zoom = min(max(v, 1), 3)
        let f = fit
        panTx = min(max(panTx, -f.panMaxX), f.panMaxX)
        panTy = min(max(panTy, -f.panMaxY), f.panMaxY)
    }

    // ── Gestures ────────────────────────────────────────────────────────────

    private var drag: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { g in
                if !framing || pinchBase != nil { return }
                let t = g.translation
                let base = dragBase ?? CGPoint(x: panTx - Double(t.width), y: panTy - Double(t.height))
                if dragBase == nil { dragBase = base }
                let f = fit
                panTx = min(max(Double(base.x) + Double(t.width), -f.panMaxX), f.panMaxX)
                panTy = min(max(Double(base.y) + Double(t.height), -f.panMaxY), f.panMaxY)
            }
            .onEnded { _ in dragBase = nil }
    }

    /// Zooms about the fingers through pzZoomAt's geometry, as the web's
    /// onPinch: the fit is the zoom-1 layout, the ceiling 3x.
    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { g in
                if !framing { return }
                let base = pinchBase ?? (zoom, panTx, panTy)
                if pinchBase == nil { pinchBase = base }
                let s = Self.side
                let f1 = specAvatarPreviewFit(srcAspect, 1, s)
                let v = specPzZoomAt(base.z, base.tx, base.ty, Double(g.magnification), Double(g.startLocation.x), Double(g.startLocation.y), s, s, f1.w, f1.h, 3)
                zoom = v.s
                panTx = v.tx
                panTy = v.ty
                dragBase = nil
            }
            .onEnded { _ in pinchBase = nil; dragBase = nil }
    }

    // ── Views ───────────────────────────────────────────────────────────────

    private var chip: some View {
        let side = chipSide
        let r = specAvatarRadius(radius, side: side)
        let url = current
        return Button(action: { Task { @MainActor in await onChipTap() } }) {
            ZStack {
                chipColor()
                if !iconName.isEmpty {
                    Image(systemName: specIconName(iconName))
                        .font(.system(size: 28))
                        .foregroundStyle(Color.white)
                } else {
                    Text(verbatim: specString(_unwrapOptional(initials) ?? ""))
                        .font(.system(size: max(11, side * 0.32), weight: .semibold))
                        .foregroundStyle(Color.white)
                }
                if hasAvatar, let ui = chipImage, chipImageFor == url {
                    Image(uiImage: ui).resizable().scaledToFill()
                }
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: r))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isReadOnly || busy)
        .accessibilityLabel(chipLabel)
        .overlay(alignment: .bottomTrailing) {
            if !isReadOnly {
                ZStack {
                    Circle().fill(ThemeManager.shared.color("interactive"))
                    Image(systemName: hasAvatar ? "camera.fill" : "plus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ThemeManager.shared.color("on-interactive"))
                }
                .frame(width: 20, height: 20)
                .overlay(Circle().stroke(ThemeManager.shared.color("surface"), lineWidth: 2))
                .offset(x: 3, y: 3)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .task(id: url) {
            guard !url.isEmpty else { chipImage = nil; chipImageFor = ""; return }
            let ui = await specAvatarLoadImage(url)
            if Task.isCancelled { return }
            chipImage = ui
            chipImageFor = url
        }
    }

    private var stage: some View {
        let s = Self.side
        let f = fit
        let r = specAvatarRadius(radius, side: s)
        return ZStack {
            Color.black
            if let ui = image {
                Image(uiImage: ui)
                    .resizable()
                    .frame(width: specPzFinite(f.w), height: specPzFinite(f.h))
                    .offset(x: specPzFinite(panTx), y: specPzFinite(panTy))
            }
        }
        .frame(width: s, height: s)
        .clipShape(RoundedRectangle(cornerRadius: r))
        .contentShape(Rectangle())
        .gesture(drag)
        .simultaneousGesture(pinch)
        .accessibilityElement()
        .accessibilityLabel(SpecAvatarWords.text("Photo framing"))
        .accessibilityValue(SpecAvatarWords.text("Zoom {n}%", ["n": String(Int((zoom * 100).rounded()))]))
        .accessibilityIdentifier("avatar-crop-stage")
    }

    private var editor: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Text(SpecAvatarWords.text(framing ? "Drag to move it. Pinch or use the slider to zoom." : "Replace it to reframe."))
                    .font(.footnote)
                    .foregroundStyle(ThemeManager.shared.color("text-tertiary"))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                stage
                if !framing {
                    Text(SpecAvatarWords.text("This photo was saved before reframing was available."))
                        .font(.footnote)
                        .foregroundStyle(ThemeManager.shared.color("text-secondary"))
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity)
                        .background(ThemeManager.shared.color("surface-sunken"), in: RoundedRectangle(cornerRadius: 8))
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                }
                if !cropError.isEmpty {
                    Text(cropError)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(ThemeManager.shared.color("destructive"))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .specLiveRegion([cropError], assertive: true)
                }
                HStack(spacing: 10) {
                    Text(SpecAvatarWords.text("Zoom"))
                        .font(.subheadline)
                        .foregroundStyle(ThemeManager.shared.color("text-secondary"))
                    Slider(value: Binding(get: { zoom }, set: { setZoom($0) }), in: 1...3)
                        .disabled(!framing || busy)
                        .accessibilityLabel(SpecAvatarWords.text("Zoom"))
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                Spacer(minLength: 12)
                if confirmDelete {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(SpecAvatarWords.text("Delete this photo?"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(ThemeManager.shared.color("text-primary"))
                        Text(SpecAvatarWords.text(iconName.isEmpty ? "Your initials will show instead." : "The placeholder icon will show instead."))
                            .font(.footnote)
                            .foregroundStyle(ThemeManager.shared.color("text-tertiary"))
                        HStack(spacing: 8) {
                            Button(action: { confirmDelete = false }) {
                                Text(SpecAvatarWords.text("Keep Photo")).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.bordered)
                            Button(role: .destructive, action: { removePhoto() }) {
                                Text(SpecAvatarWords.text("Delete")).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(ThemeManager.shared.color("destructive"))
                        }
                        .padding(.top, 10)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                } else {
                    VStack(spacing: 0) {
                        Divider()
                        Button(action: { Task { @MainActor in await pickPhoto() } }) {
                            Text(SpecAvatarWords.text("Replace Photo"))
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(busy ? ThemeManager.shared.color("text-tertiary") : ThemeManager.shared.color("interactive"))
                        .disabled(busy)
                        .padding(.horizontal, 16)
                        if canDelete {
                            Divider()
                            Button(action: { confirmDelete = true }) {
                                Text(SpecAvatarWords.text("Delete Photo"))
                                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(busy ? ThemeManager.shared.color("text-tertiary") : ThemeManager.shared.color("destructive"))
                            .disabled(busy)
                            .padding(.horizontal, 16)
                        }
                        Divider()
                    }
                    .padding(.bottom, 12)
                }
            }
            .padding(.top, 4)
            .navigationTitle(SpecAvatarWords.text("Edit your photo"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(SpecAvatarWords.text(framing ? "Cancel" : "Close")) { cancelCrop() }
                        .disabled(busy)
                }
                if framing {
                    ToolbarItem(placement: .confirmationAction) {
                        if busy {
                            HStack(spacing: 6) { ProgressView(); Text(SpecAvatarWords.text("Saving…")) }
                                .accessibilityElement(children: .combine)
                        } else {
                            Button(SpecAvatarWords.text("Save")) { Task { @MainActor in await applyCrop() } }
                                .fontWeight(.semibold)
                        }
                    }
                }
            }
        }
        .interactiveDismissDisabled(busy)
    }

    var body: some View {
        chip
            .sheet(isPresented: Binding(get: { cropOpen }, set: { open in if !open && cropOpen { cancelCrop() } })) {
                editor
            }
            // The host may load the original after the chip was tapped
            // (PhotoAvatar fetches it): an editor open without framing for
            // want of it reframes when it lands, as AvatarPicker's watch.
            .onChange(of: source) { _, s in
                if !cropOpen || framing || confirmDelete || s.isEmpty { return }
                Task { @MainActor in await openEditor() }
            }
    }
}

/// `autoFocus` / `focus:` for a field that has no `autofocus:` of its own:
/// SecureField, a password (spec#517). It takes the cursor, and the keyboard,
/// when it appears or when the flag turns true, as SpecTextField does.
struct SpecAutofocus: ViewModifier {
    let on: Bool
    @FocusState private var focused: Bool

    func body(content: Content) -> some View {
        content
            .focused($focused)
            .onAppear { if on { focused = true } }
            .onChange(of: on) { f in if f { focused = true } }
    }
}

extension View {
    func specAutofocus(_ on: Bool) -> some View { modifier(SpecAutofocus(on: on)) }
}

/// SpecTextField's multi-line twin (the `textarea` primitive).
struct SpecTextEditor: View {
    @Binding var text: String
    let autofocus: Bool
    /// Shown while the box is empty, as the web's `placeholder` is. TextEditor
    /// has none of its own; the overlay sits at the editor's text inset and
    /// takes the font the call site applies.
    let placeholder: String
    let maxLength: Int?
    let onCommit: ((String) -> Void)?
    /// `readonly:` shows the text and takes no edit or focus; `disabled:` does
    /// the same and dims the box, as the web's opacity 0.5 (Vector
    /// bwoody77/vector#4938: the charter Messages draft stayed editable while
    /// it was sending).
    let readOnly: Bool
    let disabled: Bool
    /// `on blur`, a beat after the commit, as SpecTextField runs it.
    let onBlur: (() -> Void)?
    @State private var local: String = ""
    @State private var seeded = false
    @State private var pending: Task<Void, Never>? = nil
    @State private var commitBase: String = ""
    @State private var focusId = UUID()
    @State private var echo = SpecFieldEcho()
    @FocusState private var focused: Bool

    /// The registry textarea's height in lines (Vector bwoody77/vector#4929):
    /// `rows` lines when empty, growing with the text to the upper bound,
    /// then scrolling inside itself. nil keeps the old sizing, where the call
    /// site's frame decides (the primitive `textArea`'s `height:` floor).
    let lines: ClosedRange<Int>?
    @State private var contentHeight: CGFloat = 0
    @State private var lineHeight: CGFloat = 0

    init(text: Binding<String>, autofocus: Bool = false, placeholder: String = "", maxLength: Int? = nil, onCommit: ((String) -> Void)? = nil, lines: ClosedRange<Int>? = nil, readOnly: Bool = false, disabled: Bool = false, onBlur: (() -> Void)? = nil) {
        self._text = text; self.autofocus = autofocus; self.placeholder = placeholder; self.maxLength = maxLength; self.onCommit = onCommit; self.lines = lines
        self.readOnly = readOnly; self.disabled = disabled; self.onBlur = onBlur
    }

    private var locked: Bool { readOnly || disabled }

    // UITextView's text inset: 8pt above and below, 5pt of line padding a side.
    private static let insetV: CGFloat = 16
    private static let insetH: CGFloat = 5

    /// The editor's height for `lines`: the measured text, clamped to the
    /// range. Before the first measurement, the low end at a body line.
    private var fittedHeight: CGFloat? {
        guard let lines else { return nil }
        let line = lineHeight > 0 ? lineHeight : 22
        let text = contentHeight > 0 ? contentHeight : line
        let h = min(max(text, line * CGFloat(lines.lowerBound)), line * CGFloat(lines.upperBound))
        return ceil(h + Self.insetV)
    }

    /// Two hidden Texts in the editor's font and width: the draft (a trailing
    /// newline still counts as a line, hence the space) and one line. A
    /// TextEditor reports no content height of its own.
    @ViewBuilder private var measure: some View {
        if lines != nil {
            ZStack(alignment: .topLeading) {
                Text(verbatim: local + " ")
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
                        if abs(h - contentHeight) >= 0.5 { contentHeight = h }
                    }
                Text(verbatim: " ")
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
                        if abs(h - lineHeight) >= 0.5 { lineHeight = h }
                    }
            }
            .padding(.horizontal, Self.insetH)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .hidden()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    // `on change` on focus loss, when the text moved (Vector #1954); Return
    // is a newline here, as in a web textarea. SpecTextField.commit's rule.
    @discardableResult
    private func commit() -> Bool {
        guard let onCommit else { return false }
        if local == commitBase { return false }
        commitBase = local
        let v = local
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { onCommit(v) }
        return true
    }

    // A tap's blur (SpecFocusedField, Vector #2696): commit now, then give up
    // the keyboard; the focus edge that follows finds nothing left to commit.
    private func blurForTap() -> Bool {
        flush()
        let changed = commit()
        let told = blurred()
        blurRan = true
        SpecKeyboardDone.dismiss()
        return changed || told
    }

    @State private var blurRan = false
    @discardableResult
    private func blurred() -> Bool {
        guard let onBlur else { return false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { onBlur() }
        return true
    }

    // `maxLength:` (Vector #2087), SpecTextField's cut-back: a typed or pasted
    // edit past the cap is trimmed before it is written. A negative cap is the
    // DOM's "no limit".
    private func clipped(_ v: String) -> String {
        if let m = maxLength, m >= 0, v.count > m { return String(v.prefix(m)) }
        return v
    }

    var body: some View {
        TextEditor(text: $local)
            .frame(height: fittedHeight)
            .background(alignment: .topLeading) { measure }
            .overlay(alignment: .topLeading) {
                if local.isEmpty && !placeholder.isEmpty {
                    Text(verbatim: placeholder)
                        .foregroundStyle(Color(.placeholderText))
                        .padding(.top, 8).padding(.leading, 5)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .focused($focused)
            // Read-only or disabled: no keyboard, no edit. A box that locks
            // while focused (Send tapped with the keyboard up) lets it go.
            .disabled(locked)
            .opacity(disabled ? 0.5 : 1)
            .onChange(of: locked) { l in if l { focused = false } }
            .onAppear { if !seeded { local = text; commitBase = text; seeded = true }; SpecKeyboardDone.install(); if autofocus && !locked { focused = true } }
            // While focused, a change to `text` is usually the echo of this
            // field's own deferred write and must not stomp newer keystrokes.
            // But one that arrives with NO write in flight came from somewhere
            // else — a stepper's +/- (Vector's W&B weight pad, #832) — and
            // ignoring it left the field showing 0 under a seat that read 10.
            // A late echo of an older write is never shown (SpecFieldEcho, #6630).
            .onChange(of: text) { v in
                if v == local || echo.isStale(v, at: ProcessInfo.processInfo.systemUptime) { return }
                if !focused || pending == nil { echo.reset(); local = v; commitBase = v }
            }
            .onChange(of: local) { v in
                if v == text { pending?.cancel(); pending = nil; return }
                // Only what the user types: a longer value the page itself
                // sets is left alone, as the web's is.
                let c = focused ? clipped(v) : v
                if c != v { local = c; return }
                deferWrite(v)
            }
            .onChange(of: focused) { f in
                if f { commitBase = local; blurRan = false; SpecFocusedField.focused(focusId) { blurForTap() } }
                else {
                    SpecFocusedField.blurred(focusId); flush(); commit()
                    if blurRan { blurRan = false } else { blurred() }
                }
            }
            .onDisappear { if pending != nil { flush() }; SpecFocusedField.blurred(focusId) }
            // The box around it (`data-field:`) focuses it for focusFormField (spec#427).
            .specFormFieldControl { focused = true }
            .onChange(of: autofocus) { f in if f && !locked { focused = true } }
    }

    private func deferWrite(_ v: String) {
        pending?.cancel()
        pending = Task {
            try? await Task.sleep(nanoseconds: 150_000_000)
            if Task.isCancelled { return }
            await MainActor.run { if text != v { send(v) }; pending = nil }
        }
    }

    private func flush() {
        pending?.cancel()
        pending = nil
        if text != local { send(local) }
    }

    private func send(_ v: String) {
        echo.wrote(v, at: ProcessInfo.processInfo.systemUptime)
        text = v
    }
}
#endif

/// The registry textarea's line range on iOS (Vector bwoody77/vector#4929):
/// opens at `rows` (4 when unusable, the component's default) and grows to
/// max(rows, 6) lines before it scrolls inside itself.
func specTextareaLines(_ rows: Any?) -> ClosedRange<Int> {
    let d = specNum(rows)
    let r = d.isFinite && d >= 1 ? Int(d) : 4
    return r...max(r, 6)
}

/// Maps Lucide icon names (used in Spec) to SF Symbols equivalents. Lucide
/// draws outlines, so each maps to the outline symbol, not its `.fill`: Menu's
/// grocery house button drew a solid house where the web has an outline
/// (I-9928). A filled symbol stays only where it marks a set state beside an
/// outline one (bookmark-check, square-check).
/// Its keys are also IOS_MAPPED_ICON_NAMES (ios-icon-names.ts), which the iOS
/// build's unmapped-name warning reads: add a name to both (I-9530).
func specIconName(_ lucide: String) -> String {
    let map: [String: String] = [
        // Navigation & Actions
        "home": "house",
        // Lucide renamed home → house and ships log-in beside log-out; Vector's
        // More rows ("Log In as User…") drew the placeholder (Vector #1550).
        "house": "house",
        "arrow-left": "chevron.left",
        "arrow-right": "chevron.right",
        "plus": "plus",
        "edit": "pencil",
        // Lucide's own names for two glyphs the shop app's check rows use
        // (2026-10-14): both rendered the placeholder before this.
        "pencil": "pencil",
        "history": "clock.arrow.circlepath",
        "check": "checkmark",
        "check-circle": "checkmark.circle",
        "circle": "circle",
        "x": "xmark",
        "menu": "line.3.horizontal",
        "search": "magnifyingglass",

        // Content
        "list": "list.bullet",
        "clipboard": "doc.on.clipboard",
        "flag": "flag",
        "flag-off": "flag.slash",
        "layout": "rectangle.grid.2x2",
        "eye": "eye",
        "eye-off": "eye.slash",
        "eye-closed": "eye.slash",
        "star": "star",
        "bookmark": "bookmark",
        "bookmark-check": "bookmark.fill",
        "user": "person",
        "globe": "globe",
        "info": "info.circle",
        "settings": "gearshape",
        "monitor": "desktopcomputer",

        // Status & Feedback
        "alert-triangle": "exclamationmark.triangle",
        "bell": "bell",
        "loader": "arrow.triangle.2.circlepath",
        "clock": "clock",
        "zap": "bolt",
        "activity": "waveform.path.ecg",

        // Charts & Data
        "bar-chart": "chart.bar",
        "chart-column": "chart.bar",
        "palette": "paintpalette",

        // Added 2026-09-15. Every name below was verified against
        // NSImage(systemSymbolName:) rather than guessed — a wrong name is
        // indistinguishable from a missing one at runtime (see the fallback).
        // Chevrons & movement
        "chevron-down": "chevron.down",
        "chevron-up": "chevron.up",
        "chevron-left": "chevron.left",
        "chevron-right": "chevron.right",
        "chevrons-up-down": "chevron.up.chevron.down",
        "more-horizontal": "ellipsis",
        "ellipsis": "ellipsis",
        // SF Symbols has no upright ellipsis: the emitter turns a literal one
        // (iconTurn); a name known only at runtime lies flat.
        "ellipsis-vertical": "ellipsis",
        "more-vertical": "ellipsis",
        "rotate-ccw": "arrow.counterclockwise",
        "rotate-cw": "arrow.clockwise",
        "refresh-cw": "arrow.clockwise",
        "external-link": "arrow.up.right.square",

        // Status
        "circle-alert": "exclamationmark.circle",
        "alert-circle": "exclamationmark.circle",
        "circle-check": "checkmark.circle",
        "x-circle": "xmark.circle",
        "shield": "shield",
        "shield-check": "checkmark.shield",
        "wifi": "wifi",
        "wifi-off": "wifi.slash",

        // Content & documents
        "file-text": "doc.text",
        "file": "doc",
        "paperclip": "paperclip",
        "image": "photo",
        "copy": "doc.on.doc",
        "save": "square.and.arrow.down",
        "printer": "printer",
        "qr-code": "qrcode",
        "scan": "viewfinder",
        "scan-line": "viewfinder",
        "scan-qr-code": "qrcode.viewfinder",
        "book": "book",
        "book-open": "book.pages",
        "graduation-cap": "graduationcap",
        "link": "link",
        "filter": "line.3.horizontal.decrease.circle",
        "sliders-horizontal": "slider.horizontal.3",

        // People & comms
        "mail": "envelope",
        "send": "paperplane",
        "phone": "phone",
        "users": "person.2",
        "user-plus": "person.badge.plus",
        "inbox": "tray",
        "message-square": "message",
        "pen-line": "pencil.line",
        "lock": "lock",
        "unlock": "lock.open",
        "log-out": "rectangle.portrait.and.arrow.right",
        "log-in": "arrow.right.to.line",

        // Money
        "credit-card": "creditcard",
        // Vector's flight-school More screen (2026-10-16): Charges and Fuel
        // Receipts drew the dashed question mark.
        "wallet": "wallet.bifold",
        "receipt": "receipt",
        "file-search": "doc.text.magnifyingglass",
        "dollar-sign": "dollarsign.circle",

        // Time & media
        "calendar": "calendar",
        "calendar-days": "calendar",
        "timer": "timer",
        "play": "play",
        "pause": "pause",
        "square": "square",
        "square-check": "checkmark.square.fill",
        "square-check-big": "checkmark.square.fill",
        "minus": "minus",
        "camera": "camera",
        "trash": "trash",
        "trash-2": "trash",
        "download": "arrow.down.circle",
        "upload": "arrow.up.circle",

        // Aviation / ops — the charter and maintenance entries lean on these
        "plane": "airplane",
        "map-pin": "mappin.circle",
        "map": "map",
        "navigation": "location.north",
        "gauge": "gauge.medium",
        "thermometer": "thermometer.medium",
        "droplet": "drop",
        "fuel": "fuelpump",
        // Ground, lodging and bookings — the charter pilot app's destination
        // card (2026-10-05). Unmapped names fall to the dashed question mark
        // below, which is what a car and a hotel row showed on the phone.
        "truck": "truck.box",
        "car": "car",
        "bus": "bus",
        "moon": "moon",
        "bed": "bed.double",
        "bed-double": "bed.double",
        "hotel": "bed.double",
        "building": "building.2",
        "clipboard-check": "checklist",
        "clipboard-list": "list.clipboard",
        "wrench": "wrench.and.screwdriver",
        "cloud": "cloud",
        "wind": "wind",
        // ParFlight's round rows and Play tab (bwoody77/discgolf#18).
        "target": "target",
        "disc-3": "opticaldisc",
        // ColumnChooser's drag handle and trigger (I-9530): iOS's own reorder
        // handle, and three columns side by side.
        "grip-vertical": "line.3.horizontal",
        "columns-3": "rectangle.split.3x1",
        // Menu's Recipes and cooking pages (bwoody77/menu#25): a recipe with no
        // picture, Sort, Start cooking, a step's timers and its voice line (Listen:
        // bwoody77/menu#39).
        "arrow-up-down": "arrow.up.arrow.down",
        "bell-ring": "bell.and.waves.left.and.right",
        "chef-hat": "frying.pan",
        "image-plus": "photo.badge.plus",
        "mic": "mic",
        "mic-off": "mic.slash",
        "music": "music.note",
        "square-play": "play.rectangle",
        "table": "tablecells",
        "triangle-alert": "exclamationmark.triangle",
        "utensils": "fork.knife",
        "volume-2": "speaker.wave.2",
    ]
    // An unmapped name used to be returned verbatim. A lucide name is not an
    // SF Symbol, so Image(systemName:) drew NOTHING — the charter login's icon
    // tile was a plain violet square with no glyph and no warning. A visible
    // placeholder makes a missing mapping something you can see and fix.
    return map[lucide] ?? "questionmark.square.dashed"
}

struct SpecStatusPill: View {
    let status: String
    private var label: String {
        switch status {
        case "done": return "Done"
        case "in-progress": return "In Progress"
        case "todo": return "Todo"
        default: return status.capitalized
        }
    }
    private var color: Color {
        switch status {
        case "done": return .green
        case "in-progress": return .orange
        default: return .gray
        }
    }
    var body: some View {
        Text(label)
            .font(.caption2.bold())
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.12), in: Capsule())
    }
}

/// The registry `Accordion(items, multiple)` on iOS (I-6770): one native
/// DisclosureGroup per `{ id, title, content }` item, every section closed at
/// first, like accordion.spec. The open ids are view-local, as the web
/// component's `@state openIds` is: opening a section in single mode closes
/// the other, `multiple` keeps both, and every open or close calls `onChange`
/// once with the new open ids (the items' own id values, in opening order).
/// The chevron is the native one, not the web's +/−, and an open section shows
/// all of its text: there is no 500px cut-off. It used to lower to ONE
/// DisclosureGroup from `title` / `expanded` props the component does not
/// have, so `Accordion(items: faq)` drew one empty header and no sections.
struct SpecAccordion: View {
    let items: Any?
    var multiple: Any? = false
    var onChange: (([Any]) -> Void)? = nil
    @State private var openKeys: [String] = []

    /// accordion.spec's `toggle(id)`: closing removes the id; opening replaces
    /// the list in single mode and appends in multiple mode.
    static func toggled(_ open: [String], _ key: String, multiple: Bool) -> [String] {
        if open.contains(key) { return open.filter { $0 != key } }
        return multiple ? open + [key] : [key]
    }

    private struct Row { let key: String; let title: String; let content: String }

    private var rows: [Row] {
        (items as? [Any] ?? []).map { item in
            let d = item as? [String: Any] ?? [:]
            return Row(key: specString(d["id"]), title: specString(d["title"]), content: specString(d["content"]))
        }
    }

    /// The open ids as the handler gets them: each item's own `id` value (a
    /// number stays a number), matched by its string form.
    static func idValues(_ keys: [String], items: Any?) -> [Any] {
        var byKey: [String: Any] = [:]
        for item in items as? [Any] ?? [] {
            guard let id = (item as? [String: Any])?["id"] else { continue }
            if byKey[specString(id)] == nil { byKey[specString(id)] = id }
        }
        return keys.map { byKey[$0] ?? $0 }
    }

    private func toggle(_ key: String) {
        let next = Self.toggled(openKeys, key, multiple: specTruthy(multiple))
        openKeys = next
        onChange?(Self.idValues(next, items: items))
    }

    var body: some View {
        let rows = self.rows
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                DisclosureGroup(isExpanded: Binding(
                    get: { openKeys.contains(row.key) },
                    set: { open in if open != openKeys.contains(row.key) { toggle(row.key) } }
                )) {
                    Text(row.content)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 8)
                } label: {
                    Text(row.title).foregroundStyle(.primary)
                }
                .padding(12)
                if i < rows.count - 1 { Divider() }
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.3), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct SpecStatCard: View {
    let title: String
    let value: Any?
    var total: Any? = nil
    let color: Color
    let icon: String
    var gradientFrom: Color = Color.blue.opacity(0.1)
    var gradientTo: Color = Color.blue.opacity(0.2)

    private var count: Int {
        if let d = value as? Double { return Int(d) }
        if let i = value as? Int { return i }
        return 0
    }
    private var totalCount: Int? {
        guard let t = total else { return nil }
        if let d = t as? Double { return Int(d) }
        if let i = t as? Int { return i }
        return nil
    }
    private var percentage: String? {
        guard let t = totalCount, t > 0 else { return nil }
        return "\(count * 100 / t)%"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(color)
                Spacer()
                if let pct = percentage {
                    Text(pct)
                        .font(.caption.bold())
                        .foregroundStyle(color)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(color.opacity(0.12), in: Capsule())
                }
            }
            Text("\(count)")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
            HStack(spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let tc = totalCount, tc > 0 {
                    ProgressView(value: Double(count) / Double(tc))
                        .tint(color)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [gradientFrom, gradientTo],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 16)
        )
    }
}

struct SpecPriorityPill: View {
    let priority: String
    private var color: Color {
        switch priority {
        case "critical": return .red
        case "high": return .red.opacity(0.8)
        case "medium": return .orange
        default: return .gray
        }
    }
    var body: some View {
        Text(priority.capitalized)
            .font(.caption2)
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.08), in: Capsule())
    }
}

// MARK: - DOM shims

/// `event.stopPropagation()` / `preventDefault()` on a platform with no DOM.
///
/// These exist on the web to stop an event bubbling to an ancestor listener.
/// SwiftUI has no bubbling to stop — a Button's action does not propagate to the
/// row behind it — so what they buy in a browser is the DEFAULT here, and doing
/// nothing is the honest translation rather than a missing feature.
///
/// Named rather than emitted as an empty statement so it is greppable: seeing
/// specDomNoop() in generated Swift should lead a reader to this comment.
@inline(__always)
@discardableResult
func specDomNoop() -> Any? { return nil }

// MARK: - HTTP / JSON

/// Resolve a spec URL against the configured base, for a device or simulator.
private func __specResolveURL(_ url: Any) -> URL? {
    guard let urlStr = url as? String else { return nil }
    // SpecBaseURL.absolutize is the ONE rule for what an endpoint means, shared
    // with DataSource.buildUrl. A relative "/api/…" has no scheme and no host,
    // and URLSession rejects it with -1002; this used to only rewrite a url that
    // already said localhost, so a relative one went out as-is and could never
    // fetch.
    return URL(string: SpecBaseURL.absolutize(urlStr))
}

/// Apply a spec `options` map (method / body / headers) to a request.
private func __specApplyOptions(_ options: Any?, to req: inout URLRequest) {
    guard let opts = options as? [String: Any] else { return }
    if let m = opts["method"] as? String { req.httpMethod = m }
    if let body = opts["body"], !(body is NSNull) {
        if let s = body as? String { req.httpBody = s.data(using: .utf8) }
        else if let d = try? JSONSerialization.data(withJSONObject: body) { req.httpBody = d }
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
    }
    if let headers = opts["headers"] as? [String: Any] {
        for (k, v) in headers { req.setValue(specString(v), forHTTPHeaderField: k) }
    }
}

/// `fetchResult(url, options)` — a request whose STATUS the caller can read.
///
/// Answers `{ ok, status, body, timedOut }` and NEVER throws, which is the whole
/// point: `__specFetch` below hands back the body and nothing else, so an author
/// cannot tell a success from a refusal, and `fn` has no try/catch to recover
/// with. Mirrors the web runtime's `__specFetchResult` field for field.
///
/// `options.timeoutMs` caps the request, and `timedOut` distinguishes "nothing
/// answered in time" from "the server said no" — a caller that conflates them
/// tells the user the wrong thing.
///
/// A 401 still fires `SpecAuth.unauthorizedHandler`, exactly as the DataSource
/// path does, so a stale session is handled the same way however it is noticed.
@discardableResult
func __specFetchResult(_ url: Any, _ options: Any? = nil) async -> Any? {
    guard let u = __specResolveURL(url) else {
        return ["ok": false, "status": 0.0, "timedOut": false,
                "body": ["error": "Invalid URL"] as [String: Any]] as [String: Any]
    }
    var req = URLRequest(url: u)
    __specApplyOptions(options, to: &req)
    applyAuthHeaders(to: &req)

    var timedOut = false
    // SPEC_SOURCE_DELAY_MS / SPEC_SOURCE_FAIL_ONCE slow or fail this request
    // as they do a @source's, so a screen that loads with fetchResult can test
    // its first-load state (Vector #2677). A no-op outside DEBUG; a forced
    // failure reads as offline, status 0, below.
    if let opts = options as? [String: Any], let ms = opts["timeoutMs"] {
        let seconds = specDouble(ms) / 1000.0
        if seconds > 0 { req.timeoutInterval = seconds }
    }

    do {
        try await specSourceBeforeFetch(url: u.absoluteString)
        let (data, response) = try await URLSession.shared.data(for: req)
        let http = response as? HTTPURLResponse
        let status = http?.statusCode ?? 0
        if status == 401 { SpecAuth.unauthorizedHandler?() }
        // An empty body is `nil`, not a parse failure — 204 and a bare 200 are
        // ordinary answers and must not read as errors.
        let body: Any? = data.isEmpty
            ? nil
            : try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        return ["ok": (200...299).contains(status),
                "status": Double(status),
                "timedOut": false,
                "body": body as Any] as [String: Any]
    } catch {
        // URLSession reports a timeout as .timedOut; everything else here is a
        // transport failure (offline, DNS, refused), which is status 0 on the
        // web side too.
        if let urlErr = error as? URLError, urlErr.code == .timedOut { timedOut = true }
        return ["ok": false,
                "status": 0.0,
                "timedOut": timedOut,
                "body": ["error": timedOut ? "Request timed out" : error.localizedDescription] as [String: Any]] as [String: Any]
    }
}

/// Async HTTP fetch — bridges spec's `fetch(url, options)` to URLSession.
/// Returns the decoded JSON body as Any (or nil on error).
///
/// NAMED `__specFetch`, not `fetch`. astToIR rewrites every `fetch(...)` in spec
/// source to `__specFetch(...)` for both targets, and this helper was called
/// `fetch` — so an action calling it emitted an undefined identifier and the iOS
/// build failed. It went unnoticed because the one app driving this target
/// reaches the network through an @extern api.js instead, so `fetch()` in an
/// action had never actually been compiled for iOS.
@discardableResult
func __specFetch(_ url: Any, _ options: Any? = nil) async -> Any? {
    guard let u = __specResolveURL(url) else { return nil }
    var req = URLRequest(url: u)
    if let opts = options as? [String: Any] {
        if let m = opts["method"] as? String { req.httpMethod = m }
        if let body = opts["body"] {
            if let s = body as? String { req.httpBody = s.data(using: .utf8) }
            else if let d = try? JSONSerialization.data(withJSONObject: body) { req.httpBody = d }
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let headers = opts["headers"] as? [String: Any] {
            for (k, v) in headers { req.setValue(specString(v), forHTTPHeaderField: k) }
        }
    }
    // Auth headers from SpecAuth.headerProvider, filling gaps only — so an
    // explicit Authorization in `options.headers` above still wins.
    //
    // This is the path a ported api.js takes. `fetch()` in a Spec action is how
    // apiGetSafe / apiPostSafe reach the server once they are fn rather than
    // @extern, and without this they would go out bare and 401 — the same
    // failure the DataSource path had.
    applyAuthHeaders(to: &req)
    do {
        let (data, _) = try await URLSession.shared.data(for: req)
        if data.isEmpty { return nil }
        return try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    } catch {
        return nil
    }
}

/// Bridges JS `JSON.stringify()` and `JSON.parse()`.
enum JSON {
    static func stringify(_ value: Any?) -> String {
        guard let v = value else { return "null" }
        if let data = try? JSONSerialization.data(withJSONObject: v, options: [.fragmentsAllowed]),
           let s = String(data: data, encoding: .utf8) {
            return s
        }
        return "null"
    }
    static func parse(_ text: Any?) -> Any? {
        guard let s = specString(text).data(using: .utf8) else { return nil }
        return try? JSONSerialization.jsonObject(with: s, options: [.fragmentsAllowed])
    }
}

// MARK: - Extern stubs (JS functions not yet available in iOS)

/// Stub for @extern functions that reference JavaScript modules.
/// These are no-ops in the iOS target until native implementations exist.
func applyPrimaryColor(_ args: Any...) {}
func applySurfaceColors(_ args: Any...) {}
func applyTextColors(_ args: Any...) {}
func applyRadiusPreset(_ args: Any...) {}
func applyFontFamily(_ args: Any...) {}
func applyMotionPreset(_ args: Any...) {}
func applyElevationPreset(_ args: Any...) {}
func getSurfaceTint(_ args: Any...) -> Any { return "#f5f5f5" }
func getTextSuggestion(_ args: Any...) -> Any { return "#333333" }
func startBuilderPreview(_ args: Any...) {}
func cancelBuilderPreview(_ args: Any...) {}
func saveBuilderAsTheme(_ args: Any...) {}
/// theme-builder.js's builderField(name) reads the web theme registry, which
/// iOS lacks, so each ThemeBuilder field starts at its default here, as
/// BUILDER_FIELD_DEFAULTS in packages/theme-builder/theme-fields.js lists them.
func builderField(_ args: Any...) -> Any {
    switch args.first as? String ?? "" {
    case "primaryHex": return "#1677ff"
    case "bgHex": return "#ffffff"
    case "surfaceHex": return "#f7f7f8"
    case "surfaceRaisedHex": return "#ffffff"
    case "borderHex": return "#dce0e5"
    case "textPrimaryHex": return "#202732"
    case "textSecondaryHex": return "#496183"
    case "radiusPreset": return "default"
    case "fontPreset": return "system"
    case "motionPreset": return "normal"
    case "shadowPreset": return "default"
    default: return ""
    }
}
func strangerThingsTransition(_ args: Any...) {}

/// Safely convert Any/Optional to a display string, unwrapping optionals.
func specString(_ val: Any?) -> String {
    guard let v = val else { return "" }
    // A JSON null is NSNull, not nil, and String(describing:) prints it as
    // "<null>": text(row) over a server list holding a null showed that word
    // where the web shows nothing (Vector #1689).
    if v is NSNull { return "" }
    if let s = v as? String { return s }
    // A JSON boolean BEFORE the Double branch. JSONSerialization decodes
    // true/false as a CFBoolean NSNumber, which also bridges to Double, so it
    // read "1"/"0" and never equalled a Spec `true` ("true") through specEq —
    // `row.flag == true` was false on iOS for every server flag.
    if let n = v as? NSNumber, CFGetTypeID(n) == CFBooleanGetTypeID() {
        return n.boolValue ? "true" : "false"
    }
    if let d = v as? Double { return specNumberText(d) }
    if let b = v as? Bool { return b ? "true" : "false" }
    if let i = v as? Int { return String(i) }
    // Array.prototype.toString: the elements joined with ",", a null one as
    // nothing. A map is "[object Object]". Swift's own text ("[1.0, 2.0]",
    // "[:]") reached a template, a `+` and a join of a nested list (#1788).
    if let a = v as? [Any] { return a.map { specString($0) }.joined(separator: ",") }
    if v is [String: Any] || v is NSDictionary { return "[object Object]" }
    // Unwrap nested optionals
    let mirror = Mirror(reflecting: v)
    if mirror.displayStyle == .optional {
        if let child = mirror.children.first { return specString(child.value) }
        return ""
    }
    return String(describing: v)
}

/// The event name `emit(name)` raises when the name is computed: the one the
/// compiler gives a literal, and the arm of the parent's switch ("key-down" is
/// "keyDown", "Pick" is "pick"). A nil name is "", which no arm matches.
func specEventName(_ name: Any?) -> String {
    var out = ""
    var hyphen = false
    for c in specString(name) {
        if hyphen {
            hyphen = false
            if c >= "a" && c <= "z" && c.isASCII { out += c.uppercased(); continue }
            out += "-"
        }
        if c == "-" { hyphen = true } else { out.append(c) }
    }
    if hyphen { out += "-" }
    return out.prefix(1).lowercased() + out.dropFirst()
}

/// JS `String(v)` with JS's own text for null ("null"), where specString's
/// "" is one of the deliberate rules: an `indexOf` / `replace` needle, a map
/// key, the text a default `sort` compares.
func specJsString(_ val: Any?) -> String {
    return specIsNil(val) ? "null" : specString(val)
}

/// A number as JS `String(d)` writes it: ECMA-262 Number::toString over the
/// shortest digits that read back as `d`.
///
/// Swift's `description` picks the same shortest digits; only the layout
/// differs. JS writes plain digits from 1e-7 up to 1e21 ("0.000001",
/// "123456789012345680000"), the exponent outside that ("1e-7", "1e+21"), and
/// NaN as "NaN". Swift said "1e-06", "1e-07" and "nan" (#1788). The old
/// `String(Int(d))` TRAPPED on ±Infinity and past Int.max (Vector #1639).
func specNumberText(_ d: Double) -> String {
    if d.isNaN { return "NaN" }
    if d == 0 { return "0" }   // and -0, which JS prints as "0"
    if d.isInfinite { return d < 0 ? "-Infinity" : "Infinity" }
    if d < 0 { return "-" + specNumberText(-d) }
    if d < 1e15, d == d.rounded(.down) { return String(Int64(d)) }
    // digits × 10^(n − k): the (s, k, n) of Number::toString.
    let text = d.description
    var mantissa = Substring(text)
    var exp = 0
    if let e = text.firstIndex(of: "e") {
        mantissa = text[..<e]
        exp = Int(text[text.index(after: e)...].replacingOccurrences(of: "+", with: "")) ?? 0
    }
    var whole = mantissa
    var frac: Substring = ""
    if let dot = mantissa.firstIndex(of: ".") {
        whole = mantissa[..<dot]
        frac = mantissa[mantissa.index(after: dot)...]
    }
    var digits = String(whole) + frac
    var n = whole.count + exp
    while digits.count > 1, digits.first == "0" { digits.removeFirst(); n -= 1 }
    while digits.count > 1, digits.last == "0" { digits.removeLast() }
    let k = digits.count
    if k <= n && n <= 21 { return digits + String(repeating: "0", count: n - k) }
    if 0 < n && n <= 21 { return String(digits.prefix(n)) + "." + digits.dropFirst(n) }
    if -6 < n && n <= 0 { return "0." + String(repeating: "0", count: -n) + digits }
    let e = n - 1
    let sign = e >= 0 ? "+" : "-"
    let lead = k == 1 ? digits : String(digits.prefix(1)) + "." + digits.dropFirst()
    return lead + "e" + sign + String(abs(e))
}

// BEGIN SpecGridTracks (Foundation only: swift-grid-tracks.test.ts compiles and runs it)
/// One column of a CSS track list, in points.
enum SpecGridTrack {
    case fixed(Double)
    case flexible(Double?, Double?)
    /// `repeat(auto-fill | auto-fit, minmax(Npx, …))`: as many columns of at least N as fit.
    case adaptive(Double)
    /// `auto`: as wide as its widest cell (I-9928).
    case auto
}

/// The columns of a `columns:` rule: `repeat(N, …)` written out, a length as a
/// fixed column, `minmax(A, B)` as one that flexes between its lengths, `auto`
/// as a column its content sizes, and `fr` and the rest as a plain flexible
/// column. A rule with nothing in it is one column.
func specGridTracks(_ rule: String) -> [SpecGridTrack] {
    /// Split at `sep` outside parentheses.
    func split(_ s: Substring, _ sep: (Character) -> Bool) -> [Substring] {
        var depth = 0
        return s.split { c in
            if c == "(" { depth += 1 } else if c == ")" { depth -= 1 }
            return depth == 0 && sep(c)
        }
    }
    func args(_ t: Substring, _ name: String) -> [Substring]? {
        guard t.hasPrefix(name + "("), t.hasSuffix(")") else { return nil }
        return split(t.dropFirst(name.count + 1).dropLast()) { $0 == "," }
    }
    func length(_ t: Substring?) -> Double? {
        guard let t = t?.trimmingCharacters(in: .whitespaces) else { return nil }
        if t.hasSuffix("rem") { return Double(t.dropLast(3)).map { $0 * 16 } }
        return Double(t.hasSuffix("px") ? String(t.dropLast(2)) : t)
    }
    func tracks(_ s: Substring) -> [SpecGridTrack] {
        split(s) { $0.isWhitespace }.flatMap { t -> [SpecGridTrack] in
            if let a = args(t, "repeat"), a.count > 1 {
                let count = a[0].trimmingCharacters(in: .whitespaces)
                let inner = a.dropFirst().joined(separator: ",")
                if count == "auto-fill" || count == "auto-fit" {
                    let m = args(Substring(inner.trimmingCharacters(in: .whitespaces)), "minmax")
                    if let min = length(m?.first), min > 0 { return [.adaptive(min)] }
                }
                return Array(repeating: tracks(Substring(inner)), count: max(1, Int(count) ?? 1)).flatMap { $0 }
            }
            if let m = args(t, "minmax") { return [.flexible(length(m.first), m.count > 1 ? length(m[1]) : nil)] }
            if t == "auto" { return [.auto] }
            return [length(t).map { .fixed($0) } ?? .flexible(nil, nil)]
        }
    }
    let all = tracks(Substring(rule))
    return all.isEmpty ? [.flexible(nil, nil)] : all
}
// END SpecGridTracks

/// A grid's `columns:` rule read at runtime, static or BOUND (a named
/// computed), its columns `gap` apart as the web's are: a GridItem with no
/// spacing is given 8 pt, and a grid with no `gap:` passes 0 (I-9481).
/// SwiftUI's columns have no weights, so `2fr 1fr` is two equal columns, and a
/// `minmax` minimum is what keeps the wider one wide. An `auto` track is as
/// wide as its widest cell, the flexible columns sharing the rest (SpecGrid,
/// I-9928). `alignment` is the grid's `align:` (start → .leading, end →
/// .trailing); nil keeps GridItem's centre.
func specGridColumns(_ v: Any?, gap: CGFloat, alignment: Alignment? = nil) -> [SpecGridColumn] {
    specGridTracks(specString(v)).map { t in
        switch t {
        case .fixed(let w): return SpecGridColumn(GridItem(.fixed(CGFloat(w)), spacing: gap, alignment: alignment))
        case .adaptive(let min): return SpecGridColumn(GridItem(.adaptive(minimum: CGFloat(min)), spacing: gap, alignment: alignment))
        case .auto: return .auto(spacing: gap, alignment: alignment)
        case .flexible(let lo, let hi):
            let min = CGFloat(lo ?? 10)
            return SpecGridColumn(GridItem(.flexible(minimum: min, maximum: hi.map { max(min, CGFloat($0)) } ?? .infinity), spacing: gap, alignment: alignment))
        }
    }
}

/// One row of a KEYED `each`: the element, its offset, and the key that
/// gives its view a stable identity across inserts and deletes.
struct SpecKeyedEntry: Identifiable {
    let key: String
    let offset: Int
    let element: Any
    var id: String { key }
}

/// The list paired with its keys. A key that repeats (or is empty) is made
/// unique with the offset, so every row shows and ForEach never sees two rows
/// with one id.
func specKeyed(_ arr: [Any], _ keyOf: (Any) -> Any?) -> [SpecKeyedEntry] {
    var seen = Set<String>()
    var out: [SpecKeyedEntry] = []
    out.reserveCapacity(arr.count)
    for (i, el) in arr.enumerated() {
        var k = specString(keyOf(el))
        while k.isEmpty || seen.contains(k) { k += "#" + String(i) }
        seen.insert(k)
        out.append(SpecKeyedEntry(key: k, offset: i, element: el))
    }
    return out
}

/// Convert a px-string (e.g. "240px", "16", "3.5px") or numeric value to CGFloat.
/// Handles Any values that may be String, Double, or Int at runtime.
func specPx(_ val: Any) -> CGFloat {
    if let d = val as? Double { return CGFloat(d) }
    if let i = val as? Int { return CGFloat(i) }
    if let s = val as? String {
        if s == "auto" || s.isEmpty { return CGFloat(0) }
        // Strip "px" suffix if present, then parse
        let trimmed = s.hasSuffix("px") ? String(s.dropLast(2)) : s
        if let d = Double(trimmed) { return CGFloat(d) }
    }
    return CGFloat(0)
}

/// A `letter-spacing` value as `.tracking` points (spec#447): "Nem" is N times
/// the text's font size, "Npx" or a number is N, and nil, "", "normal" or
/// anything else is 0.
func specTracking(_ v: Any?, fontSize: CGFloat) -> CGFloat {
    guard let v = _unwrapOptional(v) else { return 0 }
    if let d = v as? Double { return CGFloat(d) }
    if let i = v as? Int { return CGFloat(i) }
    guard let s = (v as? String)?.trimmingCharacters(in: .whitespaces).lowercased() else { return 0 }
    if s.hasSuffix("em"), let d = Double(s.dropLast(2)) { return CGFloat(d) * fontSize }
    if s.hasSuffix("px"), let d = Double(s.dropLast(2)) { return CGFloat(d) }
    if let d = Double(s) { return CGFloat(d) }
    return 0
}

/// ViewModifier-style height frame that skips when the value resolves to 0
/// (meaning "auto" or unparseable). This prevents blocks with `height: "auto"`
/// from collapsing to zero.
extension View {
    @ViewBuilder
    func specFrameHeight(_ h: CGFloat, alignment: Alignment = .center) -> some View {
        if h > 0 {
            self.frame(height: h, alignment: alignment)
        } else {
            self
        }
    }
}

/// The width twin, taking the RAW bound value rather than a parsed CGFloat so
/// it can tell "100%" (fill) from "auto" / "" / 0 (no frame) from a length.
/// Without it a bound `width: 'auto'` became `.frame(width: 0)`, and every
/// FilterChip collapsed to its border.
extension View {
    @ViewBuilder
    func specFrameWidth(_ val: Any?, alignment: Alignment = .center) -> some View {
        if let s = _unwrapOptional(val) as? String, s == "100%" {
            self.frame(maxWidth: .infinity, alignment: alignment)
        } else if let f = specPercentFraction(_unwrapOptional(val)) {
            // Any other percent is a fraction of the parent's base, the
            // reading a static percent width gets (Vector #5482; the screen
            // where no parent hosts one). specPx read "55%" as 0, so a
            // skeleton line's `width: width` with '55%' drew no frame, and an
            // empty box with no frame is zero wide (Vector #1281).
            self.specPercentFrame(.width, f, alignment: alignment)
        } else if specPx(_unwrapOptional(val) ?? "") > 0 {
            self.frame(width: specPx(_unwrapOptional(val) ?? ""), alignment: alignment)
        } else {
            self
        }
    }
}

extension View {
    /// The width frame of an absolute box with a BOUND width (Vector #5767).
    /// A percent fills what it is offered, which specAbsEdges makes that share
    /// of the layer; anything else is specFrameWidth, as before.
    @ViewBuilder
    func specAbsFrameWidth(_ val: Any?, alignment: Alignment = .center) -> some View {
        if specPercentFraction(_unwrapOptional(val)) != nil {
            self.frame(maxWidth: .infinity, alignment: alignment)
        } else {
            self.specFrameWidth(val, alignment: alignment)
        }
    }

    /// The height twin. A bound percent height used to go through specPx,
    /// which reads it as 0, and drew no frame at all.
    @ViewBuilder
    func specAbsFrameHeight(_ val: Any?, alignment: Alignment = .center) -> some View {
        if specPercentFraction(_unwrapOptional(val)) != nil {
            self.frame(maxHeight: .infinity, alignment: alignment)
        } else {
            self.specFrameHeight(specPx(_unwrapOptional(val) ?? ""), alignment: alignment)
        }
    }
}

/// A BOUND `padding:`, the CSS shorthand read when the view draws: one length
/// is every edge, two are vertical horizontal, three top horizontal bottom,
/// four top right bottom left. A static shorthand is expanded by the emitter
/// (paddingShorthand); a bound one used to go through specPx, which reads one
/// length, so '0px 14px 8px' padded nothing (Vector I-2463).
func specPaddingInsets(_ val: Any?) -> EdgeInsets {
    let raw = _unwrapOptional(val)
    if let s = raw as? String {
        let parts = s.split(whereSeparator: { $0 == " " || $0 == "\t" }).map { specPx(String($0)) }
        guard (1...4).contains(parts.count) else { return EdgeInsets() }
        let t = parts[0]
        let r = parts.count > 1 ? parts[1] : t
        let b = parts.count > 2 ? parts[2] : t
        let l = parts.count > 3 ? parts[3] : r
        return EdgeInsets(top: t, leading: l, bottom: b, trailing: r)
    }
    let p = specPx(raw ?? "")
    return EdgeInsets(top: p, leading: p, bottom: p, trailing: p)
}

extension View {
    func specPadding(_ val: Any?) -> some View {
        self.padding(specPaddingInsets(val))
    }

    /// One half of a bound `margin:` on a Button: its negative edges
    /// (`pull: true`), which go on the Button, or its positive ones, which
    /// stay in the label (spec#469).
    func specPadding(_ val: Any?, pull: Bool) -> some View {
        let i = specPaddingInsets(val)
        let half: (CGFloat) -> CGFloat = { pull ? min($0, 0) : max($0, 0) }
        return self.padding(EdgeInsets(top: half(i.top), leading: half(i.leading), bottom: half(i.bottom), trailing: half(i.trailing)))
    }
}

/// The screen's width, which a percent width is read against. The helpers
/// are also compiled on macOS (the fn parity tests), where there is no
/// UIScreen.
func specScreenWidth() -> CGFloat {
    #if canImport(UIKit)
    return UIScreen.main.bounds.width
    #else
    return 0
    #endif
}

/// The screen's height, the fallback for a percent height with no host.
func specScreenHeight() -> CGFloat {
    #if canImport(UIKit)
    return UIScreen.main.bounds.height
    #else
    return 0
    #endif
}

// MARK: - In-flow percent sizes (Vector #5482)
//
// The web reads `width: 55%` against the parent's content box. SwiftUI has no
// such length, so the PARENT carries `.specPercentHost()`: a Layout probe that
// records the size the parent is OFFERED (the largest finite proposal of a
// pass) and hands it down as `specPercentBase`. Each percent size is
// `.specPercentFrame(prop, fraction)` against that base, falling back to the
// screen until the first pass has run or where no parent hosts one.
//
// The base is never the parent's own resulting size: a parent that hugs its
// content would then be sized from a child sized from it, and shrink (or
// grow) a little every pass (I-5656's runaway). What a parent is offered
// comes from above it, so the child cannot move it.

/// The box an in-flow percent size is read against; nil on an axis not yet read.
struct SpecPercentBase: Equatable {
    var width: CGFloat? = nil
    var height: CGFloat? = nil
}
private struct SpecPercentBaseKey: EnvironmentKey {
    static let defaultValue = SpecPercentBase()
}
extension EnvironmentValues {
    var specPercentBase: SpecPercentBase {
        get { self[SpecPercentBaseKey.self] }
        set { self[SpecPercentBaseKey.self] = newValue }
    }
}

/// Which frame a percent size is, mirroring the px frames the emitter writes.
enum SpecPercentProp { case width, height, minWidth, maxWidth, minHeight, maxHeight }

struct SpecPercentFrameModifier: ViewModifier {
    let prop: SpecPercentProp
    let fraction: CGFloat
    let alignment: Alignment
    @Environment(\.specPercentBase) private var base

    @ViewBuilder
    func body(content: Content) -> some View {
        let w = max((base.width ?? specScreenWidth()) * fraction, 0)
        let h = max((base.height ?? specScreenHeight()) * fraction, 0)
        switch prop {
        case .width: content.frame(width: w, alignment: alignment)
        case .height: content.frame(height: h, alignment: alignment)
        case .minWidth: content.frame(minWidth: w, alignment: alignment)
        case .maxWidth: content.frame(maxWidth: w, alignment: alignment)
        case .minHeight: content.frame(minHeight: h, alignment: alignment)
        case .maxHeight: content.frame(maxHeight: h, alignment: alignment)
        }
    }
}

extension View {
    /// A percent size of the parent's base (`specPercentBase`).
    func specPercentFrame(_ prop: SpecPercentProp, _ fraction: CGFloat, alignment: Alignment = .center) -> some View {
        modifier(SpecPercentFrameModifier(prop: prop, fraction: fraction, alignment: alignment))
    }
    /// Hosts the base a percent-sized child reads: what this box is offered.
    func specPercentHost() -> some View {
        modifier(SpecPercentHostModifier())
    }
}

/// Reads the proposals its one subview is measured with, and lays it out
/// exactly as it would be without the probe. At each placement it reports the
/// largest finite proposal seen since the last one (a stack probes a child
/// with 0 and infinity before it offers the real width).
struct SpecPercentProbe: Layout {
    let report: (SpecPercentBase) -> Void
    struct Seen { var w: CGFloat? = nil; var h: CGFloat? = nil }

    func makeCache(subviews: Subviews) -> Seen { Seen() }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Seen) -> CGSize {
        if let w = proposal.width, w.isFinite, w > 0 { cache.w = max(cache.w ?? 0, w) }
        if let h = proposal.height, h.isFinite, h > 0 { cache.h = max(cache.h ?? 0, h) }
        return subviews.first?.sizeThatFits(proposal) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Seen) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading, proposal: proposal)
        let seen = SpecPercentBase(width: cache.w, height: cache.h)
        cache = Seen()
        if seen.width != nil || seen.height != nil { report(seen) }
    }
}

struct SpecPercentHostModifier: ViewModifier {
    @State private var base = SpecPercentBase()

    func body(content: Content) -> some View {
        let state = $base
        return SpecPercentProbe(report: { seen in
            // After the pass, never during it: a state write inside layout
            // is a write during the view update.
            DispatchQueue.main.async {
                let cur = state.wrappedValue
                let next = SpecPercentBase(width: seen.width ?? cur.width, height: seen.height ?? cur.height)
                if specPercentMoved(cur.width, next.width) || specPercentMoved(cur.height, next.height) {
                    state.wrappedValue = next
                }
            }
        }) {
            content.environment(\.specPercentBase, base)
        }
    }
}

/// Whether a base moved by half a point or more (or was read for the first time).
func specPercentMoved(_ a: CGFloat?, _ b: CGFloat?) -> Bool {
    switch (a, b) {
    case (nil, nil): return false
    case let (x?, y?): return abs(x - y) >= 0.5
    default: return true
    }
}
// END specPercentHost

// MARK: - A page is never wider than its pane (Vector #8044)
//
// A vertical ScrollView offers its content the pane's width and takes back
// whatever width the content answers. One 500 pt child made the whole page
// 500 pt wide, so the page could be dragged sideways. A web block keeps its
// own width and lets the child stick out of it.
//
// Two halves. `.specPaneContent()` sits on the content of every vertical-only
// ScrollView and answers the pane's width when the content is wider.
// `.specColumnCap()` sits on the column stacks inside: capped only at the
// pane, a stack holding the wide part is still that wide, and its filling
// siblings run off the right and its centered ones drift right.
//
// A column with nothing beside it is held to what it is offered. One in a row
// gives way only when its content is wider than the PANE: an HStack offers a
// fixed 120 pt column less than 120 pt at first and must hear 120 back, or the
// row's items would overlap. Content that fits is measured and placed exactly
// as without these.
//
// `.frame(minWidth: 0, maxWidth: .infinity)` is not used: it fills, so a
// content-width column would stretch, and it answers 0 to an HStack asking for
// a column's least width.

/// The width of the vertical pane around a view, written by the pane's layout
/// before it measures what is inside. A class, not a state: the columns read
/// it in the same pass, so a page never draws wide for a frame first.
final class SpecPaneWidth: @unchecked Sendable {
    var width: CGFloat? = nil
}
private struct SpecPaneWidthKey: EnvironmentKey {
    static let defaultValue: SpecPaneWidth? = nil
}
private struct SpecInRowKey: EnvironmentKey {
    static let defaultValue = false
}
extension EnvironmentValues {
    /// Whether the component's mount sits in a row or a grid of the pane.
    var specInRow: Bool {
        get { self[SpecInRowKey.self] }
        set { self[SpecInRowKey.self] = newValue }
    }
    var specPaneWidth: SpecPaneWidth? {
        get { self[SpecPaneWidthKey.self] }
        set { self[SpecPaneWidthKey.self] = newValue }
    }
}

struct SpecWidthCap: Layout {
    let pane: SpecPaneWidth?
    /// The pane's own content: it sets the pane's width instead of reading it.
    let isPane: Bool
    /// In a row: held only past the pane's width.
    let inRow: Bool
    let alignment: HorizontalAlignment

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        // 0 and infinity are a stack asking how far the view gives, and nil is
        // a sideways pane asking for its natural width: answered as they are.
        guard let offer = proposal.width, offer.isFinite, offer > 0 else {
            return subviews.first?.sizeThatFits(proposal) ?? .zero
        }
        if isPane { pane?.width = offer }
        guard var size = subviews.first?.sizeThatFits(proposal) else { return .zero }
        if let limit = pane?.width, size.width > offer, !inRow || size.width > limit { size.width = offer }
        return size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let view = subviews.first else { return }
        let extra = view.sizeThatFits(proposal).width - bounds.width
        var x = bounds.minX
        if extra > 0 {
            if alignment == .center { x -= extra / 2 } else if alignment == .trailing { x -= extra }
        }
        view.place(at: CGPoint(x: x, y: bounds.minY), anchor: .topLeading, proposal: proposal)
    }
}

extension View {
    /// A text in a vertical button that hugs its content (I-10754), drawn at
    /// `edge` of the button's box (`space`): 0.5 centered, 1 trailing. The browser's text
    /// is as wide as the button; a full-width frame here would stretch the
    /// button, and a visual effect moves the words without touching layout.
    func specButtonText(_ edge: CGFloat, in space: String) -> some View {
        visualEffect { content, text in
            let box = text.bounds(of: .named(space)) ?? CGRect(origin: .zero, size: text.size)
            return content.offset(x: box.minX + (box.width - text.size.width) * edge)
        }
    }
}

struct SpecPaneContentModifier: ViewModifier {
    let alignment: HorizontalAlignment
    @State private var pane = SpecPaneWidth()
    func body(content: Content) -> some View {
        SpecWidthCap(pane: pane, isPane: true, inRow: false, alignment: alignment) {
            content.environment(\.specPaneWidth, pane).environment(\.specInRow, false)
        }
    }
}

struct SpecColumnCapModifier: ViewModifier {
    let alignment: HorizontalAlignment
    let inRow: Bool
    @Environment(\.specPaneWidth) private var pane
    @Environment(\.specInRow) private var mountedInRow
    func body(content: Content) -> some View {
        SpecWidthCap(pane: pane, isPane: false, inRow: inRow || mountedInRow, alignment: alignment) { content }
    }
}

extension View {
    /// The content of a vertical-only ScrollView, held to the pane's width.
    func specPaneContent(_ alignment: HorizontalAlignment = .leading) -> some View {
        modifier(SpecPaneContentModifier(alignment: alignment))
    }
    /// A column stack, held to what it is offered.
    func specColumnCap(_ alignment: HorizontalAlignment = .leading, inRow: Bool = false) -> some View {
        modifier(SpecColumnCapModifier(alignment: alignment, inRow: inRow))
    }
    /// A component or a slot mounted in a row or a grid.
    func specRowItem() -> some View {
        environment(\.specInRow, true)
    }
    /// The content of a pane that scrolls sideways: nothing in it is held to
    /// the page's width.
    func specSidewaysContent() -> some View {
        environment(\.specPaneWidth, nil)
    }
}
// END specWidthCap

// MARK: - A content-width column its children stretch across (I-10775)
//
// A web column in a row is as wide as its widest child, and its stretched
// children are that wide too. A full-width frame in a VStack takes the whole
// offer instead, so one stretched child spread the column across the row.

/// Offers its one subview its own natural width, or the offer when that is
/// less, so what fills in it fills that width. `off` changes nothing.
struct SpecHugWidthLayout: Layout {
    let off: Bool

    private func fitted(_ proposal: ProposedViewSize, _ view: LayoutSubview) -> ProposedViewSize {
        if off { return proposal }
        let natural = view.sizeThatFits(ProposedViewSize(width: nil, height: proposal.height)).width
        return ProposedViewSize(width: min(natural, proposal.width ?? .infinity), height: proposal.height)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let view = subviews.first else { return .zero }
        return view.sizeThatFits(fitted(proposal, view))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let view = subviews.first else { return }
        view.place(at: bounds.origin, anchor: .topLeading, proposal: fitted(proposal, view))
    }
}

extension View {
    /// A column as wide as its widest child, except while `unless` holds.
    func specHugWidth(unless off: Bool = false) -> some View {
        SpecHugWidthLayout(off: off) { self }
    }
}
// END specHugWidth

/// "55%" → 0.55; nil for anything that is not a plain percent.
func specPercentFraction(_ val: Any?) -> CGFloat? {
    guard let s = val as? String else { return nil }
    let t = s.trimmingCharacters(in: .whitespaces)
    guard t.hasSuffix("%"), let n = Double(t.dropLast()) else { return nil }
    return CGFloat(n / 100)
}

/// A bound or token `max-width:` (2026-10-19, Vector #980). CSS reads "100%",
/// "none", "auto" and anything it cannot parse as no cap, but specPx reads them
/// as 0, so `.frame(maxWidth: specPx(vm.maxWidth))` crushed Vector's TimeField,
/// `maxWidth: '100%'` from the caller, to a zero-wide column. No cap is nil, so
/// the frame does nothing (spec#596), or the whole offer with `fill`, where the
/// box would fill its parent with no max-width written.
func specMaxPx(_ val: Any?, font: CGFloat = 16, fill: Bool = false) -> CGFloat? {
    if let px = specSizeCap(val, font: font), px > 0 { return px }
    return fill ? .infinity : nil
}

// MARK: - A text's min-width / max-width (I-7823)
//
// `.frame(maxWidth: 260)` caps a view, but a flexible frame also takes the
// whole offer up to its max, so a short line drew 260pt wide and pushed its
// row's neighbours. The web's max-width only caps: a flex item in a row, or
// in a column that does not stretch, stays as wide as its words. In a
// stretching column it fills up to the cap, which `fill` asks for.

/// A `max-width:` / `max-height:` known only when the view draws, in points: a
/// number, px, ch (0.6 of `font`), em (`font`) or rem (16); nil for no cap,
/// which is "none", "auto", "", a percent and anything unreadable (spec#596).
/// 0 is a cap: a closed accordion's panel has a max-height of "0". Keep the
/// factors in step with size-cap.ts, which reads a literal.
func specSizeCap(_ val: Any?, font: CGFloat = 16) -> CGFloat? {
    guard let raw = _unwrapOptional(val) else { return nil }
    guard let s = raw as? String else {
        let n = (raw as? Double) ?? (raw as? Int).map(Double.init)
        return n.flatMap { $0.isFinite && $0 >= 0 ? CGFloat($0) : nil }
    }
    let t = s.trimmingCharacters(in: .whitespaces).lowercased()
    let units: [(String, CGFloat)] = [("rem", 16), ("em", font), ("ch", font * 0.6), ("px", 1)]
    let unit = units.first { t.hasSuffix($0.0) }
    let digits = t.dropLast(unit?.0.count ?? 0)
    // Double() alone also reads "inf", "nan", "1e3" and "-4".
    guard digits.allSatisfy({ ("0"..."9").contains($0) || $0 == "." }), let n = Double(digits) else { return nil }
    return CGFloat(n) * (unit?.1 ?? 1)
}

/// The width a min-/max-width value stands for, or nil for none: "auto",
/// "none", "", 0 and anything unreadable, and a max of "100%" (the parent
/// already offers no more). A percent is of `base`, else the screen. A max
/// passes its element's `font` size, and is then read in ch, em and rem too.
func specWidthBound(_ val: Any?, base: CGFloat?, isMax: Bool, font: CGFloat? = nil) -> CGFloat? {
    guard let raw = _unwrapOptional(val) else { return nil }
    if let s = raw as? String {
        let t = s.trimmingCharacters(in: .whitespaces)
        if isMax && t == "100%" { return nil }
        if let f = specPercentFraction(t) {
            let w = max((base ?? specScreenWidth()) * f, 0)
            return w > 0 ? w : nil
        }
        let px = font.map { specSizeCap(t, font: $0) ?? 0 } ?? specPx(t)
        return px > 0 ? px : nil
    }
    let px = specPx(raw)
    return px > 0 ? px : nil
}

/// Offers its one subview the proposal clamped to [minW, maxW] and is the
/// subview's own width, clamped the same way (at least the offer with
/// `fill`), with the subview placed at `alignment`'s horizontal edge.
/// With `fixedW` (a px `width:` beside a percent or bound bound, spec#390)
/// it is that width clamped, max first and then min, as the web's box is,
/// whatever it is offered, and offers the subview the same.
struct SpecWidthBoundsLayout: Layout {
    let minW: CGFloat?
    let maxW: CGFloat?
    let fill: Bool
    let alignment: HorizontalAlignment
    var fixedW: CGFloat? = nil

    private func clamped(_ v: CGFloat) -> CGFloat {
        var o = v
        if let m = maxW { o = min(o, m) }
        if let m = minW { o = max(o, m) }
        return o
    }

    private func offer(_ w: CGFloat?) -> CGFloat? {
        if let f = fixedW { return clamped(f) }
        // An ideal-size pass (nil) is the words' own width, capped.
        guard var o = w else { return maxW }
        if let m = maxW { o = min(o, m) }
        if let m = minW { o = max(o, m) }
        return o
    }

    private func width(_ child: CGFloat, _ o: CGFloat?) -> CGFloat {
        if let f = fixedW { return clamped(f) }
        var w = child
        if fill, let o, o.isFinite { w = max(w, o) }
        if let m = maxW { w = min(w, m) }
        if let m = minW { w = max(w, m) }
        return w
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let sv = subviews.first else { return .zero }
        let o = offer(proposal.width)
        let s = sv.sizeThatFits(ProposedViewSize(width: o, height: proposal.height))
        return CGSize(width: width(s.width, o), height: s.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let sv = subviews.first else { return }
        let o = offer(bounds.width)
        let p = ProposedViewSize(width: o, height: bounds.height)
        let s = sv.sizeThatFits(p)
        let x: CGFloat
        if alignment == .center { x = bounds.midX - s.width / 2 }
        else if alignment == .trailing { x = bounds.maxX - s.width }
        else { x = bounds.minX }
        sv.place(at: CGPoint(x: x, y: bounds.minY), anchor: .topLeading, proposal: p)
    }
}

struct SpecWidthBoundsModifier: ViewModifier {
    let widthV: Any?
    let minV: Any?
    let maxV: Any?
    let font: CGFloat
    let fill: Bool
    let alignment: Alignment
    @Environment(\.specPercentBase) private var base

    func body(content: Content) -> some View {
        SpecWidthBoundsLayout(
            minW: specWidthBound(minV, base: base.width, isMax: false),
            // A max of "100%" caps a fixed width (the parent does not), so
            // it counts only where there is one.
            maxW: specWidthBound(maxV, base: base.width, isMax: widthV == nil, font: font),
            fill: fill,
            alignment: alignment.horizontal,
            fixedW: specWidthBound(widthV, base: base.width, isMax: false)
        ) { content }
    }
}

extension View {
    /// A text's `min-width:` / `max-width:`, static ("52px", "45%") or bound,
    /// and the px `width:` they clamp when one is not a literal px (spec#390).
    /// `font` is the text's own font size, for a max in ch or em.
    func specWidthBounds(width: Any? = nil, min: Any? = nil, max: Any? = nil, font: CGFloat = 16, fill: Bool = false, alignment: Alignment = .leading) -> some View {
        modifier(SpecWidthBoundsModifier(widthV: width, minV: min, maxV: max, font: font, fill: fill, alignment: alignment))
    }
}
// END specWidthBounds

// MARK: - `aspect-ratio:` on a box (spec#497)
//
// CSS gives a box with a ratio and no height of its own the height its width
// asks for, never less than its content unless it hides or scrolls what
// overflows or has a min-height, then held to max-height and last to
// min-height. SwiftUI's
// `.aspectRatio(_:contentMode:)` is not that: it fits a box INSIDE the offer,
// so a bounded parent shrinks the width too. This reads the width the box's
// own frames came to and answers the height.

/// A CSS `aspect-ratio` ("16/9", "1.5", 1) as width over height; nil for none,
/// `auto` or one that is not positive.
func specCssRatio(_ v: Any?) -> CGFloat? {
    let parts = specString(_unwrapOptional(v) ?? "").split(separator: "/", omittingEmptySubsequences: false)
        .map { Double($0.trimmingCharacters(in: .whitespaces)) }
    guard (1...2).contains(parts.count), let w = parts[0], let h = parts.count == 2 ? parts[1] : 1 else { return nil }
    return w > 0 && h > 0 && w.isFinite && h.isFinite ? CGFloat(w / h) : nil
}

/// The height of a box `width` wide. `content` is its content's own height,
/// nil where it may be cut. A width that is not a positive number (a stack's
/// zero and infinite probes) has no ratio to take, so the result stays finite.
func specRatioHeight(width: CGFloat, ratio: CGFloat, content: CGFloat?, minH: CGFloat?, maxH: CGFloat?) -> CGFloat {
    var h = width.isFinite && width > 0 && ratio > 0 ? width / ratio : 0
    if let c = content, c.isFinite { h = max(h, c) }
    if let m = maxH { h = min(h, m) }
    if let m = minH { h = max(h, m) }
    return h.isFinite ? h : 0
}

/// Sizes its one subview by `ratio` (nil: exactly as it would be without).
/// `filled`: the parent sets the height (a grown child of a column, a child a
/// fixed-height row stretches), so an offered height wins over the ratio. With
/// `widthFollows` the box has no width of its own there and takes the ratio's.
struct SpecAspectRatioLayout: Layout {
    let ratio: CGFloat?
    let minH: CGFloat?
    let maxH: CGFloat?
    let cutsContent: Bool
    let filled: Bool
    let widthFollows: Bool
    let alignment: Alignment

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let sv = subviews.first else { return .zero }
        guard let r = ratio else { return sv.sizeThatFits(proposal) }
        if filled, let h = proposal.height {
            if !widthFollows { return sv.sizeThatFits(proposal) }
            if h.isFinite, h > 0 {
                let held = specRatioHeight(width: h, ratio: 1, content: nil, minH: minH, maxH: maxH)
                return CGSize(width: held * r, height: held)
            }
        }
        let s = sv.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
        return CGSize(width: s.width, height: specRatioHeight(
            width: s.width, ratio: r, content: cutsContent ? nil : s.height, minH: minH, maxH: maxH))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let sv = subviews.first else { return }
        guard ratio != nil else {
            sv.place(at: bounds.origin, anchor: .topLeading, proposal: proposal)
            return
        }
        let p = ProposedViewSize(width: bounds.width, height: bounds.height)
        let s = sv.sizeThatFits(p)
        let x: CGFloat = alignment.horizontal == .center ? bounds.midX - s.width / 2
            : alignment.horizontal == .trailing ? bounds.maxX - s.width : bounds.minX
        let y: CGFloat = alignment.vertical == .center ? bounds.midY - s.height / 2
            : alignment.vertical == .bottom ? bounds.maxY - s.height : bounds.minY
        sv.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: p)
    }
}

struct SpecAspectRatioModifier: ViewModifier {
    let ratio: Any?
    let heightV: Any?
    let minV: Any?
    let maxV: Any?
    let font: CGFloat
    let cutsContent: Bool
    let filled: Bool
    let widthFollows: Bool
    let alignment: Alignment
    @Environment(\.specPercentBase) private var base

    /// A height, as specWidthBound reads a width: nil for "auto", "none" and 0.
    private func length(_ v: Any?, isMax: Bool = false) -> CGFloat? {
        specWidthBound(v, base: base.height ?? specScreenHeight(), isMax: isMax, font: isMax ? font : nil)
    }

    func body(content: Content) -> some View {
        SpecAspectRatioLayout(
            // A height of its own wins over the ratio, as in CSS.
            ratio: length(heightV) == nil ? specCssRatio(ratio) : nil,
            minH: length(minV), maxH: length(maxV, isMax: true),
            cutsContent: cutsContent, filled: filled, widthFollows: widthFollows, alignment: alignment
        ) { content }
    }
}

extension View {
    /// `aspect-ratio:` on a box, after its size frames and before its paint.
    /// `height` is passed only when it is bound (it may be "auto" at runtime).
    func specAspectRatio(_ ratio: Any?, height: Any? = nil, minHeight: Any? = nil, maxHeight: Any? = nil, font: CGFloat = 16,
                         cutsContent: Bool = false, filled: Bool = false, widthFollows: Bool = false,
                         alignment: Alignment = .topLeading) -> some View {
        modifier(SpecAspectRatioModifier(ratio: ratio, heightV: height, minV: minHeight, maxV: maxHeight, font: font,
            cutsContent: cutsContent, filled: filled, widthFollows: widthFollows, alignment: alignment))
    }
}
// END specAspectRatio

/// A component's `ariaLabel:` on its native control. Empty keeps the
/// control's own name (a field's placeholder) rather than blanking it.
extension View {
    @ViewBuilder
    func specAccessibilityLabel(_ val: Any?) -> some View {
        let s = specString(_unwrapOptional(val) ?? "")
        if s.isEmpty { self } else { self.accessibilityLabel(s) }
    }
}

/// Safely convert Any to Double — handles Int, Double, String, and Optional.
func specDouble(_ val: Any?) -> Double {
    guard let v = val else { return 0 }
    if let d = v as? Double { return d }
    if let i = v as? Int { return Double(i) }
    if let s = v as? String, let d = Double(s) { return d }
    // Unwrap nested Optional
    let mirror = Mirror(reflecting: v)
    if mirror.displayStyle == .optional, let child = mirror.children.first {
        return specDouble(child.value)
    }
    return 0
}

/// A registry Slider's range, from min and max as the view model holds them
/// (an Int, a Double or a JSON NSNumber, read through specDouble). `a...b`
/// traps when b < a, which a max still loading as 0 would hit, so the upper
/// bound never falls below the lower (Vector #2852).
func specSliderRange(_ lo: Any?, _ hi: Any?) -> ClosedRange<Double> {
    let a = specDouble(lo)
    return a...max(a, specDouble(hi))
}

/// A registry Pagination's page count: `total` items at `pageSize` a page,
/// rounded up, never below 1 (Vector #2854). A total of 0, a page size of 0
/// or anything unreadable is one page, so the label never says "1 / 0" and
/// nothing divides by zero. `totalPages:` passes its count with a size of 1.
func specPageCount(_ total: Any?, _ pageSize: Any?) -> Int {
    let t = specDouble(total), s = specDouble(pageSize)
    guard t > 0, s > 0, t.isFinite, s.isFinite else { return 1 }
    return max(1, specInt((t / s).rounded(.up)))
}

/// A registry Pagination's page, clamped to 1...count as the web's
/// `currentPage` is (Vector #2854).
func specPageClamp(_ page: Any?, _ count: Int) -> Int {
    return min(max(1, specInt(specDouble(page))), max(1, count))
}

/// A registry RadioGroup's picker style: a segmented bar for a short list,
/// a menu past three choices, where a bar would squeeze every label into one
/// row (Vector #2852). The emitter folds a fixed count of Radio children
/// itself; this decides for bound `options`.
extension View {
    @ViewBuilder
    func specRadioPickerStyle(count: Int) -> some View {
        if count <= 3 { self.pickerStyle(.segmented) } else { self.pickerStyle(.menu) }
    }
}

/// Create a regex pattern (returns the pattern string for use with specRegexTest).
func specRegex(_ pattern: Any) -> Any {
    return specString(pattern)
}

/// Test if a string matches a regex pattern. regex.test(value) in JS.
func specRegexTest(_ pattern: Any, _ value: Any) -> Bool {
    let pat = specString(pattern)
    let str = specString(value)
    guard let regex = try? NSRegularExpression(pattern: pat) else { return false }
    let range = NSRange(str.startIndex..., in: str)
    return regex.firstMatch(in: str, range: range) != nil
}

/// JS `a + b`: numeric addition, or concatenation when either side is text
/// (a map counts, as "[object Object]"), with Kotlin's two deliberate rules:
/// null is "" to text (JS writes "null"), and a list on either side
/// concatenates lists.
///
/// Unwraps Optional<Any> first so "Optional(...)" doesn't leak into display
/// strings. ANY numeric mix adds: a literal at a view call site is a bare
/// Swift Int while a fn body computes Double, and "both Double or both Int"
/// fell through to concatenation, so addDaysISO(winISO, 6) made "20732" + "6"
/// and a week header read "Oct 6 – Aug 22" of 2537. A Bool is 0 or 1 and null
/// is 0, as in JS: `null + null` was "" and a `reduce` sum over [null, 1]
/// made "01" (#1788).
func specAdd(_ a: Any?, _ b: Any?) -> Any {
    let ua = _unwrapOptional(a), ub = _unwrapOptional(b)
    // A list on either side concatenates lists (2026-10-15): an action's
    // `selectedIds = selectedIds + [id]` lowered here and made the STRING
    // "[][\"id\"]", which the shop app then posted as compliance_item_ids —
    // the server read it character by character and refused "[" as a uuid.
    // A null side contributes nothing.
    if ua is [Any] || ub is [Any] {
        var out: [Any] = []
        for side in [ua, ub] where !specIsNil(side) {
            if let l = side as? [Any] { out += l } else { out.append(side!) }
        }
        return out
    }
    func isText(_ v: Any?) -> Bool { v is String || v is [String: Any] || v is NSDictionary }
    if isText(ua) || isText(ub) { return specString(ua) + specString(ub) }
    return specNum(ua) + specNum(ub)
}

/// `length(v)`: UTF-16 code units for a string, JS's count (an emoji is 2,
/// where Swift's `count` of grapheme clusters said 1), elements for a list.
/// Anything else is 0 (Kotlin's deliberate rule 3; JS answers undefined), a
/// map included: it used to count its entries (#1788).
func specLength(_ val: Any?) -> Double {
    guard let v = _unwrapOptional(val) else { return 0 }
    if let s = v as? String { return Double(s.utf16.count) }
    if let a = v as? [Any] { return Double(a.count) }
    return 0.0
}

// JS truthiness, which `as! Bool` is not. A Spec fn leans on it constantly —
// `x || fallback`, `if someString`, `a && b` — and a force-cast TRAPS on every
// value that is not literally a Bool: a dictionary, a string, a number, nil.
func specTruthy(_ v: Any?) -> Bool {
    guard let v = _unwrapOptional(v) else { return false }
    // A JSON null is NSNull, not nil, and fell through to `return true` —
    // so `if leg.actual_out` was taken for every leg the server sent with a
    // null actual_out (fflChip returned no "Not filed" chip on iOS). JS's
    // `if (null)` is false.
    if v is NSNull { return false }
    if let b = v as? Bool { return b }
    if let d = v as? Double { return d != 0 && !d.isNaN }
    if let i = v as? Int { return i != 0 }
    if let s = v as? String { return !s.isEmpty }
    // Every list and map is TRUE, empty or not, as in JS: `[]` and `{}` read
    // false here, which turned `xs || fallback`, `!m` and `m ? a : b` (#1788).
    return true
}

/// `aria-current`'s on/off: truthy, and not the STRING "false", which ARIA
/// reads as off and `specTruthy` reads as a non-empty string. Its on values
/// are words ("page", "step", "true").
func specAriaOn(_ v: Any?) -> Bool {
    guard specTruthy(v) else { return false }
    if let s = _unwrapOptional(v) as? String { return s.lowercased() != "false" }
    return true
}

/// `aria-checked` / `aria-selected`'s on/off: a string is on only when it is
/// "true" ("false" and "mixed" are not selected), as aria-hidden compares its
/// string form; anything else by its truthiness, so a Bool binding is as it was.
func specAriaChecked(_ v: Any?) -> Bool {
    if let s = _unwrapOptional(v) as? String { return s == "true" }
    return specTruthy(v)
}

// A determinate progressbar's stand-in ProgressView (Vector #2800): the span
// of aria-valuemin...aria-valuemax, never empty, and the value measured from
// the minimum, held inside it.
func specProgressTotal(_ lo: Double, _ hi: Double) -> Double {
    return hi > lo ? hi - lo : 1
}

func specProgressValue(_ now: Double, _ lo: Double, _ hi: Double) -> Double {
    return min(max(now - lo, 0), specProgressTotal(lo, hi))
}

// `a || b` and `a && b` in JS yield a VALUE, not a Bool: `extracted || {}` is
// the object. Emitting them as Swift's boolean operators lost the value and
// force-cast both sides on the way.
func specOr(_ a: Any?, _ b: @autoclosure () -> Any?) -> Any? {
    return specTruthy(a) ? a : b()
}

func specAnd(_ a: Any?, _ b: @autoclosure () -> Any?) -> Any? {
    return specTruthy(a) ? b() : a
}

// `x == null` in Spec. NOT Swift's `x == nil`, which answers the wrong
// question here: a fn local is declared `var x: Any`, and an optional assigned
// into an `Any` is BOXED — `Optional<Any>.none` sitting inside a non-optional
// `Any` is not nil, so every `if x == null` guard in an emitted fn passed
// straight through and the arm meant to be skipped ran against a nil.
// JS `Number(v)` — the coercion Spec's arithmetic operators mean.
//
// Deliberately NOT specDouble. specDouble answers 0 for anything it cannot
// read, which is right for a frame size and wrong for a number: `'abc' * 1`
// is NaN in JS, and the whole `let n = v * 1; if isNaN(n)` idiom depends on
// that. Returning 0 there turns unparseable text into a legitimate zero.
//
// null is 0 (JS `Number(null)` is 0, and a fn that cares guards on
// `v == null` first); an empty or whitespace string is 0; a Bool is 0/1; a
// one-element list is its element and any longer list is NaN — all as JS.
func specNum(_ v: Any?) -> Double {
    guard let u = _unwrapOptional(v) else { return 0 }
    // A JSON null is NSNull, not nil. JS's Number(null) is 0; without this the
    // fall-through below answered NaN, and formatCurrency(null) printed "" on
    // iOS where the web printed "$0.00".
    if u is NSNull { return 0 }
    if let d = u as? Double { return d }
    if let i = u as? Int { return Double(i) }
    if let b = u as? Bool { return b ? 1 : 0 }
    if let f = u as? Float { return Double(f) }
    if let s = u as? String { return specStringToNumber(s) }
    // A list is its text read as a number: [] is 0, ["12"] is 12, [1, 2] NaN.
    if u is [Any] { return specStringToNumber(specString(u)) }
    return Double.nan
}

/// ECMAScript WhiteSpace and LineTerminator: what trim(), Number() and
/// parseFloat() skip. Not CharacterSet.whitespacesAndNewlines, which also
/// takes U+0085 and leaves out U+FEFF.
func specIsJsWhitespace(_ u: UInt16) -> Bool {
    switch u {
    case 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF: return true
    default: return u >= 0x2000 && u <= 0x200A
    }
}

/// JS `s.trim()`: whitespace and line terminators off both ends. Swift's
/// `.whitespaces` kept "\n" (#1788).
func specTrim(_ val: Any?) -> String {
    let u = Array(specString(val).utf16)
    var a = 0, b = u.count
    while a < b, specIsJsWhitespace(u[a]) { a += 1 }
    while b > a, specIsJsWhitespace(u[b - 1]) { b -= 1 }
    return String(decoding: u[a..<b], as: UTF16.self)
}

/// JS StringToNumber. Strict where Swift's `Double(_:)` is lenient: "nan",
/// "inf", "0x1p3" are NaN, as in JS; "0x1A", "0b11" and "0o7" are integers.
func specStringToNumber(_ raw: String) -> Double {
    let s = specTrim(raw)
    if s.isEmpty { return 0 }
    switch s {
    case "Infinity", "+Infinity": return .infinity
    case "-Infinity": return -.infinity
    default: break
    }
    let c = Array(s.utf8)
    if c.count > 2, c[0] == 48 {
        let radix: Int
        switch c[1] {
        case 120, 88: radix = 16
        case 98, 66: radix = 2
        case 111, 79: radix = 8
        default: radix = 0
        }
        if radix != 0 {
            var v = 0.0
            for ch in c[2...] {
                guard let d = specDigitValue(Character(UnicodeScalar(ch))), d < radix else { return .nan }
                v = v * Double(radix) + Double(d)
            }
            return v
        }
    }
    // [+-]? (digits [. digits*] | . digits) ([eE] [+-]? digits)?
    var i = 0
    if i < c.count, c[i] == 43 || c[i] == 45 { i += 1 }
    var mantissa = 0
    while i < c.count, c[i] >= 48 && c[i] <= 57 { i += 1; mantissa += 1 }
    if i < c.count, c[i] == 46 {
        i += 1
        while i < c.count, c[i] >= 48 && c[i] <= 57 { i += 1; mantissa += 1 }
    }
    if mantissa == 0 { return .nan }
    if i < c.count, c[i] == 101 || c[i] == 69 {
        i += 1
        if i < c.count, c[i] == 43 || c[i] == 45 { i += 1 }
        var expDigits = 0
        while i < c.count, c[i] >= 48 && c[i] <= 57 { i += 1; expDigits += 1 }
        if expDigits == 0 { return .nan }
    }
    if i != c.count { return .nan }
    return Double(s) ?? .nan
}

/// JS ToPrimitive for the operators: a list is its joined text, a map is
/// "[object Object]", anything else is itself.
private func _specToPrimitive(_ v: Any?) -> Any? {
    let u = _unwrapOptional(v)
    if u is [Any] || u is [String: Any] || u is NSDictionary { return specString(u) }
    return u
}

/// JS ordering over two dynamic values: two strings compare as strings, anything
/// else as numbers, and a side that is not a number (NaN) compares false both
/// ways. Before this both emitters coerced both sides to Double, so a string
/// pair was NaN < NaN — false both ways — and a comparator sort by tail or by
/// ISO instant was a no-op on iOS. Answers nil for the incomparable case.
///
/// A list or map compares as its text (JS ToPrimitive): `"" < [1, 2]` is
/// `"" < "1,2"`, true, where it was false both ways (#1788). Two strings
/// compare by UTF-16 code unit, as JS does; Swift's `<` is Unicode order.
func specOrder(_ a: Any?, _ b: Any?) -> Int? {
    let ua = _specToPrimitive(a), ub = _specToPrimitive(b)
    if let sa = ua as? String, let sb = ub as? String {
        return specCompareUTF16(sa, sb)
    }
    let da = specNum(ua), db = specNum(ub)
    if da.isNaN || db.isNaN { return nil }
    return da == db ? 0 : (da < db ? -1 : 1)
}
func specLt(_ a: Any?, _ b: Any?) -> Bool { if let o = specOrder(a, b) { return o < 0 }; return false }
func specGt(_ a: Any?, _ b: Any?) -> Bool { if let o = specOrder(a, b) { return o > 0 }; return false }
func specLte(_ a: Any?, _ b: Any?) -> Bool { if let o = specOrder(a, b) { return o <= 0 }; return false }
func specGte(_ a: Any?, _ b: Any?) -> Bool { if let o = specOrder(a, b) { return o >= 0 }; return false }

/// `delay("name", ms) { … }` / `clearDelay("name")`: one cancelable timer per
/// name on the view model, as the web's `_timers` map. A new delay under a
/// name cancels the pending one — the debounce "search as you type" is built
/// on — and the body runs on the main actor, where the view model lives.
@MainActor
final class SpecTimers {
    private var tasks: [String: Task<Void, Never>] = [:]
    func delay(_ name: String, _ ms: Double, _ body: @escaping @MainActor () async -> Void) {
        tasks[name]?.cancel()
        let ns = UInt64(max(0, ms.isNaN ? 0 : ms) * 1_000_000)
        tasks[name] = Task { @MainActor in
            try? await Task.sleep(nanoseconds: ns)
            if Task.isCancelled { return }
            await body()
        }
    }
    func clear(_ name: String) { tasks[name]?.cancel(); tasks[name] = nil }
    func clearAll() { for t in tasks.values { t.cancel() }; tasks.removeAll() }
}

/// `Int(d)` TRAPS on NaN and on infinity, and specNum can answer both.
func specInt(_ d: Double) -> Int {
    if d.isNaN { return 0 }
    if d >= Double(Int.max) { return Int.max }
    if d <= Double(Int.min) { return Int.min }
    return Int(d)
}

/// A bound `maxLength:` as SpecTextField / SpecTextEditor take it. A null cap
/// is NO cap, as on the web, where bindAttr removes the attribute (Vector
/// #2228: the registry TextInput binds null when its `maxLength` prop is 0).
/// `specInt(specNum(nil))` answered 0, which clipped every keystroke away.
func specMaxLength(_ v: Any?) -> Int? {
    guard let u = _unwrapOptional(v), !(u is NSNull) else { return nil }
    return specInt(specNum(u))
}

/// The registry TextInput's bound `maxLength:` prop, where 0 is no cap
/// (text-input.spec), as its web input binds null for 0 (Vector
/// bwoody77/vector#4938).
func specTextInputMaxLength(_ v: Any?) -> Int? {
    guard let m = specMaxLength(v), m > 0 else { return nil }
    return m
}

// The clock, as Spec's `nowMs()` and `today()` stdlib pair.
//
// Epoch MILLISECONDS, floored to a whole one: JS `Date.now()` is an integer,
// and `timeIntervalSince1970 * 1000` is not — leaving the fraction on makes
// every derived value disagree with the web in the sub-millisecond digits,
// which is exactly the kind of difference a parity test reports and nobody
// can explain.
func specNowMs() -> Double {
    return (Date().timeIntervalSince1970 * 1000).rounded(.down)
}

// Spec's `localOffsetMin(ms)`: the device's offset from UTC at that instant,
// in minutes east, as the web reads `0 - new Date(ms).getTimezoneOffset()`.
func specLocalOffsetMin(_ ms: Double) -> Double {
    let at = Date(timeIntervalSince1970: ms / 1000)
    return Double(TimeZone.current.secondsFromGMT(for: at) / 60)
}

// Spec's `localHour(at)` / `localWeekday(at)` (spec#519): the instant on the
// device's clock, as epoch ms plus the device's offset at that instant, or
// nil when `at` is not an instant. `at` is epoch ms or the ISO form the web's
// localMsJS and SendEmailDialog's sedIsoMs read (Z, ±HH:MM, ±HHMM or nothing,
// which is UTC), by Hinnant's days-from-civil: no DateFormatter, which reads
// a zoneless time in the device's zone.
private let specIsoInstantRegex = try! NSRegularExpression(
    pattern: "^([0-9]{4})-([0-9]{2})-([0-9]{2})[T ]([0-9]{2}):([0-9]{2})(?::([0-9]{2}))?(?:[.]([0-9]+))?(Z|[+-][0-9]{2}:?[0-9]{2})?$")

private func specLocalMs(_ v: Any?) -> Double? {
    guard let u = _unwrapOptional(v), !(u is NSNull) else { return nil }
    var t: Double
    if u is Bool { return nil }
    if let d = u as? Double { t = d }
    else if let i = u as? Int { t = Double(i) }
    else if let s = u as? String {
        let str = s.trimmingCharacters(in: .whitespacesAndNewlines)
        let ns = str as NSString
        guard let m = specIsoInstantRegex.firstMatch(in: str, range: NSRange(location: 0, length: ns.length)) else { return nil }
        func g(_ i: Int) -> String {
            let r = m.range(at: i)
            return r.location == NSNotFound ? "" : ns.substring(with: r)
        }
        func n(_ i: Int) -> Double { Double(g(i)) ?? 0 }
        let mo = n(2)
        let y = mo <= 2 ? n(1) - 1 : n(1)
        let era = (y / 400).rounded(.down)
        let yoe = y - era * 400
        let doy = ((153 * (mo + 9).truncatingRemainder(dividingBy: 12) + 2) / 5).rounded(.down) + n(3) - 1
        let days = era * 146097 + yoe * 365 + (yoe / 4).rounded(.down) - (yoe / 100).rounded(.down) + doy - 719468
        let frac = Double(String((g(7) + "000").prefix(3))) ?? 0
        t = days * 86_400_000 + n(4) * 3_600_000 + n(5) * 60_000 + n(6) * 1000 + frac
        let z = g(8).replacingOccurrences(of: ":", with: "")
        if z.count > 1 {
            let digits = Array(z.dropFirst())
            let mins = (Double(String(digits[0..<2])) ?? 0) * 60 + (Double(String(digits[2..<4])) ?? 0)
            t -= (z.hasPrefix("-") ? -mins : mins) * 60_000
        }
    } else { return nil }
    guard t.isFinite else { return nil }
    let off = TimeZone.current.secondsFromGMT(for: Date(timeIntervalSince1970: t / 1000))
    return t + Double(off) * 1000
}

func specLocalHour(_ at: Any?) -> Double {
    guard let l = specLocalMs(at) else { return -1 }
    let r = l.truncatingRemainder(dividingBy: 86_400_000)
    return ((r < 0 ? r + 86_400_000 : r) / 3_600_000).rounded(.down)
}

// 0 Sunday to 6 Saturday; 1970-01-01 was a Thursday.
func specLocalWeekday(_ at: Any?) -> Double {
    guard let l = specLocalMs(at) else { return -1 }
    let w = ((l / 86_400_000).rounded(.down) + 4).truncatingRemainder(dividingBy: 7)
    return w < 0 ? w + 7 : w
}

// Spec's `uniqueId(prefix)`: "<prefix>-<n>", a fresh n per call. On the web
// it is the id an aria-describedby names; iOS has no element ids, so nothing
// reads it here. It exists so a component that mints one in @state builds.
private let specUniqueIdLock = NSLock()
private var specUniqueIdSeq = 0
func specUniqueId(_ prefix: String) -> String {
    specUniqueIdLock.lock()
    defer { specUniqueIdLock.unlock() }
    specUniqueIdSeq += 1
    return "\(prefix)-\(specUniqueIdSeq)"
}

// Today as "YYYY-MM-DD" on the device's local calendar, as the web's today()
// builds it from getFullYear / getMonth / getDate (spec#163: the UTC date it
// used to be is already tomorrow on a US evening). The fns that want a
// tenant's calendar take an offset and do the arithmetic themselves.
func specToday() -> String {
    let f = DateFormatter()
    f.calendar = Calendar(identifier: .gregorian)
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = TimeZone.current
    f.dateFormat = "yyyy-MM-dd"
    return f.string(from: Date())
}

// The closed Select's text: the label of the option whose value is the
// current one, else the placeholder (flagged, so it can draw secondary).
func specSelectLabel(_ options: Any?, _ value: Any?, _ placeholder: Any?) -> (text: String, isPlaceholder: Bool) {
    let current = specString(value ?? "")
    if let hit = specArr(options).first(where: { specString(specGet($0, "value") ?? "") == current }) {
        let label = specString(specGet(hit, "label") ?? "")
        return (label.isEmpty ? current : label, false)
    }
    let ph = specString(placeholder ?? "")
    return (ph.isEmpty ? (current.isEmpty ? "Select…" : current) : ph, current.isEmpty)
}

// A searchable Select's list for a query (Vector #2691), as select.spec's
// filteredOptions: an empty query keeps every option; otherwise an option
// stays when its label holds the query, ignoring case, or when it is marked
// `pinned` (a trailing action row such as "Add a new issue type…", which a
// search that matches nothing needs most). Order is kept.
/// Whether the option whose value is `value` says `disabled: true` (Vector
/// #5928): SpecSearchSelect's pick refuses it, as the web's selectAt does.
/// "" (the clear row) and a value no option has are never disabled.
func specSelectOptionDisabled(_ options: Any?, _ value: String) -> Bool {
    return specArr(options).contains { specString(specGet($0, "value") ?? "") == value && specTruthy(specGet($0, "disabled")) }
}

func specSelectFilter(_ options: Any?, _ query: String) -> [Any] {
    let all = specArr(options)
    let q = query.lowercased()
    if q.isEmpty { return all }
    return all.filter { specTruthy(specGet($0, "pinned")) || specString(specGet($0, "label") ?? "").lowercased().contains(q) }
}

// `Select(searchable: true)` on iOS (Vector #2691). A Menu cannot hold a text
// field, so the closed field (the emitter's label, the same one the Menu
// draws) opens a sheet: a native search field over the options, the picked
// one ticked, an optional clear row first. A pick writes the selection
// binding, which is how the Menu reports a pick too, and closes the sheet.
struct SpecSearchSelect<FieldLabel: View>: View {
    var title: String
    var options: Any?
    @Binding var selection: String
    var showClear: Bool = false
    var clearLabel: Any? = "Clear selection"
    // The caller's words for a search that matches nothing (Autocomplete's
    // `emptyText`, Vector I-7025). Empty keeps the system no-results screen.
    var emptyText: Any? = ""
    @ViewBuilder var label: () -> FieldLabel
    @State private var open = false
    @State private var query = ""

    var body: some View {
        Button {
            query = ""
            open = true
        } label: {
            label()
        }
        .buttonStyle(.plain)
        .accessibilityValue(specSelectLabel(options, selection, "").text)
        .sheet(isPresented: $open) {
            let filtered = specSelectFilter(options, query)
            NavigationStack {
                List {
                    if showClear && query.isEmpty {
                        Button { pick("") } label: {
                            Label(specString(clearLabel ?? "Clear selection"), systemImage: "xmark")
                        }
                    }
                    ForEach(Array(filtered.enumerated()), id: \.offset) { _, opt in
                        let value = specString(specGet(opt, "value") ?? "")
                        // Select's second line is `sub`; Autocomplete's
                        // (which opens this sheet) is `detail` (Vector I-7134).
                        let sub = specString(specGet(opt, "sub") ?? specGet(opt, "detail") ?? "")
                        // A disabled option (Vector #5928) is drawn greyed
                        // and cannot be tapped, as the web row refuses it.
                        let off = specTruthy(specGet(opt, "disabled"))
                        Button { pick(value) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: specOptionLabel(opt)).foregroundStyle(off ? Color.secondary : Color.primary)
                                    if !sub.isEmpty { Text(verbatim: sub).font(.footnote).foregroundStyle(Color.secondary) }
                                }
                                Spacer(minLength: 8)
                                if value == selection {
                                    Image(systemName: "checkmark").foregroundStyle(Color.accentColor).accessibilityHidden(true)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .disabled(off)
                        .accessibilityAddTraits(value == selection ? .isSelected : [])
                    }
                }
                .listStyle(.plain)
                // Ending the search closes the sheet, as Cancel does (spec#292).
                // On iOS 26 a focused search field takes over the navigation
                // bar, so Cancel is not on screen; the only control left is
                // the system's end-search button (a "Close" ✕), and alone it
                // dropped the keyboard and left the sheet open: two taps to
                // get out. A pick needs no search to end (it closes itself),
                // so the search ending with the sheet still up is that button.
                .background { SpecSearchEndWatcher { open = false } }
                // A search that leaves nothing (Vector #2130) says so, in
                // the phone's language, instead of a blank sheet. Only for a
                // search: options that never loaded are the caller's to say.
                .overlay {
                    if !query.isEmpty && filtered.isEmpty {
                        if specString(emptyText ?? "").isEmpty {
                            ContentUnavailableView.search(text: query)
                        } else {
                            ContentUnavailableView(specString(emptyText ?? ""), systemImage: "magnifyingglass")
                        }
                    }
                }
                // iOS-only placements, guarded so the helpers still build for
                // the macOS swiftc probes the compiler tests run.
                #if os(iOS)
                .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
                #else
                .searchable(text: $query)
                #endif
                .navigationTitle(title)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { open = false }
                    }
                }
            }
        }
    }

    private func pick(_ value: String) {
        if specSelectOptionDisabled(options, value) { return }
        selection = value
        open = false
    }
}

/// Calls `onEnd` when the search of the `.searchable` view around it ends
/// (`isSearching` true → false). Only a view inside the searchable one sees
/// `isSearching`, so SpecSearchSelect puts this in its List's background.
struct SpecSearchEndWatcher: View {
    @Environment(\.isSearching) private var isSearching
    var onEnd: () -> Void

    var body: some View {
        Color.clear
            .accessibilityHidden(true)
            .onChange(of: isSearching) { was, now in
                if was && !now { onEnd() }
            }
    }
}

// A display-format date string <-> Date, for the registry DatePicker. The
// formats are the three numeric ones date-format.spec's pickerDateFormat
// admits — 'MM/DD/YYYY', 'DD/MM/YYYY', 'YYYY-MM-DD' — and anything else reads
// as the first, as it does there. Parsing is by the positions of YYYY / MM /
// DD in the format, the way displayToISO does it, so the two targets accept
// the same strings. Noon UTC, so no calendar rounding can move the day.
func specDateFromDisplay(_ value: Any?, _ fmt: Any?) -> Date {
    let f = specPickerDateFormat(fmt)
    let s = specString(value ?? "")
    guard let yr = f.range(of: "YYYY"), let mr = f.range(of: "MM"), let dr = f.range(of: "DD") else { return Date() }
    func num(_ r: Range<String.Index>, _ len: Int) -> Int? {
        let start = f.distance(from: f.startIndex, to: r.lowerBound)
        guard s.count >= start + len else { return nil }
        let a = s.index(s.startIndex, offsetBy: start)
        let b = s.index(a, offsetBy: len)
        return Int(s[a..<b])
    }
    guard let y = num(yr, 4), let m = num(mr, 2), let d = num(dr, 2), (1...12).contains(m), (1...31).contains(d) else { return Date() }
    var c = DateComponents()
    c.year = y; c.month = m; c.day = d; c.hour = 12
    return specDateCalendar().date(from: c) ?? Date()
}

/// The calendar both edges of the picker read. SwiftUI's DatePicker draws (and
/// keeps the time of day of) its selection in the device's zone, so a day is
/// local noon here. UTC was wrong at both ends: a 9 pm pick in New York wrote
/// tomorrow, and Auckland's picker showed a stored day as the next one.
func specDateCalendar() -> Calendar {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone.current
    return cal
}

/// Today at local noon, where the empty picker's calendar opens.
func specDateDraftToday() -> Date {
    let cal = specDateCalendar()
    var c = cal.dateComponents([.year, .month, .day], from: Date())
    c.hour = 12
    return cal.date(from: c) ?? Date()
}

// ── Native time picker (Vector #1313) ────────────────────────────────────
// A primitive `textInput(x) { type: 'time' }`. The value is the web time
// input's: "HH:MM", 24-hour, a wall-clock time with no zone. The picker is
// held in GMT on a fixed day, so no device zone or DST change can move the
// minutes between the string and the wheel; the 12/24-hour face follows the
// device's own setting.
func specTimeFromHHMM(_ s: String) -> Date {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "GMT")!
    let parts = s.split(separator: ":")
    let h = parts.count >= 2 ? Int(parts[0]) ?? 0 : 0
    let m = parts.count >= 2 ? Int(parts[1].prefix(2)) ?? 0 : 0
    let c = DateComponents(year: 2001, month: 1, day: 1, hour: min(max(h, 0), 23), minute: min(max(m, 0), 59))
    return cal.date(from: c) ?? Date(timeIntervalSinceReferenceDate: 0)
}

func specTimeToHHMM(_ d: Date) -> String {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "GMT")!
    let c = cal.dateComponents([.hour, .minute], from: d)
    return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
}

/// True when `s` is a time the web input would hold: "HH:MM" (or with
/// seconds), hours 0-23, minutes 0-59. "" and junk are unset, never midnight.
func specTimeIsHHMM(_ s: String) -> Bool {
    let parts = s.split(separator: ":", omittingEmptySubsequences: false)
    guard parts.count == 2 || parts.count == 3,
          parts[0].count == 2, parts[1].count == 2,
          let h = Int(parts[0]), let m = Int(parts[1]) else { return false }
    return (0...23).contains(h) && (0...59).contains(m)
}

/// The device's wall clock now, as the GMT-held picker date: where an unset
/// field's wheel opens, as the web time input opens on the current time.
func specTimeDraftNow() -> Date {
    let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
    return specTimeFromHHMM(String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0))
}

/// `aria-invalid:` as the web reads it: set and not "false" (Vector I-5193).
func specAriaInvalid(_ v: Any?) -> Bool {
    let u = _unwrapOptional(v)
    if specIsNil(u) { return false }
    if let b = u as? Bool { return b }
    let s = specString(u).trimmingCharacters(in: .whitespaces).lowercased()
    return !(s.isEmpty || s == "false")
}

/// SwiftUI's DatePicker always shows a time, so bound straight to "" it drew
/// 00:00 and looked set: a mechanic tapped Extend and was told to pick a time
/// with nothing visibly missing (Vector I-5193). Empty, this draws the
/// `placeholder:` (else "--:--", as Android does) as a row; a tap opens the
/// wheel on the clock's time and writes only on Set. Set, it is the picker as
/// before, 00:00 included. `error` (the textInput's `aria-invalid:`) draws the
/// same red ring as the date field beside it.
struct SpecTimePicker: View {
    @Binding var text: String
    var wheel: Bool = false
    var disabled: Bool = false
    var placeholder: String = ""
    var error: Bool = false
    @State private var choosing = false
    @State private var draft = Date()

    private var shownPlaceholder: String { placeholder.isEmpty ? "--:--" : placeholder }

    var body: some View {
        field.specFieldError(error, message: "")
    }

    @ViewBuilder private var field: some View {
        if specTimeIsHHMM(text) {
            setPicker
        } else {
            Button {
                draft = specTimeDraftNow()
                choosing = true
            } label: {
                Text(shownPlaceholder).foregroundStyle(.secondary)
            }
            .accessibilityValue(shownPlaceholder)
            .disabled(disabled)
            .sheet(isPresented: $choosing) {
                NavigationStack {
                    wheelPicker
                        .padding(.horizontal)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { choosing = false } }
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Set") { text = specTimeToHHMM(draft); choosing = false }
                            }
                        }
                }
                .presentationDetents([.medium])
            }
        }
    }

    @ViewBuilder private var wheelPicker: some View {
        let p = DatePicker("", selection: $draft, displayedComponents: .hourAndMinute)
            .labelsHidden()
            .environment(\.timeZone, TimeZone(identifier: "GMT")!)
        #if canImport(UIKit)
        p.datePickerStyle(.wheel)
        #else
        p.datePickerStyle(.compact)
        #endif
    }

    @ViewBuilder private var setPicker: some View {
        let picker = DatePicker("", selection: Binding(
            get: { specTimeFromHHMM(text) },
            set: { let v = specTimeToHHMM($0); if v != text { text = v } }
        ), displayedComponents: .hourAndMinute)
            .labelsHidden()
            .environment(\.timeZone, TimeZone(identifier: "GMT")!)
            .disabled(disabled)
        #if canImport(UIKit)
        if wheel {
            picker.datePickerStyle(.wheel)
        } else {
            picker.datePickerStyle(.compact)
        }
        #else
        // macOS has no wheel; the helpers compile there for the fn tests.
        picker.datePickerStyle(.compact)
        #endif
    }
}

// ── Native segmented Picker (Vector #1289) ───────────────────────────────
// A `role: "radiogroup"` block with `data-ios-picker: 'segmented'` is a
// SpecSegmentedHost; every `role: "radio"` button is a SpecSegmentRadio. A
// hosted radio draws nothing and reports itself through SpecSegmentKey; the
// host draws one segmented Picker from the reports, in view order. The
// radios can therefore come from a loop, a slot or another component.

/// One radio's report. Equal by what the Picker shows, so a re-render that
/// changes nothing does not re-set the host's state.
struct SpecSegmentItem: Equatable, @unchecked Sendable {
    let label: String
    let checked: Bool
    let disabled: Bool
    let pick: () -> Void
    static func == (a: SpecSegmentItem, b: SpecSegmentItem) -> Bool {
        a.label == b.label && a.checked == b.checked && a.disabled == b.disabled
    }
}

struct SpecSegmentKey: PreferenceKey {
    static let defaultValue: [SpecSegmentItem] = []
    static func reduce(value: inout [SpecSegmentItem], nextValue: () -> [SpecSegmentItem]) {
        value.append(contentsOf: nextValue())
    }
}

private struct SpecSegmentHostedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var specSegmentHosted: Bool {
        get { self[SpecSegmentHostedKey.self] }
        set { self[SpecSegmentHostedKey.self] = newValue }
    }
}

struct SpecSegmentRadio<Content: View>: View {
    let label: String
    let checked: Bool
    let disabled: Bool
    let pick: () -> Void
    @ViewBuilder let content: () -> Content
    @Environment(\.specSegmentHosted) private var hosted

    var body: some View {
        if hosted {
            Color.clear
                .frame(width: 0, height: 0)
                .preference(key: SpecSegmentKey.self,
                            value: [SpecSegmentItem(label: label, checked: checked, disabled: disabled, pick: pick)])
        } else {
            content()
        }
    }
}

struct SpecSegmentedHost<Content: View>: View {
    let enabled: Bool
    let label: String
    let fill: Bool
    @ViewBuilder let content: () -> Content
    @State private var items: [SpecSegmentItem] = []

    var body: some View {
        if enabled {
            // A segmented Picker cannot disable one segment, so a disabled
            // option is refused here: the selection stays where it was.
            let selection = Binding<Int>(
                get: { items.firstIndex(where: { $0.checked }) ?? -1 },
                set: { i in
                    guard items.indices.contains(i), !items[i].disabled else { return }
                    items[i].pick()
                }
            )
            let picker = Picker(label, selection: selection) {
                ForEach(Array(items.enumerated()), id: \.offset) { i, item in
                    Text(item.label).tag(i)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .accessibilityLabel(label)
            Group {
                if fill { picker.frame(maxWidth: .infinity) } else { picker.fixedSize() }
            }
            // The radios stay mounted, unseen, so their reports keep coming.
            .background(
                content()
                    .environment(\.specSegmentHosted, true)
                    .hidden()
                    .accessibilityHidden(true)
            )
            .onPreferenceChange(SpecSegmentKey.self) { reported in
                MainActor.assumeIsolated { items = reported }
            }
        } else {
            content()
        }
    }
}

/// A native field's error state, as the web field and the iOS TextInput draw
/// it: the destructive ring around the field, the message under it, and the
/// message as the field's VoiceOver hint. One look for the DatePicker
/// (Vector #840) and the Select (Vector #1716). `inset` pads the field inside
/// the ring (a compact DatePicker draws its own capsule); a field with its own
/// box passes 0 and its `cornerRadius`, so the ring lies on its border.
struct SpecFieldErrorModifier: ViewModifier {
    let error: Bool
    let message: String
    var cornerRadius: CGFloat = 6
    var inset: CGFloat = 4
    var sets: [Int] = []

    func body(content: Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            content
                .padding(error ? inset : 0)
                .overlay(RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(error ? ThemeManager.shared.color("destructive") : Color.clear, lineWidth: 1.5))
                .accessibilityHint(error ? message : "")
            if error && !message.isEmpty {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(ThemeManager.shared.color("destructive"))
                    .fixedSize(horizontal: false, vertical: true)
                    // Announced, as the web fields' line is (spec#575).
                    .specLiveRegion([message], assertive: true, sets: sets)
            }
        }
    }
}

extension View {
    func specFieldError(_ error: Bool, message: String, cornerRadius: CGFloat = 6, inset: CGFloat = 4, sets: [Int] = []) -> some View {
        modifier(SpecFieldErrorModifier(error: error, message: message, cornerRadius: cornerRadius, inset: inset, sets: sets))
    }
}

/// The registry DatePicker on iOS. SwiftUI's DatePicker always shows a date,
/// so bound straight to an empty value it drew today and looked set. Empty,
/// this draws the placeholder as a row; a tap opens a calendar that saves on
/// Set only, so no date is written by looking. Set, it is the compact picker
/// plus Clear, which writes "" back as the web picker's clear does.
struct SpecOptionalDatePicker: View {
    @Binding var text: String
    let format: Any?
    let placeholder: String
    /// What VoiceOver calls the field (specDatePickerName).
    let name: String
    let disabled: Bool
    let error: Bool
    let errorMessage: String
    /// How often the error's states emptied or filled (specLiveRegion).
    let sets: [Int]
    /// Clear as the ⓧ glyph rather than the word: a primitive date input sits
    /// two to a row (Vector #1282, Days Off), where two pickers and two
    /// "Clear"s overflow a phone and the word wraps to "Cle / ar".
    let iconClear: Bool
    @State private var choosing = false
    @State private var draft = Date()

    init(text: Binding<String>, format: Any?, placeholder: Any?, label: Any? = "", ariaLabel: Any? = "",
         disabled: Bool = false, error: Bool = false, errorMessage: Any? = "", iconClear: Bool = false, sets: [Int] = []) {
        self.sets = sets
        self.iconClear = iconClear
        self._text = text
        self.format = format
        let ph = specString(placeholder ?? "")
        self.placeholder = ph.isEmpty ? "Set a date" : ph
        self.name = specDatePickerName(ariaLabel, label)
        self.disabled = disabled
        self.error = error
        self.errorMessage = specString(errorMessage ?? "")
    }

    private var isSet: Bool { specDateIsDisplay(text, format) }

    // `error` / `errorMessage`: the red ring and the line under the field, as
    // the web picker and the iOS TextInput draw them. Dropped, a date the page
    // refused looked fine and Save did nothing (Vector #840, Mx confirm sheet).
    var body: some View {
        field.specFieldError(error, message: errorMessage, sets: sets)
    }

    @ViewBuilder private var field: some View {
        if isSet {
            HStack(spacing: iconClear ? 6 : 12) {
                // Named, and the name kept when the label is hidden: "" here
                // left VoiceOver nothing to say (Vector #1663).
                DatePicker(name, selection: Binding(
                    get: { specDateFromDisplay(text, format) },
                    set: { text = specDateToDisplay($0, format) }
                ), displayedComponents: .date)
                    .datePickerStyle(.compact)
                    .labelsHidden()
                if !disabled && iconClear {
                    Button { text = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear date")
                } else if !disabled {
                    Button("Clear") { text = "" }
                        .font(.subheadline)
                        .accessibilityLabel("Clear date")
                }
            }
            .disabled(disabled)
        } else {
            Button {
                draft = specDateDraftToday()
                choosing = true
            } label: {
                Text(placeholder).foregroundStyle(.secondary)
            }
            // The field's name, its words the value: "Defer until, Pick a
            // date", as the web's named input reads its placeholder.
            .accessibilityLabel(name)
            .accessibilityValue(placeholder)
            .disabled(disabled)
            .sheet(isPresented: $choosing) {
                NavigationStack {
                    DatePicker(name, selection: $draft, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .padding(.horizontal)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) { Button("Cancel") { choosing = false } }
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Set") { text = specDateToDisplay(draft, format); choosing = false }
                            }
                        }
                }
                .presentationDetents([.medium, .large])
            }
        }
    }
}

/// The date field's accessible name, the web DatePicker's chain: `ariaLabel`,
/// else `label`, else "Date picker" (date-picker.spec; the same words are its
/// catalog key, and the iOS build is English only).
func specDatePickerName(_ ariaLabel: Any?, _ label: Any?) -> String {
    let aria = specString(_unwrapOptional(ariaLabel))
    if !aria.isEmpty { return aria }
    let lbl = specString(_unwrapOptional(label))
    return lbl.isEmpty ? "Date picker" : lbl
}

/// What VoiceOver calls a labelled field (TextInput, DatePicker): `ariaLabel`,
/// else the visible `label`, as the web's registry fields name their control.
/// "" when both are, so the caller keeps whatever name the control had.
func specFieldName(_ ariaLabel: Any?, _ label: Any?) -> String {
    let aria = specString(_unwrapOptional(ariaLabel))
    return aria.isEmpty ? specString(_unwrapOptional(label)) : aria
}

/// True when a field's name already speaks its visible label, so the label
/// Text above it is hidden from VoiceOver (Vector #1840). Read, it made a swipe
/// say "Defer until", then "Defer until, Pick a date". A different ariaLabel
/// keeps the label readable: its words are said nowhere else.
func specLabelNamesField(_ ariaLabel: Any?, _ label: Any?) -> Bool {
    let aria = specString(_unwrapOptional(ariaLabel))
    return aria.isEmpty || aria == specString(_unwrapOptional(label))
}

/// True when `value` parses as a date in `fmt`; "" and junk are unset.
func specDateIsDisplay(_ value: Any?, _ fmt: Any?) -> Bool {
    let s = specString(value ?? "")
    if s.isEmpty { return false }
    let d = specDateFromDisplay(s, fmt)
    return specDateToDisplay(d, fmt) == s
}

func specDateToDisplay(_ date: Date, _ fmt: Any?) -> String {
    let c = specDateCalendar().dateComponents([.year, .month, .day], from: date)
    let y = String(format: "%04d", c.year ?? 0), m = String(format: "%02d", c.month ?? 0), d = String(format: "%02d", c.day ?? 0)
    switch specPickerDateFormat(fmt) {
    case "DD/MM/YYYY": return "\(d)/\(m)/\(y)"
    case "YYYY-MM-DD": return "\(y)-\(m)-\(d)"
    default: return "\(m)/\(d)/\(y)"
    }
}

private func specPickerDateFormat(_ fmt: Any?) -> String {
    let f = specString(fmt ?? "")
    return ["MM/DD/YYYY", "DD/MM/YYYY", "YYYY-MM-DD"].contains(f) ? f : "MM/DD/YYYY"
}

// JS `a ?? b` — null/undefined only, never merely falsy. Separate from
// specOr on purpose: `0 ?? 60` is 0 and `0 || 60` is 60.
func specCoalesce(_ a: Any?, _ b: @autoclosure () -> Any?) -> Any? {
    return specIsNil(a) ? b() : a
}

// JS `parseFloat` — leading whitespace skipped, the LONGEST numeric prefix
// taken, NaN when there is none. "12.5kg" is 12.5 and "abc" is NaN; neither
// is an error.
func specParseFloat(_ v: Any?) -> Double {
    let s = Array(specString(v).trimmingCharacters(in: .whitespacesAndNewlines))
    var i = 0
    var out = ""
    if i < s.count, s[i] == "+" || s[i] == "-" { out.append(s[i]); i += 1 }
    if s[i...].starts(with: Array("Infinity")) { return out.hasPrefix("-") ? -.infinity : .infinity }
    var sawDigit = false, sawDot = false
    while i < s.count {
        let c = s[i]
        if c.isNumber { out.append(c); sawDigit = true; i += 1 }
        else if c == "." && !sawDot { out.append(c); sawDot = true; i += 1 }
        else { break }
    }
    if !sawDigit { return Double.nan }
    // Exponent, only when it is complete — JS reads "1e" as 1.
    if i < s.count, s[i] == "e" || s[i] == "E" {
        var j = i + 1
        var exp = String(s[i])
        if j < s.count, s[j] == "+" || s[j] == "-" { exp.append(s[j]); j += 1 }
        var expDigits = false
        while j < s.count, s[j].isNumber { exp.append(s[j]); expDigits = true; j += 1 }
        if expDigits { out += exp }
    }
    return Double(out) ?? Double.nan
}

// JS `parseInt` — the same longest-prefix rule in a radix, so "3.7" is 3 and
// "12abc" is 12. A radix of 0 is an omitted one: base 10, or 16 after a
// leading 0x ("0x1A" is 26; the emitter passed 10 and got 0, #1788). Radix 16
// accepts the 0x too, as JS does.
func specParseInt(_ v: Any?, _ radix: Int) -> Double {
    var s = Substring(specTrim(specJsString(v)))
    var neg = false
    if s.first == "+" { s = s.dropFirst() }
    else if s.first == "-" { neg = true; s = s.dropFirst() }
    var r = (radix == 0) ? 10 : radix
    // JS answers NaN for a radix outside 2...36; `Int(_:radix:)` TRAPPED on
    // one (Vector #1639).
    guard (2...36).contains(r) else { return Double.nan }
    if radix == 0 || radix == 16, s.lowercased().hasPrefix("0x") { s = s.dropFirst(2); r = 16 }
    var digits = ""
    var val = 0.0
    for c in s {
        guard let d = specDigitValue(c), d < r else { break }
        digits.append(c)
        val = val * Double(r) + Double(d)
    }
    guard !digits.isEmpty else { return Double.nan }
    // Radix 10 through Double's own parser, which rounds a long digit run
    // exactly as JS does; the running sum is only exact up to 2^53.
    if r == 10, let exact = Double(digits) { val = exact }
    return neg ? -val : val
}

/// An ASCII digit or letter's value as a radix digit (a/A = 10 … z/Z = 35).
private func specDigitValue(_ c: Character) -> Int? {
    guard let a = c.asciiValue else { return nil }
    switch a {
    case 48...57: return Int(a) - 48
    case 97...122: return Int(a) - 87
    case 65...90: return Int(a) - 55
    default: return nil
    }
}

/// `toString(x, radix)`: JS's Number.prototype.toString(radix), fraction
/// included ((3.5).toString(2) is "11.1"), and past Int.max the digits V8
/// writes. `String(_:radix:)` dropped the fraction and clamped to Int.max
/// (#1788); it TRAPS on a radix outside 2...36, where JS throws, and a
/// non-finite x has no Int at all, so both print base 10 (Vector #1639).
func specRadixString(_ v: Double, _ radix: Int) -> String {
    guard v.isFinite, (2...36).contains(radix), radix != 10 else { return specNumberText(v) }
    return specDoubleToRadix(v, radix)
}

/// V8's DoubleToRadixCString (src/numbers/conversions.cc), for a finite value
/// and a radix other than 10. Kotlin's specToString runs the same steps.
private func specDoubleToRadix(_ valueArg: Double, _ radix: Int) -> String {
    let chars = Array("0123456789abcdefghijklmnopqrstuvwxyz")
    var value = valueArg
    let negative = value < 0
    if negative { value = -value }
    var integer = value.rounded(.down)
    var fraction = value - integer
    // Fraction digits only as far as the input double's own precision.
    var delta = max(Double.leastNonzeroMagnitude, 0.5 * (value.nextUp - value))
    var frac: [Int] = []
    if fraction >= delta {
        repeat {
            fraction *= Double(radix)
            delta *= Double(radix)
            let digit = Int(fraction)
            frac.append(digit)
            fraction -= Double(digit)
            // Round to even.
            if fraction > 0.5 || (fraction == 0.5 && digit & 1 == 1), fraction + delta > 1 {
                // Carry back through the digits already written.
                while true {
                    guard let last = frac.popLast() else { integer += 1; break }
                    if last + 1 < radix { frac.append(last + 1); break }
                }
                break
            }
        } while fraction >= delta
    }
    // Integer digits; past 2^53 the low ones are not represented, so they are 0.
    var whole: [Character] = []
    while integer / Double(radix) >= 9007199254740992.0 {
        integer /= Double(radix)
        whole.append("0")
    }
    repeat {
        let remainder = integer.truncatingRemainder(dividingBy: Double(radix))
        whole.append(chars[Int(remainder)])
        integer = (integer - remainder) / Double(radix)
    } while integer > 0
    let fracText = frac.isEmpty ? "" : "." + String(frac.map { chars[$0] })
    return (negative ? "-" : "") + String(whole.reversed()) + fracText
}

/// `range(start, end)` and `range(start, end, step)`, as the JS emission's
/// `Array.from({ length })`: start, start + step, … for end − start elements
/// (ceil((end − start) / step) with a step), so range(0.5, 3) is [0.5, 1.5]
/// where truncating the bounds said [0, 1, 2] (#1788). A range that runs the
/// wrong way, or a zero step (JS throws), is empty; `start..<end` and
/// `stride(by: 0)` TRAPPED on those (Vector #1639).
func specRange(_ start: Double, _ end: Double, _ step: Double? = nil) -> [Double] {
    let st = step ?? 1
    let count = step == nil ? end - start : ((end - start) / st).rounded(.up)
    guard count.isFinite, count >= 1, count < Double(Int.max) else { return [] }
    return (0..<Int(count)).map { start + Double($0) * st }
}

/// `fromEntries(list)`: JS `Object.fromEntries`, where a repeated key keeps
/// the LAST value. `Dictionary(uniqueKeysWithValues:)` TRAPPED on a repeat,
/// and `as! String` on a non-string key (Vector #1639); JS writes the key as
/// text. An entry that is not a list of two is skipped.
func specFromEntries(_ list: Any?) -> [String: Any] {
    var out: [String: Any] = [:]
    for e in specArr(list) {
        let pair = specArr(e)
        guard pair.count >= 2 else { continue }
        out[specPropertyKey(pair[0])] = pair[1]
    }
    return out
}

/// A map's keys in JS's order as far as this target can give it: integer-like
/// keys ("0", "2", "10") first, ascending, as JS lists them. JS lists the rest
/// in INSERTION order, which a Swift Dictionary does not keep (nor does a
/// JSONSerialization NSDictionary), so the rest come sorted, which at least
/// answers the same on every launch; dictionary order changed per process.
private func specOrderedKeys(_ m: Any) -> [String] {
    var all: [String] = []
    if let d = m as? [String: Any] { all = Array(d.keys) }
    else if let nd = m as? NSDictionary { all = nd.allKeys.map { specPropertyKey($0) } }
    func index(_ k: String) -> UInt64? {
        guard let n = UInt64(k), String(n) == k, n < 4294967295 else { return nil }
        return n
    }
    let indices = all.compactMap { k in index(k).map { (k, $0) } }.sorted { $0.1 < $1.1 }.map { $0.0 }
    let rest = all.filter { index($0) == nil }.sorted { specCompareUTF16($0, $1) < 0 }
    return indices + rest
}

/// `keys(v)`: a map's keys (see specOrderedKeys), a list's or a string's
/// indices as text, as JS's Object.keys. Anything else is [].
func specKeys(_ v: Any?) -> [Any] {
    let u = _unwrapOptional(v)
    if let a = u as? [Any] { return a.indices.map { String($0) } }
    if let s = u as? String { return (0..<s.utf16.count).map { String($0) } }
    if let u, u is [String: Any] || u is NSDictionary { return specOrderedKeys(u) }
    return []
}

/// `values(v)`, in the order specKeys lists the keys: a list's elements, a
/// string's UTF-16 units.
func specValues(_ v: Any?) -> [Any] {
    let u = _unwrapOptional(v)
    if let a = u as? [Any] { return a }
    if u is String { return specKeys(u).map { specGet(u, $0) ?? (Optional<Any>.none as Any) } }
    if let u, u is [String: Any] || u is NSDictionary {
        return specOrderedKeys(u).map { specGet(u, $0) ?? (Optional<Any>.none as Any) }
    }
    return []
}

/// `entries(v)`: `[key, value]` pairs, in the order specKeys lists the keys.
func specEntries(_ v: Any?) -> [Any] {
    return specKeys(v).map { [$0, specGet(v, $0) ?? (Optional<Any>.none as Any)] as [Any] }
}

/// `haversine(lat1, lng1, lat2, lng2)`: great-circle metres on a 6,371 km
/// sphere, the JS emission's formula term for term. ir-to-swift has always
/// called this; it was never written, so a fn using it did not build for iOS
/// (Vector #1639).
func specHaversine(_ lat1: Double, _ lng1: Double, _ lat2: Double, _ lng2: Double) -> Double {
    let r = 6371e3
    let dLat = (lat2 - lat1) * Double.pi / 180
    let dLng = (lng2 - lng1) * Double.pi / 180
    let a = pow(sin(dLat / 2), 2) + cos(lat1 * Double.pi / 180) * cos(lat2 * Double.pi / 180) * pow(sin(dLng / 2), 2)
    return r * 2 * atan2(sqrt(a), sqrt(1 - a))
}

/// `bearing(lat1, lng1, lat2, lng2)`: initial course in degrees from north,
/// 0 up to 360, as the JS emission computes it (Vector #1639, as above).
func specBearing(_ lat1: Double, _ lng1: Double, _ lat2: Double, _ lng2: Double) -> Double {
    let la1 = lat1 * Double.pi / 180
    let la2 = lat2 * Double.pi / 180
    let dLng = (lng2 - lng1) * Double.pi / 180
    let y = sin(dLng) * cos(la2)
    let x = cos(la1) * sin(la2) - sin(la1) * cos(la2) * cos(dLng)
    return (atan2(y, x) * 180 / Double.pi + 360).truncatingRemainder(dividingBy: 360)
}

/// `deepMerge(a, b)`: two maps merge key by key, recursively; anything else
/// in `b` (a list, a scalar, null) replaces `a`. The JS emission's rule; on
/// this target null and undefined are one value, so a null `b` replaces too,
/// as Kotlin's does. Called by ir-to-swift, never written (Vector #1639).
func deepMerge(_ a: Any?, _ b: Any?) -> Any {
    let ua = _unwrapOptional(a), ub = _unwrapOptional(b)
    if let ma = ua.flatMap({ $0 as? [String: Any] }), let mb = ub.flatMap({ $0 as? [String: Any] }) {
        var out = ma
        for (k, v) in mb { out[k] = deepMerge(ma[k], v) }
        return out
    }
    return ub ?? (Optional<Any>.none as Any)
}

// JS `Math.round`: half toward +Infinity. Swift's `.rounded()` is half away
// from zero, so the two disagree on every negative half — Math.round(-2.5)
// is -2, (-2.5).rounded() is -3. A margin, a delta and a temperature are all
// routinely negative, and the difference is a whole unit.
//
// Not floor(v + 0.5), whose add rounds: 4503599627370497 + 0.5 is
// 4503599627370498 (#1788), and 0.49999999999999994 + 0.5 is 1.
func specRound(_ v: Double) -> Double {
    if v.isNaN || v.isInfinite { return v }
    let f = v.rounded(.down)
    let r = v - f >= 0.5 ? f + 1 : f
    return r == 0 && v < 0 ? -0.0 : r
}

/// `isNaN(x)`: JS Number.isNaN, true only for the number NaN. Text is not
/// coerced, so isNaN("abc") is false (#1788); the idiom `isNaN(v * 1)`
/// coerces first.
func specIsNaN(_ v: Any?) -> Bool {
    if case let .num(d) = _specKind(v) { return d.isNaN }
    return false
}

/// `min(a, b, …)`: JS Math.min, so NaN anywhere is NaN and -0 is below 0.
/// Swift's `min` skipped a NaN (#1788).
func specMin(_ xs: Any?...) -> Double {
    var acc = Double.infinity
    for x in xs {
        let d = specNum(x)
        if d.isNaN { return .nan }
        if d < acc || (d == 0 && acc == 0 && d.sign == .minus) { acc = d }
    }
    return acc
}

/// `max(a, b, …)`: JS Math.max.
func specMax(_ xs: Any?...) -> Double {
    var acc = -Double.infinity
    for x in xs {
        let d = specNum(x)
        if d.isNaN { return .nan }
        if d > acc || (d == 0 && acc == 0 && acc.sign == .minus) { acc = d }
    }
    return acc
}

// JS `Number.prototype.toFixed`.
//
// NOT `String(format: "%.Nf")`, which rounds half to EVEN: (0.25).toFixed(1)
// is "0.3" in JS and "0.2" through printf, and (0.125).toFixed(2) is "0.13"
// against "0.12". The cases that differ are exactly the ones a person would
// check by hand.
//
// Scaling by a power of ten and rounding is NOT the fix — it introduces its
// own error and gets (8.345).toFixed(2) wrong, which printf gets right. So
// this works on the double's EXACT decimal expansion (a binary double always
// has a finite one) and applies JS's half-away-from-zero rule to the digit
// string. 60 places is past the end of that expansion for any value this is
// reachable with, so a tail of "5000…" is an exact half and nothing else is.
//
// JS takes 0...100 digits (this stopped at 20), and from 1e21 up prints the
// number as String(x) would ("1e+21"), #1788.
func specToFixed(_ v: Double, _ digits: Int) -> String {
    if v.isNaN { return "NaN" }
    if abs(v) >= 1e21 { return specNumberText(v) }
    let d = max(0, min(100, digits))
    let neg = v < 0
    let exact = String(format: "%.\(max(60, d + 1))f", abs(v))
    let parts = exact.split(separator: ".", maxSplits: 1)
    var intPart = Array(String(parts[0]))
    var frac = Array(parts.count > 1 ? String(parts[1]) : "")
    while frac.count < d + 1 { frac.append("0") }

    // Round half away from zero at position d.
    let tail = frac[d...]
    let first = tail.first!
    var roundUp = false
    if first > "5" { roundUp = true }
    else if first == "5" { roundUp = true }   // exact half OR more — both round up
    frac = Array(frac[0..<d])

    if roundUp {
        var i = frac.count - 1
        var carry = true
        while carry && i >= 0 {
            if frac[i] == "9" { frac[i] = "0"; i -= 1 }
            else { frac[i] = Character(String(Int(String(frac[i]))! + 1)); carry = false }
        }
        if carry {
            var j = intPart.count - 1
            while carry && j >= 0 {
                if intPart[j] == "9" { intPart[j] = "0"; j -= 1 }
                else { intPart[j] = Character(String(Int(String(intPart[j]))! + 1)); carry = false }
            }
            if carry { intPart.insert("1", at: 0) }
        }
    }
    let body = d > 0 ? String(intPart) + "." + String(frac) : String(intPart)
    // The sign follows the INPUT, not the result: JS (-0.04).toFixed(1) is
    // "-0.0". Negative zero itself is not negative (-0 < 0 is false), which is
    // why (-0).toFixed(1) is "0.0" — the same test gives both answers.
    return neg ? "-" + body : body
}

/// `x == null` in Spec. NSNull counts: every value a fn reads off the server
/// comes through JSONSerialization, which decodes a JSON `null` as NSNull, so
/// unwrapping Optionals alone answered "not null" for exactly the fields a
/// null guard exists for. A web `== null` is true for both.
func specIsNil(_ v: Any?) -> Bool {
    guard let u = _unwrapOptional(v) else { return true }
    return u is NSNull
}

/// -1, 0 or 1: two strings by UTF-16 code unit, JS's string order.
func specCompareUTF16(_ a: String, _ b: String) -> Int {
    var ia = a.utf16.makeIterator(), ib = b.utf16.makeIterator()
    while true {
        switch (ia.next(), ib.next()) {
        case (nil, nil): return 0
        case (nil, _): return -1
        case (_, nil): return 1
        case let (x?, y?): if x != y { return x < y ? -1 : 1 }
        }
    }
}

/// A Spec value sorted into JS's kinds, for `==` and `===`.
private enum _SpecKind {
    case null, bool(Bool), num(Double), str(String), object(Any)
}

private func _specKind(_ v: Any?) -> _SpecKind {
    guard let u = _unwrapOptional(v), !(u is NSNull) else { return .null }
    if let s = u as? String { return .str(s) }
    // A JSON boolean is a CFBoolean NSNumber, which also casts to Double.
    if let n = u as? NSNumber, CFGetTypeID(n) == CFBooleanGetTypeID() { return .bool(n.boolValue) }
    if let d = u as? Double { return .num(d) }
    if let i = u as? Int { return .num(Double(i)) }
    if let b = u as? Bool { return .bool(b) }
    if let f = u as? Float { return .num(Double(f)) }
    return .object(u)
}

/// Two objects are `==` only when they are the SAME object. A server row
/// (NSDictionary / NSArray) is a reference, so the row a view stored is equal
/// to itself; a list or map Spec code built is a Swift value with no identity,
/// so it equals nothing, as two separately built JS objects never do.
private func _specSameObject(_ a: Any, _ b: Any) -> Bool {
    guard type(of: a) is AnyClass, type(of: b) is AnyClass else { return false }
    return (a as AnyObject) === (b as AnyObject)
}

/// JS loose `a == b`, which is what Spec's `==` means. It compared the two
/// sides' TEXT, so `null == ""` was true and `true == 1`, `0 == ""` and
/// `[] == false` were false (#1788).
func specEq(_ a: Any?, _ b: Any?) -> Bool {
    return _specLooseEq(_specKind(a), _specKind(b))
}

func specNeq(_ a: Any?, _ b: Any?) -> Bool {
    return !specEq(a, b)
}

private func _specLooseEq(_ x: _SpecKind, _ y: _SpecKind) -> Bool {
    switch (x, y) {
    case (.null, .null): return true
    case (.null, _), (_, .null): return false
    case let (.num(p), .num(q)): return p == q
    case let (.str(p), .str(q)): return p.utf16.elementsEqual(q.utf16)
    case let (.bool(p), .bool(q)): return p == q
    case let (.object(p), .object(q)): return _specSameObject(p, q)
    case let (.num(p), .str(q)): return p == specStringToNumber(q)
    case let (.str(p), .num(q)): return specStringToNumber(p) == q
    case let (.bool(p), _): return _specLooseEq(.num(p ? 1 : 0), y)
    case let (_, .bool(q)): return _specLooseEq(x, .num(q ? 1 : 0))
    case let (_, .object(q)): return _specLooseEq(x, _specPrimitiveKind(q))
    case let (.object(p), _): return _specLooseEq(_specPrimitiveKind(p), y)
    }
}

/// An object's ToPrimitive as a kind; something with no text of its own (a
/// closure, a Date) is null here, which equals nothing but null.
private func _specPrimitiveKind(_ o: Any) -> _SpecKind {
    let k = _specKind(_specToPrimitive(o))
    if case .object = k { return .null }
    return k
}

/// JS `===` (strict), for `indexOf` over a list.
func specStrictEq(_ a: Any?, _ b: Any?) -> Bool {
    switch (_specKind(a), _specKind(b)) {
    case (.null, .null): return true
    case let (.num(p), .num(q)): return p == q
    case let (.str(p), .str(q)): return p.utf16.elementsEqual(q.utf16)
    case let (.bool(p), .bool(q)): return p == q
    case let (.object(p), .object(q)): return _specSameObject(p, q)
    default: return false
    }
}

/// JS SameValueZero, for `includes` over a list: `===`, except NaN finds NaN.
func specSameValueZero(_ a: Any?, _ b: Any?) -> Bool {
    if case let .num(p) = _specKind(a), case let .num(q) = _specKind(b), p.isNaN, q.isNaN { return true }
    return specStrictEq(a, b)
}

/// Unwrap nested Optional<Any> wrappers so `as? [Any]` can succeed against
/// values that arrive through `Any?` pipelines (e.g. ViewModel state).
///
/// Through a protocol every Optional conforms to, not `Mirror`: this runs on
/// every specGet / specIsNil, so a view body reading a server row pays it per
/// field, and building a Mirror per call was the second-largest cost in a row
/// body after specGet's dictionary cast (Vector #766).
private func _unwrapOptional(_ val: Any?) -> Any? {
    guard let v = val else { return nil }
    var current: Any = v
    while let wrapped = current as? _SpecOptional {
        guard let inner = wrapped._specWrapped else { return nil }
        current = inner
    }
    return current
}

private protocol _SpecOptional { var _specWrapped: Any? { get } }
extension Optional: _SpecOptional {
    fileprivate var _specWrapped: Any? {
        switch self {
        case .some(let w): return w
        case .none: return nil
        }
    }
}

/// Stable hashable key for a tuple of Any-typed View params. The emitter no
/// longer calls it (its `.task(id:)` prop re-sync wrote stale props over newer
/// VM state, spec#296); kept so a view generated before that still builds
/// against these helpers.
func specPropsKey(_ values: [Any?]) -> String {
    // A map prop by its CONTENT, not specString's "[object Object]" (JS's
    // text, #1788): the key must change when the map does, or `.task(id:)`
    // never re-fires for a new row.
    return values.map { specChangeKey($0) }.joined(separator: "\u{1f}")
}

/// A value's CONTENT as text, for the surface's own "did this change" checks
/// (a prop key, a watch, the params sync). A list or map is described element
/// by element; specString's JS text ("[object Object]") is the same for every
/// map, so a watch on one would never fire again (#1788).
func specChangeKey(_ v: Any?) -> String {
    guard let u = _unwrapOptional(v) else { return "" }
    if u is [String: Any] || u is NSDictionary || u is [Any] { return String(describing: u) }
    return specString(u)
}

/// Content equality, for those same checks. Not specEq: JS `==` never finds
/// two maps equal, so a params sync built on it would write every prop on
/// every pass.
func specSame(_ a: Any?, _ b: Any?) -> Bool {
    return specChangeKey(a) == specChangeKey(b)
}

/// Call the function a prop or a signal holds (spec#485): `cb(1)` in a
/// component whose `cb` is a param. The param is `Any?`, which Swift will not
/// call. An argument the function does not take is dropped and one the caller
/// left out is null, as in JS. Something that is not a function is JS's
/// TypeError: logged, and the call answers null. A function is found by its
/// exact type: an arrow answers `Any`, a fn passed by name `Any?`, or nothing
/// when it returns no value (spec#489).
@discardableResult
func specCall(_ f: Any?, _ args: Any?...) -> Any { return specCallWith(f, args.map { $0 ?? (Optional<Any>.none as Any) }) }

/// specCall with its arguments in a list: the payload an event carries.
@discardableResult
func specCallWith(_ f: Any?, _ args: [Any]) -> Any {
    func a(_ i: Int) -> Any { return i < args.count ? args[i] : (Optional<Any>.none as Any) }
    switch _unwrapOptional(f) {
    case let g as () -> Any: return g()
    case let g as (Any) -> Any: return g(a(0))
    case let g as (Any, Any) -> Any: return g(a(0), a(1))
    case let g as (Any, Any, Any) -> Any: return g(a(0), a(1), a(2))
    case let g as (Any, Any, Any, Any) -> Any: return g(a(0), a(1), a(2), a(3))
    case let g as (Any, Any, Any, Any, Any) -> Any: return g(a(0), a(1), a(2), a(3), a(4))
    case let g as (Any, Any, Any, Any, Any, Any) -> Any: return g(a(0), a(1), a(2), a(3), a(4), a(5))
    case let g as () -> Any?: return g() as Any
    case let g as (Any) -> Any?: return g(a(0)) as Any
    case let g as (Any, Any) -> Any?: return g(a(0), a(1)) as Any
    case let g as (Any, Any, Any) -> Any?: return g(a(0), a(1), a(2)) as Any
    case let g as (Any, Any, Any, Any) -> Any?: return g(a(0), a(1), a(2), a(3)) as Any
    case let g as (Any, Any, Any, Any, Any) -> Any?: return g(a(0), a(1), a(2), a(3), a(4)) as Any
    case let g as (Any, Any, Any, Any, Any, Any) -> Any?: return g(a(0), a(1), a(2), a(3), a(4), a(5)) as Any
    case let g as () -> Void: g()
    case let g as (Any) -> Void: g(a(0))
    case let g as (Any, Any) -> Void: g(a(0), a(1))
    case let g as (Any, Any, Any) -> Void: g(a(0), a(1), a(2))
    case let g as (Any, Any, Any, Any) -> Void: g(a(0), a(1), a(2), a(3))
    case let other: NSLog("Spec: %@ is not a function", specJsString(other))
    }
    return Optional<Any>.none as Any
}

/// Cast Any/Any? to [Any], unwrapping nested Optionals first.
func specArr(_ val: Any?) -> [Any] {
    guard let v = _unwrapOptional(val) else { return [] }
    if let a = v as? [Any] { return a }
    if let a = v as? [[String: Any]] { return a.map { $0 as Any } }
    return []
}

/// Functional helpers — typed wrappers around Array operations so the
/// compiler doesn't have to infer through `as?` casts inside expressions.
func specFirst(_ arr: Any?, _ predicate: (Any) -> Bool) -> Any? {
    return specArr(arr).first(where: predicate)
}

func specFilter(_ arr: Any?, _ predicate: (Any) -> Bool) -> [Any] {
    return specArr(arr).filter(predicate)
}

func specMap(_ arr: Any?, _ transform: (Any) -> Any) -> [Any] {
    return specArr(arr).map(transform)
}

func specMapIndexed(_ arr: Any?, _ transform: (Any, Int) -> Any) -> [Any] {
    return specArr(arr).enumerated().map { transform($1, $0) }
}

func specSome(_ arr: Any?, _ predicate: (Any) -> Bool) -> Bool {
    return specArr(arr).contains(where: predicate)
}

/// Mirrors JS `findIndex`: the position of the first match, or -1 on a miss.
/// Returns Double because every Spec number is a Double on this target — an Int
/// here would make `idx == -1` fail to type-check at the call site.
func specFindIndex(_ arr: Any?, _ predicate: (Any) -> Bool) -> Double {
    return Double(specArr(arr).firstIndex(where: predicate) ?? -1)
}

/// `concat(list, b)`: the list's elements, then b's when b is a list, else b
/// itself, as JS's concat. A b that was not a list was dropped (#1788).
func specConcat(_ a: Any?, _ b: Any?) -> [Any] {
    let ub = _unwrapOptional(b)
    if let l = ub as? [Any] { return specArr(a) + l }
    return specArr(a) + [ub ?? (Optional<Any>.none as Any)]
}

/// `concat(a, b)` when `a` is not known to be a list: a string `a` joins
/// text, as JS's String.prototype.concat ("ab" + "c"); anything else is the
/// list form.
func specConcatValue(_ a: Any?, _ b: Any?) -> Any {
    if let s = _unwrapOptional(a) as? String { return s + specJsString(b) }
    return specConcat(a, b)
}

/// `join(list, sep)`: elements as JS renders them (a null as nothing, a
/// nested list joined with ","). A null separator renders "" like any null
/// text (Kotlin's deliberate rule 1; JS writes "null").
func specJoin(_ list: Any?, _ sep: Any?) -> String {
    return specArr(list).map { specString($0) }.joined(separator: specString(sep))
}

/// `sort(list)` with no comparator: elements compare as their JS text by
/// UTF-16 code unit, so 10 sorts before 9 and null sorts as "null" (Swift
/// put it first, as ""). Stable, as V8's is.
func specSortDefault(_ list: Any?) -> [Any] {
    let keyed = specArr(list).map { ($0, specJsString($0)) }
    return keyed.sorted { specCompareUTF16($0.1, $1.1) < 0 }.map { $0.0 }
}

/// `push(arr, item)` — append in place AND yield the array.
///
/// JS's emission is `(arr.push(item), arr)`: the array object is mutated and
/// the same array is the value of the expression. Swift arrays are VALUE
/// types, so a plain `[Any]` parameter would be a copy and the append would be
/// invisible to the caller. `inout` gives us the write-back that reference
/// semantics give JS for free.
///
/// The `Any` overload is the one the emitter normally uses: `fn` locals are
/// declared `var name: Any`. The `[Any]` overload exists so hand-written or
/// future concretely-typed call sites work too.
@discardableResult
func specPush(_ arr: inout Any, _ item: Any) -> [Any] {
    var list = specArr(arr)
    list.append(item)
    arr = list
    return list
}

@discardableResult
func specPush(_ arr: inout [Any], _ item: Any) -> [Any] {
    arr.append(item)
    return arr
}

/// The single read-modify-write rule for a value nested inside a container:
/// returns `container` with `key` set to `value`.
///
/// Every nested write goes through here — indexed assignment (`m[k] = v`,
/// emitted as `m = specSet(m, k, v)`) and `specPushInto` below. Swift
/// collections are value types, so "modify in place" is really "rebuild and
/// store back"; keeping that in one function is what stops the assignment path
/// and the push path from drifting apart.
func specSet(_ container: Any?, _ key: Any?, _ value: Any) -> Any {
    let base = _unwrapOptional(container)
    if var dict = base as? [String: Any] {
        dict[specPropertyKey(key)] = value
        return dict
    }
    if base is [Any] || base is [[String: Any]] {
        var arr = specArr(base)
        // A key that names no index (`xs[-1]`, `xs["x"]`) is dropped: JS
        // stores it as a property no list operation sees. `Int(specDouble(k))`
        // wrote "x" into slot 0.
        guard let idx = specListIndex(key) else { return arr }
        if idx < arr.count {
            arr[idx] = value
        } else {
            // JS grows the list; past one beyond the end it leaves holes,
            // which read as undefined. Pad with null, as Kotlin does (#1788).
            while arr.count < idx { arr.append(Optional<Any>.none as Any) }
            arr.append(value)
        }
        return arr
    }
    // Not a collection: nil, or a scalar. JS throws on null and silently drops
    // the write on a number/string. Starting a fresh dictionary covers the one
    // case that matters — a map-typed local that has no value yet.
    return [specPropertyKey(key): value]
}

/// `push(container[key], item)` — append to a list nested one level inside a
/// map or list held by an addressable local, and write the result back.
///
/// JS gets this for free: `buckets[key]` yields the array object itself, so
/// `.push` mutates the copy inside `buckets`. Swift hands back a value copy,
/// so without the write-back the append vanishes — the same silent no-op
/// `specPush` fixes for a plain local. Grouping helpers (bucket rows by key,
/// then read the buckets out) are the shape that needs this.
@discardableResult
func specPushInto(_ container: inout Any, _ key: Any, _ item: Any) -> [Any] {
    var list = specArr(specGet(container, key))
    list.append(item)
    container = specSet(container, key, list)
    return list
}

/// `push` on a value that has no address (a temporary, or a Swift `let`
/// binding such as a function parameter or a for-in loop variable). There is
/// nothing for the mutation to be observed through, so this returns the
/// appended copy. See the `push` case in ir-to-swift.ts for when it is chosen.
@discardableResult
func specPushCopy(_ arr: Any?, _ item: Any) -> [Any] {
    var list = specArr(arr)
    list.append(item)
    return list
}

/// Dynamic indexing: handles array index (Int / Double / numeric String)
/// and dictionary key (String). Returns nil if the lookup fails.
func specGet(_ obj: Any?, _ key: Any?) -> Any? {
    guard let unwrapped = _unwrapOptional(obj), let key = _unwrapOptional(key) else { return nil }
    // A server object, looked up in place. JSONSerialization hands back an
    // NSDictionary, and `as? [String: Any]` on one does not wrap it: it builds
    // a Swift Dictionary, bridging every key, on EVERY field read. A view body
    // reads a row's fields dozens of times, so Vector's Schedule Maintenance
    // rows spent 83% of their body here and a tap took ~110 ms to show its
    // check on a 48-item plane (#766). `type(of:) is AnyClass` keeps a Swift
    // dictionary (a value, built by Spec code) off this path: `as? NSDictionary`
    // would bridge it the other way.
    if type(of: unwrapped) is AnyClass, let nd = unwrapped as? NSDictionary {
        if let s = key as? String { return nd.object(forKey: s) }
        return nd.object(forKey: specPropertyKey(key))
    }
    // Dictionary lookup by String key. A number names its JS text: `m[1]` is
    // `m["1"]`; String(describing: 1.0) asked for "1.0" (#1788).
    if let dict = unwrapped as? [String: Any] {
        if let s = key as? String { return dict[s] }
        return dict[specPropertyKey(key)]
    }
    // `.length` is a PROPERTY in Spec, on lists and strings alike, and the fn
    // emitter lowers a property read on an untyped value to specGet — so
    // `b.length == 0` on a list that arrived through `bases || []` asked a
    // dictionary for a key and got nil. Vector's shop plan read every fleet as
    // empty on iOS that way (2026-10-06). JS semantics: count for an array or
    // a string, undefined for anything else.
    if let k = key as? String, k == "length" {
        if let a = unwrapped as? [Any] { return Double(a.count) }
        if let s = unwrapped as? String { return Double(s.utf16.count) }
        return nil
    }
    // A string reads one UTF-16 unit at an index, as JS: "abc"[1] is "b".
    if let s = unwrapped as? String {
        guard let i = specListIndex(key) else { return nil }
        let u = s.utf16
        guard i < u.count else { return nil }
        return String(decoding: [u[u.index(u.startIndex, offsetBy: i)]], as: UTF16.self)
    }
    // Array lookup by numeric index
    if let arr = unwrapped as? [Any] {
        if let i = specListIndex(key), i < arr.count { return arr[i] }
    }
    if let arr = unwrapped as? [[String: Any]] {
        if let i = specListIndex(key), i < arr.count { return arr[i] }
    }
    return nil
}

/// JS ToPropertyKey: a key's text, a number without its ".0" and null as
/// "null".
func specPropertyKey(_ key: Any?) -> String {
    if let s = key as? String { return s }
    return specJsString(key)
}

/// A key as JS reads it on a list: a whole, finite, non-negative number, or
/// that number's own text ("1", not "01" or "1.0"). Anything else names no
/// element, so the read is undefined. `Int(d)` TRAPPED on a NaN or infinite
/// index (Vector #1368: a tz offset string reached `* 1` and then a list) and
/// read `xs[1.5]` as `xs[1]`.
func specListIndex(_ key: Any) -> Int? {
    if let n = key as? NSNumber, CFGetTypeID(n) == CFBooleanGetTypeID() { return nil }
    if let i = key as? Int { return i >= 0 ? i : nil }
    if let d = key as? Double {
        guard d.isFinite, d >= 0, d == d.rounded(.towardZero), d < 9007199254740992 else { return nil }
        return Int(d)
    }
    if let s = key as? String, let i = Int(s), i >= 0, String(i) == s { return i }
    return nil
}

/// Substring extraction (0-based indices).
func specSlice(_ val: Any?, _ start: Any, _ end: Any? = nil) -> Any {
    // JS's relative index: a negative one counts back from the end, and
    // either end clamps into 0...count. An end that lands before the start is
    // an empty slice; `s[si..<ei]` TRAPPED on it, as slice(s, 1, -1) (Vector
    // #1639). specInt, never Int(d): NaN and infinity reach here too.
    func bound(_ v: Any?, _ count: Int) -> Int {
        let n = specInt(specNum(v))
        return n < 0 ? max(0, count + n) : min(n, count)
    }
    // Unwrap nested Optional<Any> wrappers first
    guard let v = _unwrapOptional(val) else { return "" }
    let e = _unwrapOptional(end)

    // By UTF-16 unit, as JS: slice("a😀b", 0, 3) is "a😀" (#1788).
    if let s = v as? String {
        let u = Array(s.utf16)
        let si = bound(start, u.count)
        let ei = max(si, e == nil ? u.count : bound(e, u.count))
        return String(decoding: u[si..<ei], as: UTF16.self)
    }
    // Use specArr so [[String: Any]] works too
    let a = specArr(v)
    let si = bound(start, a.count)
    let ei = max(si, e == nil ? a.count : bound(e, a.count))
    return Array(a[si..<ei])
}

/// The UTF-16 offset of `needle` in `s`, code unit for code unit (JS's
/// search: "é" never finds "e\u{301}"), or nil. An empty needle is at 0.
func specUTF16Find(_ s: String, _ needle: String) -> Int? {
    let h = Array(s.utf16), n = Array(needle.utf16)
    if n.isEmpty { return 0 }
    if n.count > h.count { return nil }
    outer: for i in 0...(h.count - n.count) {
        for j in 0..<n.count where h[i + j] != n[j] { continue outer }
        return i
    }
    return nil
}

/// `indexOf(v, needle)`: the UTF-16 index of the needle's text in a string,
/// or the index of the first STRICTLY equal element of a list (JS `===`).
/// -1 when absent. `indexOf(s, "")` is 0; the list form always said -1
/// (#1788).
func specIndexOf(_ haystack: Any?, _ needle: Any?) -> Double {
    let h = _unwrapOptional(haystack)
    if let s = h as? String { return Double(specUTF16Find(s, specJsString(needle)) ?? -1) }
    if let a = h as? [Any] { return Double(a.firstIndex { specStrictEq($0, needle) } ?? -1) }
    return -1.0
}

/// `includes(v, needle)`: a substring (an empty one is in every string), or
/// a SameValueZero element: JS's `includes`, under which the string "1" is
/// not in [1, 2, 3].
func specIncludes(_ haystack: Any?, _ needle: Any?) -> Bool {
    let h = _unwrapOptional(haystack)
    if let s = h as? String { return specUTF16Find(s, specJsString(needle)) != nil }
    if let a = h as? [Any] { return a.contains { specSameValueZero($0, needle) } }
    return false
}

/// `replace(s, find, with)`: the FIRST occurrence only, as JS's string
/// replace (`replacingOccurrences` replaced all), the replacement taking JS's
/// `$$`, `$&`, `` $` `` and `$'` (#1788).
func specReplace(_ s: Any?, _ find: Any?, _ with: Any?) -> String {
    let str = specString(s)
    guard let at = specUTF16Find(str, specJsString(find)) else { return str }
    let u = Array(str.utf16)
    let end = at + specJsString(find).utf16.count
    let repl = specSubstitute(specJsString(with), u, at, end, [])
    return String(decoding: u[0..<at], as: UTF16.self) + repl + String(decoding: u[end...], as: UTF16.self)
}

/// JS GetSubstitution over UTF-16 `str`: `$$`, `$&`, `` $` ``, `$'` and
/// `$1`..`$99` (a group that did not take part is ""; a `$n` naming no group
/// stays as written).
func specSubstitute(_ repl: String, _ str: [UInt16], _ start: Int, _ end: Int, _ groups: [String?]) -> String {
    guard repl.contains("$") else { return repl }
    let r = Array(repl.utf16)
    var out: [UInt16] = []
    func digit(_ c: UInt16) -> Int? { c >= 48 && c <= 57 ? Int(c) - 48 : nil }
    var i = 0
    while i < r.count {
        let c = r[i]
        if c != 36 || i + 1 >= r.count { out.append(c); i += 1; continue }
        let n = r[i + 1]
        switch n {
        case 36: out.append(36); i += 2
        case 38: out += str[start..<end]; i += 2
        case 96: out += str[0..<start]; i += 2
        case 39: out += str[end...]; i += 2
        default:
            if let one = digit(n) {
                let two = i + 2 < r.count ? digit(r[i + 2]).map { one * 10 + $0 } : nil
                if let t = two, t >= 1, t <= groups.count { out += Array((groups[t - 1] ?? "").utf16); i += 3 }
                else if one >= 1, one <= groups.count { out += Array((groups[one - 1] ?? "").utf16); i += 2 }
                else { out.append(c); i += 1 }
            } else { out.append(c); i += 1 }
        }
    }
    return String(decoding: out, as: UTF16.self)
}

/// `toLowerCase(s)` / `toUpperCase(s)`: JS's full, locale-independent case
/// mapping. Swift's plain `lowercased()` missed the final sigma ("ΣΑΣ" is
/// "σας"); Foundation's locale form applies it (#1788).
func specToLowerCase(_ s: Any?) -> String {
    return specString(s).lowercased(with: Locale(identifier: "en_US_POSIX"))
}

func specToUpperCase(_ s: Any?) -> String {
    return specString(s).uppercased(with: Locale(identifier: "en_US_POSIX"))
}

/// Left-pad a string.
// Returns String, not Any — the emitter types the call `string` and every
// rule downstream trusts that. It also coerces rather than force-casting:
// `val as! String` trapped on the Double that `specGet` hands back for a
// numeric field, which is the ordinary way a zero-padded minute arrives.
func specPadStart(_ val: Any?, _ targetLen: Any?, _ padChar: Any?) -> String {
    let s = specString(val)
    let len = specInt(specNum(targetLen))
    let pad = specString(padChar)
    if s.count >= len || pad.isEmpty { return s }
    let needed = len - s.count
    return String(String(repeating: pad, count: needed).prefix(needed)) + s
}

/// fillPattern(pattern, fields): replace each `{name}` (letters, digits,
/// underscore) with fields[name]. A field that is missing, nil or NSNull stays
/// written as `{name}`, matching the JS emission. Values render through
/// specString, so a number field reads `9`, not `9.0`.
func specFillPattern(_ pattern: Any?, _ fields: Any?) -> String {
    let p = specString(pattern)
    let map = specAsMap(fields)
    var out = ""
    var i = p.startIndex
    while i < p.endIndex {
        if p[i] == "{", let close = p[p.index(after: i)...].firstIndex(of: "}") {
            let name = String(p[p.index(after: i)..<close])
            if !name.isEmpty,
               name.allSatisfy({ ($0.isASCII && ($0.isLetter || $0.isNumber)) || $0 == "_" }),
               let value = _unwrapOptional(map[name]),
               !(value is NSNull) {
                out += specString(value)
                i = p.index(after: close)
                continue
            }
        }
        out.append(p[i])
        i = p.index(after: i)
    }
    return out
}

/// Character at index.
/// JS `s.split(sep)`. `components(separatedBy: "")` answers `[s]` for an
/// empty separator, where JS answers one item per character, so a fn walking
/// a string with `split('')` did nothing on iOS (Vector #1442). Characters
/// are grapheme clusters here and UTF-16 units in JS: they agree on text a
/// person types (a precomposed é is one of each), not on an emoji.
func specSplit(_ s: String, _ sep: String) -> [String] {
    if sep.isEmpty { return s.map { String($0) } }
    return s.components(separatedBy: sep)
}

func specCharAt(_ val: Any?, _ idx: Any?) -> String {
    let s = specString(val)
    let i = specInt(specNum(idx))
    guard i >= 0, i < s.count else { return "" }
    return String(s[s.index(s.startIndex, offsetBy: i)])
}

/// Runtime type check. `list` and `map` are first-class fn types, and JS
/// typeof cannot tell them (or null) apart from a plain object — so this
/// distinguishes all six kinds instead of mirroring JS typeof verbatim.
func specTypeOf(_ val: Any) -> String {
    if val is String { return "string" }
    if val is Bool { return "boolean" }
    if val is Double || val is Int { return "number" }
    if val is NSNull || val as AnyObject === NSNull() { return "null" }
    if val is [Any] { return "list" }
    if val is [String: Any] { return "map" }
    return "undefined"
}

/// True only for lists. `for … in` over a map or nil traps, so a defensive
/// fn guards every loop with this.
func specIsList(_ val: Any) -> Bool {
    if val is NSNull || val as AnyObject === NSNull() { return false }
    return val is [Any]
}

// MARK: - Object spread

/// Coerce a dynamic value to a map for `{ ...expr }`. A non-map (nil, NSNull,
/// number, string, list) contributes nothing, so a spread can never trap.
///
/// Named `specAsMap`, not `specMap` — `specMap` is already the list `map`
/// helper above, and a same-named one-argument overload reads like a typo.
func specAsMap(_ val: Any?) -> [String: Any] {
    guard let unwrapped = _unwrapOptional(val) else { return [:] }
    return (unwrapped as? [String: Any]) ?? [:]
}

/// Left-to-right merge for object literals containing a spread; later parts
/// win, matching JS object-spread semantics. Order of `parts` is the source
/// order of the literal's entries, so reordering it changes which value wins.
func specMergeMaps(_ parts: [[String: Any]]) -> [String: Any] {
    var out: [String: Any] = [:]
    for part in parts {
        for (k, v) in part { out[k] = v }
    }
    return out
}

// MARK: - SpecRow (Identifiable wrapper for Table)

/// Wraps a `[String: Any]` row for use with SwiftUI `Table`, which
/// requires `Identifiable` conformance.
struct SpecRow: Identifiable {
    let id: String
    let data: [String: Any]
    subscript(key: String) -> Any? { data[key] }

    /// Convert a dynamic array of rows into SpecRow instances.
    static func wrap(_ rows: Any?, idField: String = "id") -> [SpecRow] {
        return specArr(rows).enumerated().map { idx, item in
            if let dict = item as? [String: Any] {
                let rowId = specString(dict[idField] ?? idx)
                return SpecRow(id: rowId, data: dict)
            }
            return SpecRow(id: "\(idx)", data: [:])
        }
    }
}
private func specBuildRegex(_ pattern: String, _ flags: String) -> NSRegularExpression? {
  var opts: NSRegularExpression.Options = []
  if flags.contains("i") { opts.insert(.caseInsensitive) }
  return try? NSRegularExpression(pattern: specTranslateJsRegex(pattern), options: opts)
}

private let specRegexWS = "\\t\\n\\x{0B}\\f\\r\\x{20}\\x{A0}\\x{1680}\\x{2000}-\\x{200A}\\x{2028}\\x{2029}\\x{202F}\\x{205F}\\x{3000}\\x{FEFF}"
private let specRegexWord = "[A-Za-z0-9_]"

/// An ECMAScript pattern (the cross-platform subset) as an ICU one, the same
/// translation Kotlin's translateJsRegex makes. ICU reads several constructs
/// differently: \d took ٣ and \w took é (Unicode classes), \b followed them,
/// `$` matched before a final newline and `.` refused U+0085 (#1788). Each
/// class is spelled out, so the pattern means what it means on the web.
func specTranslateJsRegex(_ src: String) -> String {
  let c = Array(src)
  var out = ""
  var inClass = false
  var i = 0
  func quantifierAt(_ at: Int) -> String? {
    // {n} {n,} {n,m}
    var j = at + 1, sawDigit = false
    while j < c.count, c[j].isASCII, c[j].isNumber { j += 1; sawDigit = true }
    guard sawDigit, j < c.count else { return nil }
    if c[j] == "," {
      j += 1
      while j < c.count, c[j].isASCII, c[j].isNumber { j += 1 }
    }
    guard j < c.count, c[j] == "}" else { return nil }
    return String(c[at...j])
  }
  while i < c.count {
    let ch = c[i]
    if ch == "\\", i + 1 < c.count {
      out += specRegexEscape(c, i + 1, inClass)
      i += 2
      continue
    }
    if inClass {
      switch ch {
      case "]": out += "]"; inClass = false
      case "[": out += "\\["
      case "&": out += "\\&"
      default: out.append(ch)
      }
      i += 1
      continue
    }
    switch ch {
    case "[":
      if i + 1 < c.count, c[i + 1] == "]" { out += "(?!)"; i += 2; continue }
      if i + 2 < c.count, c[i + 1] == "^", c[i + 2] == "]" { out += "[\\x{0}-\\x{10FFFF}]"; i += 3; continue }
      if i + 1 < c.count, c[i + 1] == "^" { out += "[^"; i += 2; inClass = true; continue }
      out += "["; inClass = true
    case "$": out += "\\z"
    case ".": out += "[^\\n\\r\\x{2028}\\x{2029}]"
    case "{":
      if let q = quantifierAt(i) { out += q; i += q.count; continue }
      out += "\\{"
    case "}": out += "\\}"
    case "]": out += "\\]"
    default: out.append(ch)
    }
    i += 1
  }
  return out
}

/// The translation of the escape whose letter is at c[at].
private func specRegexEscape(_ c: [Character], _ at: Int, _ inClass: Bool) -> String {
  let n = c[at]
  func hexFollows(_ count: Int) -> Bool {
    guard at + count < c.count else { return false }
    return (1...count).allSatisfy { c[at + $0].isHexDigit }
  }
  let boundary = "(?:(?<=\(specRegexWord))(?!\(specRegexWord))|(?<!\(specRegexWord))(?=\(specRegexWord)))"
  let notBoundary = "(?:(?<=\(specRegexWord))(?=\(specRegexWord))|(?<!\(specRegexWord))(?!\(specRegexWord)))"
  switch n {
  case "d": return inClass ? "0-9" : "[0-9]"
  case "D": return "[^0-9]"
  case "w": return inClass ? "A-Za-z0-9_" : specRegexWord
  case "W": return "[^A-Za-z0-9_]"
  case "s": return inClass ? specRegexWS : "[\(specRegexWS)]"
  case "S": return "[^\(specRegexWS)]"
  case "b": return inClass ? "\\x{08}" : boundary
  case "B": return inClass ? "B" : notBoundary
  case "v": return "\\x{0B}"
  case "0": return "\\x{0}"
  case "f", "n", "r", "t": return "\\" + String(n)
  case "c": return at + 1 < c.count && c[at + 1].isLetter ? "\\c" : "\\\\c"
  case "x": return hexFollows(2) ? "\\x" : "x"
  case "u": return hexFollows(4) ? "\\u" : "u"
  case "1"..."7": return "\\x{\(n)}"   // only inside a class (the validator refuses backreferences): legacy octal
  default: return n.isLetter || n.isNumber ? String(n) : "\\" + String(n)
  }
}

public func regexTest(_ s: Any?, _ pattern: String, _ flags: String = "") -> Bool {
  let str = specString(s)
  guard let re = specBuildRegex(pattern, flags) else { return false }
  let range = NSRange(str.startIndex..<str.endIndex, in: str)
  return re.firstMatch(in: str, options: [], range: range) != nil
}

/// First match as [full, group1, ...] or nil — mirrors ECMA String.match without 'g'.
public func regexMatch(_ s: Any?, _ pattern: String, _ flags: String = "") -> [Any?]? {
  let str = specString(s)
  guard let re = specBuildRegex(pattern, flags) else { return nil }
  let range = NSRange(str.startIndex..<str.endIndex, in: str)
  guard let m = re.firstMatch(in: str, options: [], range: range) else { return nil }
  var out: [Any?] = []
  for i in 0..<m.numberOfRanges {
    let r = m.range(at: i)
    if r.location == NSNotFound { out.append(nil) }
    else if let rr = Range(r, in: str) { out.append(String(str[rr])) }
    else { out.append(nil) }
  }
  return out
}

/// Replaces ALL occurrences. Template uses $1..$9 (validated portable subset).
public func regexReplace(_ s: Any?, _ pattern: String, _ repl: Any?, _ flags: String = "") -> String {
  let str = specString(s)
  guard let re = specBuildRegex(pattern, flags) else { return str }
  let range = NSRange(str.startIndex..<str.endIndex, in: str)
  // JS's replacement patterns ($&, $$, $`, $'), not ICU's template, which
  // also eats a backslash.
  let u = Array(str.utf16)
  let replacement = specJsString(repl)
  var out = ""
  var last = 0
  for m in re.matches(in: str, options: [], range: range) {
    let groups: [String?] = (1..<max(1, m.numberOfRanges)).map { g in
      let r = m.range(at: g)
      return r.location == NSNotFound ? nil : String(decoding: u[r.location..<(r.location + r.length)], as: UTF16.self)
    }
    out += String(decoding: u[last..<m.range.location], as: UTF16.self)
    out += specSubstitute(replacement, u, m.range.location, m.range.location + m.range.length, groups)
    last = m.range.location + m.range.length
  }
  return out + String(decoding: u[last...], as: UTF16.self)
}

public func regexSplit(_ s: Any?, _ pattern: String) -> [Any?] {
  let str = specString(s)
  guard let re = specBuildRegex(pattern, "") else { return [str] }
  let range = NSRange(str.startIndex..<str.endIndex, in: str)
  var parts: [Any?] = []
  var last = str.startIndex
  re.enumerateMatches(in: str, options: [], range: range) { m, _, _ in
    guard let m = m, let r = Range(m.range, in: str) else { return }
    parts.append(String(str[last..<r.lowerBound]))
    last = r.upperBound
  }
  parts.append(String(str[last...]))
  return parts
}

// MARK: - Currency stdlib (pinned en_US locale — mirrors the JS emission's
// pinned 'en-US' Intl.NumberFormat; unknown codes fall back to "CODE 12.34")

// `code` is Any?, not String: a fn passes it through from an untyped
// parameter (`fn moneyDisplayCents(cents: any, code: any)`), and the emitted
// call handed an Any to a String parameter — "cannot convert value of type
// 'Any' to expected argument type 'String'" (money-display.spec, the flight
// school app's iOS build, 2026-10-15). A literal "USD" still reads the same.
public func formatCurrency(_ cents: Any?, _ code: Any?, _ decimals: Any? = nil) -> String {
  // specNum, not specDouble. The JS is `cents * 1` followed by an
  // isFinite check, so unparseable text is NaN and the answer is "".
  // specDouble answers 0 for the same input, which rendered "$0.00" — a
  // price, for a field the user had typed letters into.
  let n = specNum(cents)
  if n.isNaN || n.isInfinite { return "" }
  let d = specIsNil(decimals) ? 2 : specInt(specNum(decimals))
  // A code that is not three letters makes Intl throw, and the JS emission
  // catches it as "CODE 12.34", null as "null". NumberFormatter formatted
  // "US" and null as dollars (#1788).
  let codeText = specJsString(code)
  let letters = codeText.unicodeScalars.filter { $0.isASCII && CharacterSet.letters.contains($0) }.count
  if codeText.unicodeScalars.count != 3 || letters != 3 || d < 0 || d > 100 {
    return codeText + " " + specToFixed(n / 100.0, d)
  }
  let fmt = NumberFormatter()
  fmt.numberStyle = .currency
  fmt.currencyCode = specString(code)
  fmt.locale = Locale(identifier: "en_US")
  fmt.minimumFractionDigits = d
  fmt.maximumFractionDigits = d
  // Intl rounds half AWAY FROM ZERO ("halfExpand"); NumberFormatter defaults
  // to half-to-EVEN, so a half-cent went the other way — 0.5 cents formatted
  // as "$0.00" on iOS and "$0.01" on the web. Foundation's .halfUp is the
  // away-from-zero rule, and it matches Intl on negatives and on the
  // float-representation traps (1.005, 2.675) too.
  fmt.roundingMode = .halfUp
  return fmt.string(from: NSNumber(value: n / 100.0)) ?? codeText + " " + specToFixed(n / 100.0, d)
}

// MARK: - Registry components provided as views
//
// The registry's Autocomplete, MultiSelect, FormErrorSummary, Spinner,
// SkeletonRow and SkeletonCard are not emitted from their web-shaped bodies on
// iOS (SWIFT_REGISTRY_LOWERED in the emitter); these are their views, with
// every registry prop accepted as `Any?` so a call site passing any subset of
// them compiles. MultiSelect is a REAL menu; Autocomplete opens a searchable
// sheet (SpecSearchSelect, Vector #3919), the phone's shape for the web's
// text field over a suggestion panel. Both dispatch the same `change` +
// `commit` the web does. Born in Vector's
// maintenance app as hand-written stand-ins (2026-10-06); moved here so every
// app gets them (2026-10-13).

private func specOptionLabel(_ opt: Any) -> String {
    let l = specString(specGet(opt, "label") ?? "")
    return l.isEmpty ? specString(specGet(opt, "value") ?? "") : l
}

extension View {
    /// A registry `testId` as the accessibility identifier (Vector I-7025).
    /// Put it on the one control, never on a stack, where SwiftUI hands it to
    /// every child. Empty sets none.
    @ViewBuilder func specTestId(_ id: String) -> some View {
        if id.isEmpty { self } else { self.accessibilityIdentifier(id) }
    }
}

struct AutocompleteView: View {
    // One var per registry Autocomplete prop, in alphabetical order (the
    // emitted call names its arguments in that order). A prop missing here
    // fails the call site as "unable to type-check this expression in
    // reasonable time", not as a missing argument (Vector I-7013: emptyText).
    // emptyText is the sheet's no-match line; clearable (nil reads as true,
    // the registry default) offers Clear; testId names the one control
    // (Vector I-7025). touch (autocomplete 0.14.0) forces the web's phone
    // layout; a phone always draws that, so it is accepted and unread.
    var ariaLabel: Any? = nil
    var clearable: Any? = nil
    var disabled: Any? = nil
    var emptyText: Any? = nil
    var error: Any? = nil
    var errorMessage: Any? = nil
    var freeText: Any? = nil
    var highlight: Any? = nil
    var openOnFocus: Any? = nil
    var options: Any? = nil
    var placeholder: Any? = nil
    var testId: Any? = nil
    var touch: Any? = nil
    var value: Any? = nil
    var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
    @Environment(\.specLiveSets) private var specLiveSets
    @State private var typed = ""
    // The text the host last wrote into `typed` (onAppear, or a later
    // `value`), so the onChange(of: typed) that write triggers sends no
    // `change`: the web field sends one only for the person's input.
    @State private var fromHost: String? = nil
    private var current: String { specString(value ?? "") }
    private var currentLabel: String {
        specArr(options).first { specString(specGet($0, "value") ?? "") == current }.map(specOptionLabel) ?? current
    }
    // Clear is offered as the web's pill is: clearable (unset = true), the
    // field enabled, and something held (strict: a value one option has).
    private var canClear: Bool { (clearable == nil || specTruthy(clearable)) && !specTruthy(disabled) }
    private var hasSelection: Bool {
        specArr(options).contains { specString(specGet($0, "value") ?? "") == current }
    }
    private var testIdent: String { specString(testId ?? "") }
    private func follow(_ v: String) {
        guard v != typed else { return }
        fromHost = v
        typed = v
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if specTruthy(freeText) {
                HStack(spacing: 6) {
                    TextField(specString(placeholder ?? ""), text: $typed)
                        .textFieldStyle(.roundedBorder)
                        .disabled(specTruthy(disabled))
                        .onAppear { follow(current) }
                        // A value the host sets or clears after the field
                        // appeared (a reset, a prefill) is shown, as the web
                        // field shows `value` (Vector I-7149). The guard skips
                        // the host echoing the person's own typing back.
                        .onChange(of: current) { _, v in if v != typed { follow(v) } }
                        .onChange(of: typed) { _, v in
                            if v == fromHost { fromHost = nil; return }
                            fromHost = nil
                            onDispatch?("change", [v])
                        }
                        .onSubmit { onDispatch?("commit", [typed]) }
                        .specTestId(testIdent)
                    // Emptying the field sends `change` "" (onChange above)
                    // and no commit, as the web's clearSelection.
                    if canClear && !typed.isEmpty {
                        Button { typed = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Clear")
                    }
                }
            } else {
                // A searchable sheet, not a Menu (Vector #3919). The Menu with
                // a Button per option never opened inside the Mx report
                // sheet: a tap reached it (XCUITest found it hittable) and
                // nothing showed, so no aircraft could be picked and no
                // squawk filed. The sheet is also the web's shape: type a
                // tail, pick it from the filtered list. It is the searchable
                // Select's sheet (SpecSearchSelect), so a pick writes the
                // binding, which dispatches the web's `change` + `commit`.
                SpecSearchSelect(
                    title: specString(ariaLabel ?? placeholder ?? ""),
                    options: options,
                    selection: Binding(get: { current }, set: { v in
                        // Clear picks "": a change and no commit, as the
                        // web's clearSelection. A real pick commits too.
                        if v.isEmpty { onDispatch?("change", [v]); return }
                        onDispatch?("change", [v])
                        onDispatch?("commit", [v])
                    }),
                    showClear: canClear && hasSelection,
                    emptyText: emptyText
                ) {
                    HStack {
                        Text(verbatim: currentLabel.isEmpty ? specString(placeholder ?? "") : currentLabel)
                            .foregroundStyle(currentLabel.isEmpty ? .secondary : .primary)
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down").foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    // A Spacer and a stroke draw nothing, so without this the
                    // only tap target was the words and the chevron.
                    .contentShape(Rectangle())
                    .background(RoundedRectangle(cornerRadius: 8).stroke(specTruthy(error) ? Color.red : Color.gray.opacity(0.4)))
                }
                .disabled(specTruthy(disabled))
                .accessibilityLabel(specString(ariaLabel ?? ""))
                .specTestId(testIdent)
            }
            if specTruthy(error), !specString(errorMessage ?? "").isEmpty {
                Text(specString(errorMessage ?? "")).font(.footnote).foregroundStyle(.red)
                    .specLiveRegion([specString(errorMessage ?? "")], assertive: true,
                                    sets: specLiveCount(specLiveSets, ["Autocomplete.error", "Autocomplete.errorMessage"]))
            }
        }
    }
}

struct MultiSelectView: View {
    var ariaLabel: Any? = nil
    var disabled: Any? = nil
    var display: Any? = nil
    var label: Any? = nil
    var maxChips: Any? = nil
    var mode: Any? = nil
    var options: Any? = nil
    var placeholder: Any? = nil
    var searchable: Any? = nil
    var showCheckbox: Any? = nil
    /// "md" | "sm" (registry 0.10.0, Vector I-5651): "sm" stands as tall as a
    /// "sm" Select beside it. Without the parameter every call passing it
    /// failed to compile (charter's binder record field, Vector #5482).
    var size: Any? = nil
    /// Replaces the joined labels when the caller passes one (registry 0.8.0).
    var summary: Any? = nil
    var values: Any? = nil
    var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
    private var selected: [String] { specArr(values).map { specString($0) } }
    private var summaryText: String {
        let labels = specArr(options).filter { selected.contains(specString(specGet($0, "value") ?? "")) }.map(specOptionLabel)
        if labels.isEmpty { return specString(placeholder ?? "") }
        let given = specString(summary ?? "")
        return given.isEmpty ? labels.joined(separator: ", ") : given
    }
    private var small: Bool { specString(size ?? "") == "sm" }
    var body: some View {
        Menu {
            ForEach(Array(specArr(options).enumerated()), id: \.offset) { _, opt in
                let v = specString(specGet(opt, "value") ?? "")
                Button {
                    var next = selected
                    if let i = next.firstIndex(of: v) { next.remove(at: i) } else { next.append(v) }
                    onDispatch?("change", [next as [Any]])
                } label: {
                    Label(specOptionLabel(opt), systemImage: selected.contains(v) ? "checkmark" : "")
                }
            }
        } label: {
            HStack {
                Text(summaryText).foregroundStyle(selected.isEmpty ? .secondary : .primary)
                Spacer()
                Image(systemName: "chevron.up.chevron.down").foregroundStyle(.secondary)
            }
            .padding(.horizontal, small ? 4 : 12)
            .padding(.vertical, small ? 0 : 10)
            .frame(minHeight: small ? 30 : nil)
            .contentShape(Rectangle())   // the whole field is the tap target (Vector #3919)
            .background(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.4)))
        }
        .disabled(specTruthy(disabled))
    }
}

// MARK: - EditableGrid (Vector #2869)
//
// EditableGrid's web body `extends DataGrid` and inherits its row windowing,
// column drag and block cache (11 @externs with no Swift twin), so on iOS the
// body is not emitted (SWIFT_REGISTRY_LOWERED) and a mount site calls this
// view: a header row and one row of editable cells per item. A cell commits
// when it loses focus (or on Return), and a changed value dispatches the same
// events the web does: `cellEdit(rowId, colKey, value, original)`, then
// `cellSave(rowId, colKey, value)` under saveMode "auto", and
// `rowSave(rowId, changes)` under "row-blur" when focus moves to another row.
// Not ported: keyboard navigation, undo/redo, paste, fill-down (no hardware
// keyboard shape on a phone) and `activation` (a tap on a cell edits it).

// BEGIN SpecEditableGridEdits: Foundation only. swift-editable-grid-run.test.ts
// compiles this block for the Mac and runs it.
/// The grid's edits, keyed "rowId::colKey" as the web keys them. A value is
/// kept only while it differs from the row's own.
struct SpecEditableGridEdits {
    var values: [String: String] = [:]
    var invalid: Set<String> = []
    var lastRow: String? = nil

    static func cellKey(_ rowId: String, _ colKey: String) -> String { rowId + "::" + colKey }

    /// A cell field's accessible name, by its 1-based position as the web's
    /// egCellName words it (spec#462). English only, like the grid's "No rows".
    static func cellName(row: Int, column: Int) -> String { "Row \(row), column \(column)" }

    /// A column that holds numbers, as the web's egIsNumeric.
    static func isNumeric(_ kind: String) -> Bool { kind == "number" || kind == "currency" }

    /// What a cell takes from typed text, as the web's egParseCell: the text
    /// itself, or for a number column the number's plain digits ("" when
    /// emptied). nil is a refusal: the text is not a number. A comma counts as
    /// the decimal point where the keypad types one ([separator]).
    static func accept(_ text: String, kind: String, symbol: String = "$", decimals: Int = 2, separator: String = ".") -> String? {
        guard isNumeric(kind) else { return text }
        var s = text.trimmingCharacters(in: .whitespaces)
        if separator == "," && !s.contains(".") { s = s.replacingOccurrences(of: ",", with: ".") }
        if kind == "currency" {
            s = s.replacingOccurrences(of: ",", with: "").replacingOccurrences(of: symbol, with: "").trimmingCharacters(in: .whitespaces)
        }
        if s.isEmpty { return "" }
        guard s.range(of: "^[+-]?([0-9]+[.]?[0-9]*|[.][0-9]+)([eE][+-]?[0-9]+)?$", options: .regularExpression) != nil,
              var n = Double(s), n.isFinite else { return nil }
        if kind == "currency" { n = Double(String(format: "%.\(decimals)f", n)) ?? n }
        return n == n.rounded() && abs(n) < 1e15 ? String(Int64(n)) : String(n)
    }

    /// An accepted value as the events carry it: a number column's Double, or
    /// NSNull when emptied; any other column's text.
    static func emitted(_ value: String, kind: String) -> Any {
        guard isNumeric(kind) else { return value }
        return Double(value).map { $0 as Any } ?? NSNull()
    }

    /// The closed cell's text (`$5.02` in a currency column), or with
    /// [symbol] nil the text its open field starts from.
    static func amount(_ value: String, kind: String, symbol: String?, decimals: Int) -> String {
        guard kind == "currency", let n = Double(value) else { return value }
        guard let symbol else { return String(format: "%.\(decimals)f", n) }
        return (n < 0 ? "-" : "") + symbol + String(format: "%.\(decimals)f", abs(n))
    }

    /// What the cell shows: the edit, else the row's own value.
    func shown(_ rowId: String, _ colKey: String, original: String) -> String {
        values[Self.cellKey(rowId, colKey)] ?? original
    }

    func isDirty(_ rowId: String, _ colKey: String) -> Bool { values[Self.cellKey(rowId, colKey)] != nil }

    func isInvalid(_ rowId: String, _ colKey: String) -> Bool { invalid.contains(Self.cellKey(rowId, colKey)) }

    /// A cell's value leaving the cell. True when it differs from what the
    /// cell showed, which is when the grid emits cellEdit; committing the
    /// same value again (Return, then the focus leaving) is false.
    mutating func commit(rowId: String, colKey: String, original: String, value: String, required: Bool) -> Bool {
        let ck = Self.cellKey(rowId, colKey)
        if (values[ck] ?? original) == value { return false }
        if value == original { values[ck] = nil } else { values[ck] = value }
        if required && value.isEmpty { invalid.insert(ck) } else { invalid.remove(ck) }
        return true
    }

    /// Focus entering a row. When it left another row that has edits, that
    /// row's id and its changes ([{key, value}], as the web's getRowChanges).
    mutating func enterRow(_ rowId: String) -> (rowId: String, changes: [[String: String]])? {
        let prev = lastRow
        lastRow = rowId
        guard let prev, prev != rowId else { return nil }
        let changes = values.keys.filter { $0.hasPrefix(prev + "::") }.sorted().map { ["key": $0, "value": values[$0] ?? ""] }
        return changes.isEmpty ? nil : (prev, changes)
    }

    /// The next sort, as the web's toggleSortState: none → asc → desc → none.
    static func toggleSort(_ state: [[String: String]], _ colKey: String) -> [[String: String]] {
        guard let existing = state.first(where: { $0["key"] == colKey }) else { return [["key": colKey, "direction": "asc"]] }
        if existing["direction"] == "asc" {
            return state.map { $0["key"] == colKey ? ["key": colKey, "direction": "desc"] : $0 }
        }
        return state.filter { $0["key"] != colKey }
    }

    /// A column width as points, by egCssLength's rule: digits alone, or
    /// "Npx", are points; "Nrem"/"Nem" are N×16; anything else is unsized.
    static func length(_ raw: String) -> Double? {
        let s = raw.trimmingCharacters(in: .whitespaces)
        for (unit, scale) in [("px", 1.0), ("rem", 16.0), ("em", 16.0)] where s.hasSuffix(unit) {
            return Double(s.dropLast(unit.count)).map { $0 * scale }
        }
        return Double(s)
    }

    /// A column's frame, as egSizedColumn sizes it: a `width` pins the column
    /// (min = max), otherwise `minWidth` (default 100) is a floor and it grows.
    static func columnWidths(width: String?, minWidth: String?) -> (min: Double, max: Double?) {
        if let w = width.flatMap(length) { return (w, w) }
        return (minWidth.flatMap(length) ?? 100, nil)
    }
}
// END SpecEditableGridEdits

// UIKit system colors and keyboards: iOS only. The macOS probes that compile
// this file as plain Swift (fn-parity host stubs, the Slider probe) skip it.
#if canImport(UIKit)
struct EditableGridView: View {
    var activation: Any? = nil
    var background: Any? = nil
    var blockSize: Any? = nil
    var bordered: Any? = nil
    var cellPadding: Any? = nil
    var collapsedGroups: Any? = nil
    var columnOrder: Any? = nil
    var columnRules: Any? = nil
    var columns: Any? = nil
    var configurableColumns: Any? = nil
    var controlSize: Any? = nil
    var dataVersion: Any? = nil
    var defaultExpanded: Any? = nil
    var defaultOpen: Any? = nil
    var emptyText: Any? = nil
    var excludedKeys: Any? = nil
    var expandable: Any? = nil
    var expandColumn: Any? = nil
    var expandTrigger: Any? = nil
    var externalFilter: Any? = nil
    var externalSort: Any? = nil
    var groupBackground: Any? = nil
    var groupBy: Any? = nil
    var groupCounts: Any? = nil
    var groupRules: Any? = nil
    var hasMore: Any? = nil
    var headerPadding: Any? = nil
    var height: Any? = nil
    var hiddenColumns: Any? = nil
    var hoverBackground: Any? = nil
    var loading: Any? = nil
    var overscan: Any? = nil
    var pinBackground: Any? = nil
    var pinFirst: Any? = nil
    var reorderableColumns: Any? = nil
    var rowCount: Any? = nil
    var rowHeight: Any? = nil
    var rowIdField: Any? = nil
    var rowKeyField: Any? = nil
    var rows: Any? = nil
    var rowsClickable: Any? = nil
    var rowTestId: Any? = nil
    var saveMode: Any? = nil
    var selectAllMatching: Any? = nil
    var selected: Any? = nil
    var selectedBackground: Any? = nil
    var selection: Any? = nil
    var skeletonVariant: Any? = nil
    var sort: Any? = nil
    var source: Any? = nil
    var stickyHeader: Any? = nil
    var stripeBackground: Any? = nil
    var striped: Any? = nil
    var undoDepth: Any? = nil
    var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
    @State private var edits = SpecEditableGridEdits()
    @State private var sortState: [[String: String]]? = nil

    private var idField: String {
        let s = specString(rowIdField ?? "")
        return s.isEmpty ? "id" : s
    }
    private var mode: String {
        let s = specString(saveMode ?? "")
        return s.isEmpty ? "batch" : s
    }
    /// DataGrid's visibleColumns: not `visible: false`, not in hiddenColumns.
    private var visibleColumns: [Any] {
        let hidden = Set(specArr(hiddenColumns).map { specString($0) })
        return specArr(columns).filter { c in
            !(specGet(c, "visible") as? Bool == false) && !hidden.contains(specString(specGet(c, "key") ?? ""))
        }
    }
    private var currentSort: [[String: String]] {
        sortState ?? specArr(sort).map { ["key": specString(specGet($0, "key") ?? ""), "direction": specString(specGet($0, "direction") ?? "")] }
    }

    private static func heading(_ col: Any) -> String {
        for k in ["header", "label", "key"] {
            if let v = specGet(col, k), !(v is NSNull) { return specString(v) }
        }
        return ""
    }
    private static func optString(_ v: Any?) -> String? {
        guard let v, !(v is NSNull) else { return nil }
        return specString(v)
    }
    private static func widths(_ col: Any) -> (min: CGFloat, max: CGFloat) {
        let w = SpecEditableGridEdits.columnWidths(width: optString(specGet(col, "width")), minWidth: optString(specGet(col, "minWidth")))
        return (CGFloat(w.min), w.max.map { CGFloat($0) } ?? .infinity)
    }

    /// A left row's changes with each number column's value as a number.
    private func changes(_ list: [[String: String]]) -> [[String: Any]] {
        list.map { change in
            let key = change["key"] ?? ""
            let col = specArr(columns).first { key.hasSuffix("::" + specString(specGet($0, "key") ?? "")) }
            let kind = col.map { specString(specGet($0, "type") ?? "") } ?? ""
            return ["key": key, "value": SpecEditableGridEdits.emitted(change["value"] ?? "", kind: kind)]
        }
    }

    private func headerCell(_ col: Any) -> some View {
        let key = specString(specGet(col, "key") ?? "")
        let w = Self.widths(col)
        let dir = currentSort.first { $0["key"] == key }?["direction"]
        return HStack(spacing: 4) {
            Text(verbatim: Self.heading(col)).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            if let dir { Text(verbatim: dir == "asc" ? "\u{2191}" : "\u{2193}").font(.caption).foregroundStyle(Color.accentColor) }
        }
        .padding(.vertical, 8).padding(.horizontal, 8)
        .frame(minWidth: w.min, maxWidth: w.max, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture {
            guard specTruthy(specGet(col, "sortable")) else { return }
            let next = SpecEditableGridEdits.toggleSort(currentSort, key)
            sortState = next
            onDispatch?("sort", [next as [Any]])
        }
        .accessibilityAddTraits(.isHeader)
    }

    private func bodyCell(_ row: Any, rowIndex: Int, colIndex: Int, col: Any) -> some View {
        let rowRaw: Any = specGet(row, idField).flatMap { $0 is NSNull ? nil : $0 } ?? Double(rowIndex)
        let rowId = specString(rowRaw)
        let colKey = specString(specGet(col, "key") ?? "")
        let originalRaw = specGet(row, colKey)
        let kind = specString(specGet(col, "type") ?? "")
        let symbol = Self.optString(specGet(col, "currencySymbol")) ?? "$"
        let decimals = Self.optString(specGet(col, "decimals")).flatMap { Double($0) }.map { Int($0) } ?? 2
        let ownText = Self.optString(originalRaw) ?? ""
        // A number column compares as numbers: a row's "5.10" left alone is no edit.
        let original = SpecEditableGridEdits.accept(ownText, kind: kind, symbol: symbol, decimals: decimals) ?? ownText
        let value = edits.shown(rowId, colKey, original: original)
        let w = Self.widths(col)
        return SpecEditableGridCell(
            shown: SpecEditableGridEdits.amount(value, kind: kind, symbol: symbol, decimals: decimals),
            editText: SpecEditableGridEdits.amount(value, kind: kind, symbol: nil, decimals: decimals),
            label: SpecEditableGridEdits.cellName(row: rowIndex + 1, column: colIndex + 1),
            placeholder: Self.heading(col),
            kind: kind,
            options: specArr(specGet(col, "options")),
            editable: !(specGet(col, "editable") as? Bool == false),
            dirty: edits.isDirty(rowId, colKey),
            invalid: edits.isInvalid(rowId, colKey),
            onFocus: {
                if let left = edits.enterRow(rowId), mode == "row-blur" {
                    onDispatch?("rowSave", [left.rowId, changes(left.changes) as [Any]])
                }
            },
            onCommit: { typed in
                // Not a number in a number column: refused, the cell keeps its value.
                guard let value = SpecEditableGridEdits.accept(typed, kind: kind, symbol: symbol, decimals: decimals, separator: Locale.current.decimalSeparator ?? ".") else { return }
                let out = SpecEditableGridEdits.emitted(value, kind: kind)
                let required = specTruthy(specGet(col, "required"))
                guard edits.commit(rowId: rowId, colKey: colKey, original: original, value: value, required: required) else { return }
                onDispatch?("cellEdit", [rowRaw, colKey, out, originalRaw ?? NSNull()])
                if mode == "auto" { onDispatch?("cellSave", [rowRaw, colKey, out]) }
            }
        )
        .frame(minWidth: w.min, maxWidth: w.max, alignment: .leading)
    }

    /// Columns that fit the width share it (a flexible column grows past its
    /// floor, as on the web); wider than the screen, the grid scrolls sideways
    /// at its floors. In a horizontal ScrollView alone every flexible column
    /// sat at its floor and the grid stopped short of the edge.
    private var grid: some View {
        ViewThatFits(in: .horizontal) {
            table
            ScrollView(.horizontal, showsIndicators: true) { table }
        }
    }

    private var table: some View {
        let cols = visibleColumns
        let items = specArr(rows)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                ForEach(Array(cols.enumerated()), id: \.offset) { _, col in headerCell(col) }
            }
            .background(Color(.tertiarySystemGroupedBackground))
            Divider()
            ForEach(Array(items.enumerated()), id: \.offset) { i, row in
                HStack(spacing: 0) {
                    ForEach(Array(cols.enumerated()), id: \.offset) { c, col in bodyCell(row, rowIndex: i, colIndex: c, col: col) }
                }
                .background(specTruthy(striped) && i % 2 == 1 ? Color(.secondarySystemBackground) : Color.clear)
                Divider()
            }
            if items.isEmpty {
                let empty = specString(emptyText ?? "")
                Text(verbatim: empty.isEmpty ? "No rows" : empty)
                    .foregroundStyle(.tertiary)
                    .padding(24)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    var body: some View {
        Group {
            if let h = SpecEditableGridEdits.length(specString(height ?? "")) {
                ScrollView(.vertical) { grid }.frame(height: CGFloat(h))
            } else {
                grid
            }
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(.separator).opacity(0.3)))
    }
}

/// One editable cell. It holds its own text while focused and commits when
/// the focus leaves (or on Return); a select column picks from a menu.
private struct SpecEditableGridCell: View {
    let shown: String
    /// What the open field starts from: an amount without its symbol.
    let editText: String
    /// VoiceOver's name for the field or menu: the cell's position.
    let label: String
    /// The empty text field's hint: the column heading.
    let placeholder: String
    let kind: String
    let options: [Any]
    let editable: Bool
    let dirty: Bool
    let invalid: Bool
    let onFocus: () -> Void
    let onCommit: (String) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool
    private var numeric: Bool { SpecEditableGridEdits.isNumeric(kind) }

    private var shownLabel: String {
        options.first { specString(specGet($0, "value") ?? "") == shown }.map(specOptionLabel) ?? shown
    }

    var body: some View {
        Group {
            if !editable {
                Text(verbatim: shown)
            } else if kind == "select" {
                Menu {
                    ForEach(Array(options.enumerated()), id: \.offset) { _, opt in
                        Button(specOptionLabel(opt)) {
                            onFocus()
                            onCommit(specString(specGet(opt, "value") ?? ""))
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(verbatim: shownLabel).foregroundStyle(.primary)
                        Image(systemName: "chevron.up.chevron.down").font(.caption2).foregroundStyle(.secondary)
                    }
                }
                .accessibilityLabel(label)
            } else {
                TextField(placeholder, text: $text)
                    .keyboardType(numeric ? .decimalPad : .default)
                    .focused($focused)
                    .onSubmit { onCommit(text) }
                    .onChange(of: focused) { _, isFocused in
                        if isFocused {
                            onFocus()
                            if numeric { text = editText }
                        } else {
                            onCommit(text)
                            // Refused or unchanged, `shown` does not move, so put its text back.
                            if numeric { text = shown }
                        }
                    }
                    .accessibilityLabel(label)
            }
        }
        .font(.subheadline)
        .onAppear { text = shown }
        .onChange(of: shown) { _, v in if !focused { text = v } }
        .padding(.vertical, 8).padding(.horizontal, 8)
        .background(dirty ? Color.orange.opacity(0.08) : Color.clear)
        .overlay(Rectangle().stroke(invalid ? Color.red : Color.clear, lineWidth: 2))
    }
}
#endif

/// The forms package's `@extern { focusFormField, pulseFormField }` from
/// "@spec/components/forms-focus.js" on iOS (spec#427): the emitter lowers a
/// call to either to these (SWIFT_RUNTIME_EXTERNS in ir-to-swift-ui.ts), and
/// SpecFormFields (runtime-swift FormFieldFocus.swift) finds the `data-field`
/// box by name, as forms-focus.js does on the web and FormFieldFocus.kt on Android.
@MainActor func specFocusFormField(_ name: Any?) { SpecFormFields.shared.focus(specString(name)) }
@MainActor func specPulseFormField(_ name: Any?) { SpecFormFields.shared.pulse(specString(name)) }

/// HtmlFrame's `@extern { canFrameHtml, wireHtmlFrame }` from
/// "@spec/components/html-frame.js" on iOS: there is no sandboxed HTML frame, so
/// a screen that asks shows its plain-text version (SendEmailDialog's preview).
func specCanFrameHtml(_ unused: Any? = nil) -> Bool { false }
func specWireHtmlFrame(_ id: Any?) -> Bool { false }

/// CountdownTimer's `@extern { countdownBeep, countdownArm }` from
/// "@spec/components/countdown-wire.js" on iOS (SWIFT_RUNTIME_EXTERNS,
/// bwoody77/menu#17). The component calls countdownBeep every other second
/// while its timer is up; here that is the system alert sound, which also
/// vibrates an iPhone. iOS needs no unlock for it, so countdownArm does nothing.
/// The tick stops when the timer's view disappears (its `_timers` are cleared),
/// and the alarm with it.
func specCountdownBeep(_ unused: Any? = nil) { AudioServicesPlayAlertSound(SystemSoundID(1005)) }
func specCountdownArm(_ unused: Any? = nil) {}

/// anchored-menu.js's `@extern { menuFocusTrigger }` on iOS (SWIFT_RUNTIME_EXTERNS,
/// bwoody77/menu#25): ListPanel hands the focus back to its trigger button when
/// its panel closes, a DOM query. iOS has no DOM focus to move back.
func specMenuFocusTrigger(_ unused: Any? = nil) {}

/// date-utils.js's `parseDateInput`, `formatDateOutput` and `toISODate` on iOS
/// (SWIFT_RUNTIME_EXTERNS, bwoody77/menu#25), the conversions a date field
/// keeps an ISO day through. As the web: the format's YYYY / MM / DD say where
/// each part is; the month is 0-based in the parts; a value that does not parse
/// is nil (parseDateInput) or '' (toISODate). A part reads its leading digits,
/// as JavaScript's parseInt does.
fileprivate func specDatePart(_ chars: [Character], _ at: String.Index?, _ format: String, _ len: Int) -> Int? {
    guard let at else { return nil }
    let start = format.distance(from: format.startIndex, to: at)
    guard start < chars.count else { return nil }
    let digits = chars[start..<min(start + len, chars.count)].prefix { $0.isASCII && $0.isNumber }
    return digits.isEmpty ? nil : Int(String(digits))
}
func specParseDateInput(_ str: Any?, _ format: Any?) -> Any? {
    let s = specString(str), f = specString(format)
    if s.isEmpty || f.isEmpty { return nil }
    let chars = Array(s)
    guard let y = specDatePart(chars, f.range(of: "YYYY")?.lowerBound, f, 4),
          let m = specDatePart(chars, f.range(of: "MM")?.lowerBound, f, 2),
          let d = specDatePart(chars, f.range(of: "DD")?.lowerBound, f, 2),
          (1...12).contains(m), (1...31).contains(d) else { return nil }
    return ["year": Double(y), "month": Double(m - 1), "day": Double(d)] as [String: Any]
}
func specFormatDateOutput(_ year: Any?, _ month: Any?, _ day: Any?, _ format: Any?) -> String {
    let y = Int(specNum(year)), m = Int(specNum(month)) + 1, d = Int(specNum(day))
    return specString(format)
        .replacingOccurrences(of: "YYYY", with: String(format: "%04d", y))
        .replacingOccurrences(of: "MM", with: String(format: "%02d", m))
        .replacingOccurrences(of: "DD", with: String(format: "%02d", d))
}
func specToISODate(_ str: Any?, _ format: Any?) -> String {
    guard let parts = specParseDateInput(str, format) else { return "" }
    return specFormatDateOutput(specGet(parts, "year"), specGet(parts, "month"), specGet(parts, "day"), "YYYY-MM-DD")
}

/// VideoClip's `@extern { canPlayVideoClip }` from "@spec/components/video-clip.js"
/// on iOS (SWIFT_RUNTIME_EXTERNS): yes, SpecVideoClip plays a clip (bwoody77/menu#33).
func specCanPlayVideoClip(_ unused: Any? = nil) -> Bool { true }

#if canImport(UIKit)
import WebKit

/// The registry's VideoClip on iOS, as ir-to-swift-ui mounts it (bwoody77/menu#33):
/// a hand-written twin, since the web body hands the player to video-clip.ts,
/// which puts an iframe in a DOM block. The same seven props, and `ready` /
/// `time(seconds)` / `ended` / `failed(reason)` through onDispatch.
///
/// - A WKWebView holding `specVideoClipPage` (below), which runs video-clip.ts
///   itself: the same YouTube no-cookie or TikTok v1 embed, the same stop at
///   `end`, Replay on a new `restart` and failure after 15 s with no player.
///   What the player says comes back through the `specVideoClip` message
///   handler. The page's origin is `https://<bundle id>`, the app's own name
///   as the embedder YouTube asks a WebView app to send.
/// - 16:9 for YouTube, 9:16 for TikTok, at the width it is given, on black with
///   radius.md corners; "Loading the video…" over it until the player is ready.
/// - After `failed` it draws nothing, as the web, until a prop changes.
/// - Plays inline, and starts without a tap when `autoplay` asks.
/// - A link the player opens (the logo, "Watch on YouTube") opens in Safari.
///
/// Android's twin is SpecVideoClip in runtime-android's VideoClip.kt.
struct SpecVideoClip: View {
    var provider: Any? = "youtube"
    var video: Any? = ""
    var start: Any? = 0
    var end: Any? = 0
    var autoplay: Any? = true
    var restart: Any? = 0
    var label: Any? = ""
    var onDispatch: ((Any?, Any?) -> Void)? = nil

    @State private var ready = false
    @State private var failed = false

    /// The options `specVideoClip(…)` takes on the page, as wireVideoClip reads them, as JSON.
    private var options: String {
        let o: [String: Any] = [
            "provider": specString(provider), "video": specString(video),
            "start": specNum(start), "end": specNum(end), "autoplay": specTruthy(autoplay),
            "restart": specNum(restart), "label": specString(label),
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: o, options: [.sortedKeys]) else { return "{}" }
        return String(decoding: data, as: UTF8.self)
    }

    var body: some View {
        let opts = options
        VStack(spacing: 0) {
            if !specString(video).isEmpty && !failed {
                ZStack {
                    SpecVideoClipWeb(options: opts, label: specString(label)) { kind, value in heard(kind, value) }
                    if !ready {
                        VStack(spacing: 8) {
                            ProgressView().tint(.white)
                            Text(SpecVideoClipWords.loading())
                                .font(.footnote)
                                .foregroundStyle(Color.white.opacity(0.8))
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black)
                    }
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(specString(provider) == "tiktok" ? 9.0 / 16.0 : 16.0 / 9.0, contentMode: .fit)
                .background(Color.black)
                .clipShape(RoundedRectangle(cornerRadius: ThemeManager.shared.radius("md")))
            }
        }
        // A failed clip draws nothing until a prop changes; then a new player
        // loads, as the web's wire builds a new frame.
        .onChange(of: opts) { _, _ in
            if failed { failed = false; ready = false }
        }
    }

    private func heard(_ kind: String, _ value: Any?) {
        switch kind {
        case "loading": ready = false; failed = false
        case "ready": ready = true; onDispatch?("ready", [] as [Any])
        case "time": onDispatch?("time", [specNum(value)] as [Any])
        case "ended": onDispatch?("ended", [] as [Any])
        case "failed":
            failed = true
            onDispatch?("failed", [value.map { specString($0) } ?? "error"] as [Any])
        default: break
        }
    }
}

/// SpecVideoClip's words. Spec's native builds have no locale yet, so as
/// SpecAvatarWords: any `es` reads video-clip.es-419.json's Spanish.
enum SpecVideoClipWords {
    static func loading(lang: String? = nil) -> String {
        SpecAvatarWords.isSpanish(lang ?? Locale.preferredLanguages.first ?? "en") ? "Cargando el video…" : "Loading the video…"
    }
}

/// The WKWebView under SpecVideoClip, and what was last sent to its page.
struct SpecVideoClipWeb: UIViewRepresentable {
    let options: String
    let label: String
    let onClip: (String, Any?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(context.coordinator, name: "specVideoClip")
        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.backgroundColor = .black
        web.scrollView.isScrollEnabled = false
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.accessibilityLabel = label
        let c = context.coordinator
        c.web = web
        c.onClip = onClip
        c.options = options
        let host = (Bundle.main.bundleIdentifier ?? "app.spec").lowercased()
        web.loadHTMLString(specVideoClipPage, baseURL: URL(string: "https://\(host)/"))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        context.coordinator.onClip = onClip
        web.accessibilityLabel = label
        context.coordinator.play(options)
    }

    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        web.configuration.userContentController.removeScriptMessageHandler(forName: "specVideoClip")
        web.stopLoading()
        coordinator.web = nil
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        weak var web: WKWebView?
        var onClip: ((String, Any?) -> Void)?
        var options = ""
        var sent = ""
        var loaded = false

        /// Plays `o` once the page is up; a call with the options already sent does nothing.
        func play(_ o: String) {
            options = o
            guard loaded, let web, o != sent else { return }
            sent = o
            web.evaluateJavaScript("window.specVideoClip(\(o))", completionHandler: nil)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            if loaded { return }
            loaded = true
            play(options)
        }

        /// One `{"kind","value"}` message from the page.
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let s = message.body as? String,
                  let m = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: Any],
                  let kind = m["kind"] as? String else { return }
            let value = m["value"]
            onClip?(kind, value is NSNull ? nil : value)
        }

        /// A link the player opens in the page itself leaves for Safari; its frames load as they will.
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if loaded, action.targetFrame?.isMainFrame == true, let url = action.request.url {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        /// A link the player opens in a new window leaves for Safari too.
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url { UIApplication.shared.open(url) }
            return nil
        }
    }
}

// BEGIN GENERATED by packages/components/scripts/video-clip-page.mjs: VideoClip's player page.
// Do not edit: it is src/video-clip.ts with its bridge (packages/components/scripts/video-clip-page.mjs).
let specVideoClipPage: String = #"""
<!doctype html>
<html><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<style>html,body{margin:0;padding:0;width:100%;height:100%;overflow:hidden;background:#000}[data-video-clip]{position:absolute;top:0;left:0;right:0;bottom:0}</style>
</head><body><div data-video-clip="clip"></div>
<script>
(function () {
"use strict";
const YOUTUBE_ORIGIN = 'https://www.youtube-nocookie.com';
const TIKTOK_ORIGIN = 'https://www.tiktok.com';
const ALLOW = 'autoplay; encrypted-media; picture-in-picture; fullscreen';
const READY_TIMEOUT_MS = 15000;
const LISTEN_EVERY_MS = 250;
const TIME_EVERY_MS = 200;
const SWEEP_EVERY_MS = 1000;
const ATTACH_ATTEMPTS = 125;
function canPlayVideoClip() {
    return true;
}
function providerOf(p) {
    return p === 'youtube' || p === 'tiktok' ? p : null;
}
function isVideoId(provider, video) {
    if (provider === 'youtube')
        return /^[A-Za-z0-9_-]{11}$/.test(video);
    if (provider === 'tiktok')
        return /^\d{1,30}$/.test(video);
    return false;
}
function seconds(n) {
    const v = Number(n);
    return Number.isFinite(v) && v > 0 ? v : 0;
}
function videoClipUrl(o, origin) {
    var _a;
    const provider = providerOf(o.provider);
    const video = String((_a = o.video) !== null && _a !== void 0 ? _a : '');
    if (!provider || !isVideoId(provider, video))
        return '';
    const autoplay = o.autoplay ? '1' : '0';
    if (provider === 'youtube') {
        const start = Math.floor(seconds(o.start));
        const end = seconds(o.end);
        const q = [
            'enablejsapi=1', 'playsinline=1', 'rel=0', 'modestbranding=1',
            `start=${start}`,
            ...(end > 0 ? [`end=${Math.ceil(end)}`] : []),
            `autoplay=${autoplay}`,
            `origin=${encodeURIComponent(origin)}`,
        ];
        return `${YOUTUBE_ORIGIN}/embed/${video}?${q.join('&')}`;
    }
    const q = [
        `autoplay=${autoplay}`, 'controls=1', 'progress_bar=1', 'play_button=1', 'volume_control=1',
        'fullscreen_button=1', 'timestamp=1', 'music_info=0', 'description=0', 'rel=0',
        'native_context_menu=0', 'closed_caption=1',
    ];
    return `${TIKTOK_ORIGIN}/player/v1/${video}?${q.join('&')}`;
}
function asObject(data) {
    if (typeof data === 'string') {
        try {
            data = JSON.parse(data);
        }
        catch {
            return null;
        }
    }
    return data && typeof data === 'object' && !Array.isArray(data) ? data : null;
}
function youTubeFailure(code) {
    const n = Number(code);
    if (n === 100)
        return 'unavailable';
    if (n === 101 || n === 150)
        return 'not-embeddable';
    return 'error';
}
function parseYouTubeMessage(data) {
    const m = asObject(data);
    if (!m || typeof m.event !== 'string')
        return [];
    switch (m.event) {
        case 'onReady': return [{ kind: 'ready' }];
        case 'onError': return [{ kind: 'error', reason: youTubeFailure(m.info) }];
        case 'onStateChange': return Number(m.info) === 0 ? [{ kind: 'ended' }] : [];
        case 'infoDelivery': {
            const info = asObject(m.info);
            if (!info || info.duration === 0)
                return [];
            const out = [];
            if (typeof info.currentTime === 'number' && Number.isFinite(info.currentTime)) {
                out.push({ kind: 'time', seconds: info.currentTime });
            }
            if (info.playerState === 0)
                out.push({ kind: 'ended' });
            return out;
        }
        default: return [];
    }
}
function parseTikTokMessage(data) {
    const m = asObject(data);
    if (!m || m['x-tiktok-player'] !== true || typeof m.type !== 'string')
        return [];
    switch (m.type) {
        case 'onPlayerReady': return [{ kind: 'ready' }];
        case 'onError': return [{ kind: 'error', reason: 'not-embeddable' }];
        case 'onStateChange': return Number(m.value) === 0 ? [{ kind: 'ended' }] : [];
        case 'onCurrentTime': {
            const v = asObject(m.value);
            const t = v ? v.currentTime : m.value;
            return typeof t === 'number' && Number.isFinite(t) ? [{ kind: 'time', seconds: t }] : [];
        }
        default: return [];
    }
}
function parseVideoClipMessage(provider, origin, data) {
    if (provider === 'youtube')
        return origin === YOUTUBE_ORIGIN ? parseYouTubeMessage(data) : [];
    if (provider === 'tiktok')
        return origin === TIKTOK_ORIGIN ? parseTikTokMessage(data) : [];
    return [];
}
function staleAfterReplay(end, e) {
    if (e.kind === 'ended')
        return true;
    return e.kind === 'time' && end > 0 && e.seconds >= end - 0.5;
}
const wires = new Map();
let sweepTimer = null;
function later(fn) {
    setTimeout(fn, 0);
}
function clearTimers(w) {
    for (const t of w.timers)
        clearTimeout(t);
    w.timers = [];
    if (w.attach)
        clearTimeout(w.attach);
    w.attach = null;
}
function drop(id) {
    const w = wires.get(id);
    if (!w)
        return;
    clearTimers(w);
    wires.delete(id);
    if (wires.size === 0) {
        window.removeEventListener('message', onMessage);
        if (sweepTimer)
            clearInterval(sweepTimer);
        sweepTimer = null;
    }
}
function sweep() {
    for (const w of Array.from(wires.values())) {
        if (w.frame && !w.frame.isConnected)
            drop(w.id);
    }
}
function listen() {
    if (sweepTimer)
        return;
    window.addEventListener('message', onMessage);
    sweepTimer = setInterval(sweep, SWEEP_EVERY_MS);
}
function post(w, message) {
    var _a;
    const win = (_a = w.frame) === null || _a === void 0 ? void 0 : _a.contentWindow;
    if (!win)
        return;
    if (w.opts.provider === 'youtube')
        win.postMessage(JSON.stringify(message), YOUTUBE_ORIGIN);
    else
        win.postMessage(message, TIKTOK_ORIGIN);
}
function command(w, what, at = 0) {
    if (w.opts.provider === 'youtube') {
        if (what === 'seek')
            post(w, { event: 'command', func: 'seekTo', args: [at, true] });
        else
            post(w, { event: 'command', func: what === 'play' ? 'playVideo' : 'pauseVideo', args: [] });
    }
    else {
        if (what === 'seek')
            post(w, { type: 'seekTo', value: at, 'x-tiktok-player': true });
        else
            post(w, { type: what, 'x-tiktok-player': true });
    }
}
function fail(w, reason) {
    var _a;
    const { id, onClip } = w;
    (_a = w.frame) === null || _a === void 0 ? void 0 : _a.remove();
    drop(id);
    onClip('failed', reason);
}
function replay(w) {
    const start = seconds(w.opts.start);
    w.ended = false;
    w.replaying = true;
    if (w.opts.provider === 'youtube') {
        const end = seconds(w.opts.end);
        post(w, { event: 'command', func: 'loadVideoById', args: [{ videoId: w.opts.video, startSeconds: start, ...(end > 0 ? { endSeconds: end } : {}) }] });
    }
    else {
        command(w, 'seek', start);
        command(w, 'play');
    }
    w.lastTime = start;
    w.sentAt = Date.now();
    w.onClip('time', start);
}
function handle(w, e) {
    if (e.kind === 'error') {
        fail(w, e.reason);
        return;
    }
    if (!w.ready && (e.kind === 'ready' || e.kind === 'time')) {
        w.ready = true;
        clearTimers(w);
        w.onClip('ready');
        if (w.opts.provider === 'tiktok') {
            const start = seconds(w.opts.start);
            if (start > 0)
                command(w, 'seek', start);
            if (w.opts.autoplay)
                command(w, 'play');
        }
        else if (w.opts.autoplay) {
            command(w, 'play');
        }
        if (e.kind === 'ready')
            return;
    }
    if (w.replaying) {
        if (staleAfterReplay(seconds(w.opts.end), e))
            return;
        if (e.kind === 'time')
            w.replaying = false;
    }
    if (e.kind === 'ended') {
        if (!w.ended) {
            w.ended = true;
            w.onClip('ended');
        }
        return;
    }
    if (e.kind !== 'time')
        return;
    const end = seconds(w.opts.end);
    if (w.ended && end > 0 && e.seconds < end - 0.5)
        w.ended = false;
    if (end > 0 && e.seconds >= end && !w.ended) {
        command(w, 'pause');
        w.ended = true;
        w.lastTime = e.seconds;
        w.onClip('time', e.seconds);
        w.onClip('ended');
        return;
    }
    const now = Date.now();
    const newSecond = Math.floor(e.seconds) !== Math.floor(w.lastTime);
    if (e.seconds !== w.lastTime && (newSecond || now - w.sentAt >= TIME_EVERY_MS)) {
        w.lastTime = e.seconds;
        w.sentAt = now;
        w.onClip('time', e.seconds);
    }
}
function onMessage(ev) {
    sweep();
    for (const w of wires.values()) {
        if (!w.frame || ev.source !== w.frame.contentWindow)
            continue;
        const events = parseVideoClipMessage(w.opts.provider, ev.origin, ev.data);
        if (events.length === 0)
            return;
        w.answered = true;
        for (const e of events) {
            if (wires.get(w.id) !== w)
                return;
            handle(w, e);
        }
        return;
    }
}
function build(w, host) {
    var _a;
    const url = videoClipUrl(w.opts, location.origin);
    const frame = document.createElement('iframe');
    frame.setAttribute('allow', ALLOW);
    frame.setAttribute('allowfullscreen', '');
    frame.setAttribute('referrerpolicy', 'strict-origin-when-cross-origin');
    frame.title = String((_a = w.opts.label) !== null && _a !== void 0 ? _a : '');
    frame.style.cssText = 'display:block;width:100%;height:100%;border:0;background:#000';
    frame.src = url;
    clearTimers(w);
    w.frame = frame;
    w.ready = false;
    w.answered = false;
    w.ended = false;
    w.replaying = false;
    w.lastTime = -1;
    w.sentAt = 0;
    if (w.opts.provider === 'youtube') {
        frame.addEventListener('load', () => {
            const ask = () => {
                if (wires.get(w.id) !== w || w.frame !== frame || w.answered)
                    return;
                post(w, { event: 'listening', id: w.id, channel: 'widget' });
                w.timers.push(setTimeout(ask, LISTEN_EVERY_MS));
            };
            ask();
        });
    }
    w.timers.push(setTimeout(() => {
        if (wires.get(w.id) === w && w.frame === frame && !w.ready)
            fail(w, 'timeout');
    }, READY_TIMEOUT_MS));
    host.replaceChildren(frame);
}
function hostOf(id) {
    return document.querySelector(`[data-video-clip="${id}"]`);
}
function attach(w) {
    let attempts = 0;
    const step = () => {
        w.attach = null;
        if (wires.get(w.id) !== w)
            return;
        const host = hostOf(w.id);
        if (host) {
            build(w, host);
            return;
        }
        if (attempts++ >= ATTACH_ATTEMPTS) {
            drop(w.id);
            return;
        }
        w.attach = setTimeout(step, 16);
    };
    w.attach = setTimeout(step, 0);
}
function key(o) {
    return `${o.provider}|${o.video}`;
}
function wireVideoClip(id, opts, onClip) {
    var _a, _b, _c, _d, _e, _f;
    if (typeof document === 'undefined')
        return false;
    sweep();
    const o = {
        provider: String((_a = opts === null || opts === void 0 ? void 0 : opts.provider) !== null && _a !== void 0 ? _a : ''),
        video: String((_b = opts === null || opts === void 0 ? void 0 : opts.video) !== null && _b !== void 0 ? _b : ''),
        start: seconds(opts === null || opts === void 0 ? void 0 : opts.start),
        end: seconds(opts === null || opts === void 0 ? void 0 : opts.end),
        autoplay: (opts === null || opts === void 0 ? void 0 : opts.autoplay) !== false,
        restart: Number(opts === null || opts === void 0 ? void 0 : opts.restart) || 0,
        label: String((_c = opts === null || opts === void 0 ? void 0 : opts.label) !== null && _c !== void 0 ? _c : ''),
    };
    const known = wires.get(id);
    if (known && key(known.opts) === key(o)) {
        const before = known.opts;
        known.opts = o;
        known.onClip = onClip;
        if (known.frame)
            known.frame.title = (_d = o.label) !== null && _d !== void 0 ? _d : '';
        const moved = before.start !== o.start || before.end !== o.end || before.restart !== o.restart;
        if (moved && known.ready)
            replay(known);
        else if (moved && ((_e = known.frame) === null || _e === void 0 ? void 0 : _e.parentElement))
            build(known, known.frame.parentElement);
        return true;
    }
    if (known) {
        (_f = known.frame) === null || _f === void 0 ? void 0 : _f.remove();
        drop(id);
    }
    if (o.video === '')
        return true;
    const provider = providerOf(o.provider);
    if (!provider || !isVideoId(provider, o.video)) {
        later(() => onClip('failed', 'error'));
        return true;
    }
    const w = {
        id, opts: o, onClip, frame: null, ready: false, answered: false,
        ended: false, replaying: false, lastTime: -1, sentAt: 0, timers: [], attach: null,
    };
    wires.set(id, w);
    listen();
    later(() => { if (wires.get(id) === w)
        onClip('loading'); });
    attach(w);
    return true;
}
function specVideoClipPost(kind, value) {
  var m = JSON.stringify({ kind: kind, value: value === undefined ? null : value });
  var w = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.specVideoClip;
  if (w) w.postMessage(m);
  else if (window.SpecVideoClip) window.SpecVideoClip.post(m);
}
window.specVideoClip = function (opts) { return wireVideoClip("clip", opts, specVideoClipPost); };
})();
</script>
</body></html>
"""#
// END GENERATED VideoClip player page.
#endif

/// file-pick.js's `@extern { pickFiles }` on iOS (SWIFT_RUNTIME_EXTERNS): one
/// file through the document picker, as the web's hidden input answers it:
/// `[{ name, type, size, uri }]`, `[]` when the person backed out. The picker
/// copies the file into the app's tmp, so `uri` stays readable after it closes.
/// SendEmailDialog's "Attach a file" is the first caller.
#if canImport(UIKit)
func specPickFiles(_ accept: Any? = nil) async -> Any? {
    await specPickDocuments(specString(_unwrapOptional(accept) ?? ""), 1)
}

/// The document picker: up to `limit` files (0: no limit), each as
/// specPickedFile answers it, `[]` when the person backed out.
func specPickDocuments(_ accept: String, _ limit: Int) async -> [Any?] {
    await withCheckedContinuation { (k: CheckedContinuation<[Any?], Never>) in
        Task { @MainActor in
            guard let host = specAvatarTopViewController() else { k.resume(returning: []); return }
            let picker = UIDocumentPickerViewController(forOpeningContentTypes: specAcceptContentTypes(accept), asCopy: true)
            picker.allowsMultipleSelection = limit != 1
            let delegate = SpecFilePickDelegate(limit: limit) { files in k.resume(returning: files) }
            picker.delegate = delegate
            host.present(picker, animated: true)
            // A swipe down closes it without a cancel: that answers nothing too.
            picker.presentationController?.delegate = delegate
        }
    }
}

/// An `accept` string (".pdf,image/*") as the types the picker shows; '' or
/// nothing it knows is any file, as the browser's picker shows everything.
func specAcceptContentTypes(_ accept: String) -> [UTType] {
    let types: [UTType] = accept.split(separator: ",").compactMap { raw in
        let t = raw.trimmingCharacters(in: .whitespaces).lowercased()
        if t.hasPrefix(".") { return UTType(filenameExtension: String(t.dropFirst())) }
        if t.hasSuffix("/*") {
            switch t.dropLast(2) {
            case "image": return .image
            case "video": return .movie
            case "audio": return .audio
            case "text": return .text
            default: return nil
            }
        }
        return t.isEmpty ? nil : UTType(mimeType: t)
    }
    return types.isEmpty ? [.item] : types
}

/// Does `accept` take pictures and nothing else ("image/*", "image/png,.jpg")?
/// Then FileUpload opens the photo library rather than the document picker.
func specAcceptIsImagesOnly(_ accept: String) -> Bool {
    let rules = accept.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces).lowercased() }.filter { !$0.isEmpty }
    if rules.isEmpty { return false }
    return rules.allSatisfy { r in
        if r.hasPrefix("image/") { return true }
        if r.hasPrefix("."), let t = UTType(filenameExtension: String(r.dropFirst())) { return t.conforms(to: .image) }
        return false
    }
}

/// A picked file as a handler reads it, the web's File fields plus `uri`.
func specPickedFile(_ url: URL) -> [String: Any?] {
    let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentTypeKey])
    let type = values?.contentType?.preferredMIMEType ?? UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? ""
    return ["name": url.lastPathComponent, "type": type, "size": Double(values?.fileSize ?? 0), "uri": url.absoluteString]
}

@MainActor
private final class SpecFilePickDelegate: NSObject, UIDocumentPickerDelegate, UIAdaptivePresentationControllerDelegate {
    private var retain: SpecFilePickDelegate?
    private let limit: Int
    private let done: ([Any?]) -> Void
    init(limit: Int, done: @escaping ([Any?]) -> Void) { self.limit = limit; self.done = done; super.init(); retain = self }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        let kept = limit > 0 ? Array(urls.prefix(limit)) : urls
        finish(kept.map { specPickedFile($0) as Any? })
    }
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { finish([]) }
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) { finish([]) }
    // Once: the await resumes one time, whichever way the picker closed.
    private func finish(_ files: [Any?]) {
        guard retain != nil else { return }
        done(files)
        retain = nil
    }
}

/// The photo library (PHPicker), up to `limit` pictures at once (0: no limit),
/// in the order they were tapped. PHPicker runs outside the app, so it needs no
/// photo permission and asks for none; only the chosen pictures reach the app.
/// Each comes back upright, at most 2048 px on its longer side, as a JPEG in
/// the app's tmp (`{ name, type: 'image/jpeg', size, uri }`), so a 48 MP photo
/// or a HEIC goes up as a JPEG of a few hundred KB (bwoody77/menu#5). `[]` when
/// the person cancels.
func specPickPhotos(_ limit: Int) async -> [Any?] {
    #if DEBUG
    if let dev = specDevPickPhotos(limit) { return dev }
    #endif
    return await withCheckedContinuation { (k: CheckedContinuation<[Any?], Never>) in
        Task { @MainActor in
            guard let host = specAvatarTopViewController() else { k.resume(returning: []); return }
            var config = PHPickerConfiguration()
            config.filter = .images
            config.selectionLimit = limit
            config.selection = .ordered
            let picker = PHPickerViewController(configuration: config)
            let delegate = SpecPhotosPickDelegate { files in k.resume(returning: files) }
            picker.delegate = delegate
            host.present(picker, animated: true)
            picker.presentationController?.delegate = delegate
        }
    }
}

/// A picked picture as the JPEG file FileUpload hands on (specPickPhotos).
func specPhotoJpegFile(_ ui: UIImage, name: String) -> [String: Any]? {
    guard let up = specAvatarUpright(ui, maxEdge: 2048), let data = up.jpegData(compressionQuality: 0.85) else { return nil }
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("spec-picked", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let url = dir.appendingPathComponent(UUID().uuidString + ".jpg")
    do { try data.write(to: url) } catch { return nil }
    let stem = (name as NSString).deletingPathExtension
    return ["name": (stem.isEmpty ? "photo" : stem) + ".jpg", "type": "image/jpeg", "size": Double(data.count), "uri": url.absoluteString]
}

@MainActor
private final class SpecPhotosPickDelegate: NSObject, PHPickerViewControllerDelegate, UIAdaptivePresentationControllerDelegate {
    private var retain: SpecPhotosPickDelegate?
    private let done: ([Any?]) -> Void
    init(done: @escaping ([Any?]) -> Void) { self.done = done; super.init(); retain = self }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        let items = results.map(\.itemProvider)
        Task { @MainActor in
            var files: [Any?] = []
            for (i, item) in items.enumerated() {
                if let f = await Self.load(item, i) { files.append(f) }
            }
            self.finish(files)
        }
    }
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) { finish([]) }

    private static func load(_ item: NSItemProvider, _ index: Int) async -> [String: Any]? {
        guard item.canLoadObject(ofClass: UIImage.self) else { return nil }
        let ui: UIImage? = await withCheckedContinuation { (k: CheckedContinuation<UIImage?, Never>) in
            item.loadObject(ofClass: UIImage.self) { obj, _ in k.resume(returning: obj as? UIImage) }
        }
        guard let ui else { return nil }
        let name = item.suggestedName ?? ""
        return specPhotoJpegFile(ui, name: name.isEmpty ? "photo-\(index + 1)" : name)
    }

    // Once: the await resumes one time, whichever way the picker closed.
    private func finish(_ files: [Any?]) {
        guard retain != nil else { return }
        done(files)
        retain = nil
    }
}

#if DEBUG
/// A headless run cannot tap a photo in PHPicker. SPEC_DEV_PICK_IMAGE answers
/// for it, as for AvatarPicker: "1" is the test card, else image paths split by
/// commas, each one picture.
private func specDevPickPhotos(_ limit: Int) -> [Any?]? {
    guard let v = ProcessInfo.processInfo.environment["SPEC_DEV_PICK_IMAGE"], !v.isEmpty else { return nil }
    let images: [(UIImage, String)] = v == "1"
        ? [(specDevTestCard(), "test-card")]
        : v.split(separator: ",").compactMap { p in
            let path = String(p).trimmingCharacters(in: .whitespaces)
            return UIImage(contentsOfFile: path).map { ($0, (path as NSString).lastPathComponent) }
        }
    let files = images.compactMap { specPhotoJpegFile($0.0, name: $0.1) as Any? }
    return limit > 0 ? Array(files.prefix(limit)) : files
}
#endif

/// What FileUpload's row opens on iOS: the photo library when `accept` takes
/// only pictures, else the document picker. One file unless `multiple`, and
/// then at most `maxFiles` (none given: no limit).
func specPickUploadFiles(_ accept: Any?, _ multiple: Any?, _ maxFiles: Any?) async -> [Any?] {
    let rule = specString(_unwrapOptional(accept) ?? "")
    let most = specNum(maxFiles)
    let limit = !specTruthy(multiple) ? 1 : (most.isFinite && most >= 1 ? Int(most) : 0)
    if specAcceptIsImagesOnly(rule) { return await specPickPhotos(limit) }
    return await specPickDocuments(rule, limit)
}
#else
func specPickFiles(_ accept: Any? = nil) async -> Any? { [Any?]() }
func specPickUploadFiles(_ accept: Any?, _ multiple: Any?, _ maxFiles: Any?) async -> [Any?] { [] }
#endif

/// The web's FileUpload (file-upload.ts) on iOS (bwoody77/menu#5): its row,
/// a dashed box with the label (and in `compact` a picture glyph beside it),
/// as a button that opens specPickUploadFiles. A pick sends `filesSelected`,
/// `change` and `filesAdded` with the files that fit `maxSize`, each
/// `{ name, type, size, uri }`; nothing is sent when none was picked. It keeps
/// no list of its own (the page shows what it does with them), so
/// `filesSelected` carries only this pick, where the web's carries its list.
/// `maxFiles` is the photo library's limit; the browser's picker has none.
struct SpecFileUpload: View {
    var accept: Any? = ""
    var multiple: Any? = false
    var maxSize: Any? = nil
    var label: Any? = nil
    var disabled: Any? = false
    var compact: Any? = false
    var maxFiles: Any? = nil
    var onDispatch: ((Any?, Any?) -> Void)? = nil

    @State private var busy = false

    private var isCompact: Bool { specTruthy(compact) }
    private var isDisabled: Bool { specTruthy(disabled) }
    private var words: String {
        let l = specString(_unwrapOptional(label) ?? "")
        return l.isEmpty ? "Choose files" : l
    }
    /// file-upload.ts's zone border: rgba(128,138,153,0.55), dashed while it can be used.
    private var edge: some View {
        RoundedRectangle(cornerRadius: 10).strokeBorder(
            Color(red: 128 / 255, green: 138 / 255, blue: 153 / 255).opacity(0.55),
            style: StrokeStyle(lineWidth: isCompact ? 1 : 2, dash: isDisabled ? [] : [5, 4]))
    }

    var body: some View {
        Button { Task { await pick() } } label: {
            Group {
                if isCompact {
                    HStack(spacing: 10) {
                        Image(systemName: "photo").font(.system(size: 17)).opacity(0.7)
                        Text(words).font(.system(size: 13, weight: .semibold)).multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        if busy { ProgressView().controlSize(.small) }
                    }
                    .padding(.vertical, 12).padding(.horizontal, 14)
                } else {
                    VStack(spacing: 6) {
                        Image(systemName: "folder").font(.system(size: 20))
                        Text(words).font(.system(size: 13, weight: .semibold)).multilineTextAlignment(.center)
                        if busy { ProgressView().controlSize(.small) }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 22).padding(.horizontal, 16)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .overlay(edge)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled || busy)
        .opacity(isDisabled ? 0.55 : 1)
        .accessibilityLabel(words)
    }

    @MainActor private func pick() async {
        if busy || isDisabled { return }
        busy = true
        let picked = await specPickUploadFiles(accept, multiple, maxFiles)
        busy = false
        let cap = specNum(maxSize)
        let fits = picked.filter { f in !(cap.isFinite && cap > 0) || specNum(specGet(f, "size")) <= cap }
        if fits.isEmpty { return }
        onDispatch?("filesSelected", [fits] as [Any])
        onDispatch?("change", [fits] as [Any])
        onDispatch?("filesAdded", [fits] as [Any])
    }
}

struct FormErrorSummaryView: View {
    var firstField: Any? = nil
    var items: Any? = nil
    var jumpLabel: Any? = nil
    var title: Any? = nil
    var visible: Any? = nil
    var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
    var body: some View {
        if specTruthy(visible) {
            VStack(alignment: .leading, spacing: 4) {
                Text(specString(title ?? "Fix these to continue:")).font(.subheadline.weight(.semibold))
                ForEach(Array(specArr(items).enumerated()), id: \.offset) { _, item in
                    let text = specString(specGet(item, "message") ?? specGet(item, "label") ?? item)
                    Text("• " + text).font(.footnote)
                }
                // The jump link (spec#427): to the first failing field, as the
                // registry body's `on click: focusFormField(firstField)`. Hidden
                // with no field to go to, as there.
                if !specString(firstField).isEmpty {
                    Button(action: { specFocusFormField(firstField) }) {
                        Text(specString(jumpLabel ?? "Go to first problem"))
                            .font(.subheadline.weight(.semibold))
                            .underline()
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
            }
            .foregroundStyle(.red)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.08)))
        }
    }
}

// The kit skeletons draw SwiftUI's own placeholder (Vector #1287): the row's
// shape with stand-in words, `.redacted(reason: .placeholder)`, so the bars
// are the system's grey and the shape of text, not hand-colored blocks. The
// frames are the web body's, so the page lays out as it does there. Static:
// redaction has no shimmer, so Reduce Motion needs nothing.
struct SkeletonRowView: View {
    var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "circle.fill").resizable().frame(width: 38, height: 38)
            VStack(alignment: .leading, spacing: 7) {
                Text(verbatim: "Placeholder name").font(.system(size: 12)).frame(height: 12)
                Text(verbatim: "Detail line").font(.system(size: 10)).frame(height: 10)
            }
            Spacer()
            Text(verbatim: "Status").font(.system(size: 13)).frame(width: 64, height: 24)
        }
        .frame(maxWidth: .infinity)
        .redacted(reason: .placeholder)
        .accessibilityHidden(true)
    }
}

struct SkeletonCardView: View {
    var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: "Placeholder title").font(.system(size: 14)).frame(height: 14)
            Text(verbatim: "A longer placeholder line of detail text").font(.system(size: 10)).frame(height: 10)
            Text(verbatim: "A shorter line of detail").font(.system(size: 10)).frame(height: 10)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.gray.opacity(0.08)))
        .redacted(reason: .placeholder)
        .accessibilityHidden(true)
    }
}

/// `touch` on Button, Toggle and Checkbox (spec#547): the control takes taps in
/// a box at least 44pt each way, centered on it, at every width, and draws and
/// lays out as before, as Android's TouchArea.kt does (spec#541). The box is a
/// clear layer BEHIND the control, so a tap on the control itself is the
/// control's own (it runs once) and the layer takes only the rest. It is not a
/// `.contentShape` on the label: that clips touches to the label's frame, and a
/// negative padding inside the label shrinks it (spec#469). It goes before the
/// control's `.disabled`, whose environment turns the layer's tap off too, so a
/// disabled or loading control does nothing anywhere in the box.
struct SpecTouchArea: ViewModifier {
    var on: Bool
    var action: () -> Void
    func body(content: Content) -> some View {
        content.background {
            if on {
                GeometryReader { g in
                    Color.clear
                        .frame(width: max(g.size.width, 44), height: max(g.size.height, 44))
                        .contentShape(Rectangle())
                        .onTapGesture(perform: action)
                        .position(x: g.size.width / 2, y: g.size.height / 2)
                }
                .accessibilityHidden(true)
            }
        }
    }
}

extension View {
    /// The `touch` tap box (SpecTouchArea); `action` is what a tap on the control runs.
    func specTouchArea(_ on: Bool, perform action: @escaping () -> Void) -> some View {
        modifier(SpecTouchArea(on: on, action: action))
    }
}

/// The registry Toggle's `appearance: "check"` (Vector #1295): a round tick
/// at the leading edge, then the label, the whole row the target. iOS has no
/// checkbox, and a switch in a list row reads as a setting; this is the
/// selection mark Reminders and Mail draw. It stays a Toggle: the binding,
/// the on change and the label are SwiftUI's. Selected is the isSelected
/// trait, which is what VoiceOver reads and XCUITest's `isSelected` sees.
/// `mixed` (the registry Checkbox's, Vector #7864) fills the circle with a dash
/// and VoiceOver reads "mixed"; its emitted Binding reads false then, so a tap
/// writes true.
struct SpecCheckToggleStyle: ToggleStyle {
    var tint: Color?
    var mixed: Bool = false
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: mixed ? "minus.circle.fill" : (configuration.isOn ? "checkmark.circle.fill" : "circle"))
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(mixed || configuration.isOn ? (tint ?? Color.accentColor) : Color.secondary)
                    .accessibilityHidden(true)
                configuration.label
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
        .accessibilityValue(mixed ? "mixed" : "")
    }
}

/// The registry's Spinner, as the platform's own ProgressView. `color` tints
/// it as it colors the web ring's arc (nil, the system tint, when empty);
/// `tone` and `trackColor` paint a ring the native control does not draw.
struct SpinnerView: View {
    var color: Any? = nil
    var label: Any? = nil
    var size: Any? = nil
    var tone: Any? = nil
    var trackColor: Any? = nil
    var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
    var body: some View {
        let text = specString(label ?? "")
        HStack(spacing: 8) {
            ProgressView().controlSize(specString(size ?? "md") == "lg" ? .large : (specString(size ?? "md") == "sm" ? .small : .regular))
                .tint(specPaint(color))
            if !text.isEmpty { Text(text).font(.footnote).foregroundStyle(.secondary) }
        }
    }
}

/// The registry's BottomSheet, as the phone's own sheet: `.sheet` with
/// presentation detents from `snapPoints` (fractions of the screen), a drag
/// indicator for `showHandle`, and `fitContent` as a sheet as tall as its
/// body. The caller's body arrives as `specChildren` (the registry declares
/// `@children`, so the CLI registers it slotted); dismissing dispatches
/// `close` as the web does. Before this the charter app carried an EmptyView
/// under the name.
///
/// The `.sheet` hangs on `Color.clear.frame(0, 0)`, never on an EmptyView:
/// SwiftUI drops a presentation modifier on an EmptyView in a container that
/// gives it no place (measured 2026-10-16 in the shop app's ServicingShell,
/// where the Set level sheet and the check's More sheet both opened nothing),
/// the same drop the screen-anchored overlay emit works around the same way.
///
/// THE BODY SCROLLS (Vector #1328). It used to be the sheet's content as is,
/// and `fitContent` opened at `.medium`: a body taller than half the screen
/// was laid out centered in the half and cut at both ends, so the fs
/// Documents sheet's title and Close sat above the top of the screen. Now the
/// body sits in a ScrollView that bounces only when it is taller than the
/// sheet, and `fitContent` measures it: the detent is the body's own height
/// (SwiftUI stops a `.height` detent at the tallest sheet it can show, and the
/// body scrolls inside that). A short body is a short sheet, no empty half.
/// A `snapPoints` sheet keeps its body as is: its height is the author's, and
/// a body built to fill it (a list over a pinned footer) must not be nested
/// in a ScrollView that would hand it no height to fill.
/// The ScrollView sits in a plain VStack, never as the sheet's root view: a
/// root ScrollView makes no room for the keyboard (Vector #838).
///
/// NAMED BY `ariaLabel` (rule 59, spec#395), as the web sheet is: the label
/// sits on the sheet's content, through runtime-swift's specSheetName, with no
/// generic fallback. The web BottomSheet always took `ariaLabel`, and this view
/// did not declare it, so a call that passed one emitted an argument it had no
/// parameter for.
struct BottomSheetView: View {
    var ariaLabel: Any? = nil
    var fitContent: Any? = nil
    var initialSnap: Any? = nil
    var maxWidth: Any? = nil
    var open: Any? = nil
    var showHandle: Any? = nil
    var snapPoints: Any? = nil
    /// The theme's surface all the way to the sheet's edges, not iOS's glass.
    var solid: Any? = nil
    var onDispatch: ((_ event: Any, _ payload: Any?) -> Void)? = nil
    var specChildren: AnyView = AnyView(EmptyView())
    @State private var bodyHeight: CGFloat = 0
    private var detents: Set<PresentationDetent> {
        if specTruthy(fitContent) { return bodyHeight > 0 ? [.height(bodyHeight)] : [.medium] }
        let fractions = specArr(snapPoints).map { specNum($0) }.filter { $0 > 0 && $0 <= 1 }
        if fractions.isEmpty { return [.medium, .large] }
        return Set(fractions.map { $0 >= 1 ? PresentationDetent.large : PresentationDetent.fraction($0) })
    }
    var body: some View {
        Color.clear.frame(width: 0, height: 0).sheet(isPresented: Binding(get: { specTruthy(open) }, set: { if !$0 { onDispatch?("close", nil) } })) {
            Group {
                if specTruthy(fitContent) {
                    VStack(spacing: 0) {
                        ScrollView(.vertical, showsIndicators: true) {
                            specChildren
                                .frame(minWidth: 0, maxWidth: .infinity, alignment: .topLeading)
                                .specPaneContent()
                                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
                                    let next = ceil(h)
                                    if abs(next - bodyHeight) >= 1 { bodyHeight = next }
                                }
                        }
                        .scrollBounceBehavior(.basedOnSize)
                        .specFormFieldScroll()
                    }
                } else {
                    specChildren
                }
            }
            .accessibilityElement(children: .contain)
            .specAccessibilityLabel(specSheetName(ariaLabel: specString(_unwrapOptional(ariaLabel) ?? "")))
            .specSheetGround(solid: specTruthy(solid))
            .presentationDetents(detents)
            .presentationDragIndicator(specTruthy(showHandle ?? true) ? .visible : .hidden)
        }
    }
}

extension View {
    /// A sheet's own background stays the system's unless the call asks for a solid one.
    @ViewBuilder func specSheetGround(solid: Bool) -> some View {
        if solid { presentationBackground(specThemeColor("surface", specSheetSystemGround)) } else { self }
    }
}

/// UIKit's systemBackground. This line sits outside the UIKit-only block, and
/// the fn-parity harness compiles this file for macOS, which has no such color.
private var specSheetSystemGround: Color {
    #if canImport(UIKit)
    Color(.systemBackground)
    #else
    Color(.windowBackgroundColor)
    #endif
}

/// A vertical scroll pane as tall as its content, never taller than its cap
/// or than it is offered (Vector #1347). The emitter writes it in place of
/// `ScrollView` for a column with `overflow: auto` and no height of its own,
/// and hands it the `max-height` cap when there is one. The web box is as tall as its rows until the cap and
/// only then scrolls. SwiftUI's `.frame(maxHeight: cap)` is not that: a
/// flexible frame with no minimum is min(offered, cap) tall WHATEVER its child
/// measures, so the fs Book board's setup sheet (`max-height: 45%`) stood
/// 447 pt over 267 pt of rows. This one measures its content and frames
/// itself to min(content, cap), with a zero minimum so a parent offering less
/// still gets less; past the cap it scrolls, and it bounces only then.
///
/// With no cap (`overflow: auto` alone, spec#493) the offer is the only limit:
/// the pane is min(offered, content) tall, where a bare ScrollView takes the
/// whole offer, so a one-row Table's bordered box ran to half the screen.
struct SpecHugScroll<Content: View>: View {
    let capPoints: CGFloat?
    /// A `max-height: 45%` cap: a fraction of the parent's base (Vector #5482).
    let capFraction: CGFloat?
    /// Where content wider than the pane is held (Vector #8044).
    let alignment: HorizontalAlignment
    let content: Content
    @State private var contentHeight: CGFloat? = nil
    @Environment(\.specPercentBase) private var base
    /// A nil cap is a bound or token `max-height` that caps nothing (spec#596).
    init(maxHeight: CGFloat?, alignment: HorizontalAlignment = .leading, @ViewBuilder content: () -> Content) {
        self.capPoints = maxHeight
        self.capFraction = nil
        self.alignment = alignment
        self.content = content()
    }
    init(maxFraction: CGFloat, alignment: HorizontalAlignment = .leading, @ViewBuilder content: () -> Content) {
        self.capPoints = nil
        self.capFraction = maxFraction
        self.alignment = alignment
        self.content = content()
    }
    init(alignment: HorizontalAlignment = .leading, @ViewBuilder content: () -> Content) {
        self.capPoints = nil
        self.capFraction = nil
        self.alignment = alignment
        self.content = content()
    }
    /// nil for a pane with no cap.
    private var maxHeight: CGFloat? {
        if let capPoints { return capPoints }
        return capFraction.map { max((base.height ?? specScreenHeight()) * $0, 0) }
    }
    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            content.specPaneContent(alignment).onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
                if contentHeight == nil || abs((contentHeight ?? 0) - h) >= 0.5 { contentHeight = h }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(minHeight: 0, idealHeight: hug, maxHeight: hug ?? .infinity)
    }
    /// The ideal height too: a parent that asks for one (a fitContent
    /// BottomSheet's ScrollView) would otherwise get the ScrollView's own.
    /// nil only for an uncapped pane not measured yet.
    private var hug: CGFloat? {
        guard let cap = maxHeight else { return contentHeight }
        return min(contentHeight ?? cap, cap)
    }
}

// MARK: - Vector drawing (Canvas)
//
// The `vector` block lowers to a SwiftUI Canvas whose shapes may read data:
// a loop item's coordinates, a fn-built points string, a paint map. These
// parse those runtime values the way the browser parses the SVG attribute.

/// A fill or stroke value: nil for "none", "transparent" or nothing (no paint,
/// as in SVG), otherwise the CSS color — hex or rgb()/rgba().
func specPaint(_ v: Any?) -> Color? {
    if let c = v as? Color { return c }
    let s = specString(v).trimmingCharacters(in: .whitespaces)
    if s.isEmpty || s == "none" || s == "transparent" || s == "null" { return nil }
    return Color(css: s)
}

/// The numbers in an SVG list attribute ("10,20 30 40"), in order.
func specNumberList(_ v: Any?) -> [Double] {
    specString(v)
        .split(whereSeparator: { $0 == "," || $0 == " " || $0 == "\n" || $0 == "\t" })
        .compactMap { Double($0) }
}

/// An SVG `points` string as points; a trailing odd number is dropped.
func specPoints(_ v: Any?) -> [CGPoint] {
    let n = specNumberList(v)
    var out: [CGPoint] = []
    var i = 0
    while i + 1 < n.count {
        out.append(CGPoint(x: n[i], y: n[i + 1]))
        i += 2
    }
    return out
}

/// A viewBox as [x, y, w, h]; an unreadable or empty box is 0 0 100 100.
func specViewBox(_ v: Any?) -> [Double] {
    let n = specNumberList(v)
    if n.count == 4 && n[2] > 0 && n[3] > 0 { return n }
    return [0, 0, 100, 100]
}

/// A viewBox's width over its height, for the Canvas's aspect ratio.
func specViewBoxAspect(_ v: Any?) -> CGFloat {
    let b = specViewBox(v)
    return CGFloat(b[2] / b[3])
}

/// A vector's viewBox → view mapping OUTSIDE its Canvas closure: the same
/// arithmetic as the `_tx`/`_ty` the Canvas declares, for the tap layer laid
/// over a drawing whose shapes carry `on click` (the hit areas must land on
/// the shapes they belong to). `stretch` is `preserveAspectRatio: 'none'`.
struct SpecVecMap {
    let sx: Double, sy: Double, ox: Double, oy: Double, vx: Double, vy: Double
    init(size: CGSize, vb: [Double], stretch: Bool) {
        let w = Double(size.width), h = Double(size.height)
        vx = vb[0]; vy = vb[1]
        if stretch {
            sx = w / vb[2]; sy = h / vb[3]; ox = 0; oy = 0
        } else {
            let s = min(w / vb[2], h / vb[3])
            sx = s; sy = s
            ox = (w - vb[2] * s) / 2; oy = (h - vb[3] * s) / 2
        }
    }
    func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect {
        CGRect(x: (x - vx) * sx + ox, y: (y - vy) * sy + oy, width: max(w, 0) * sx, height: max(h, 0) * sy)
    }
}

/// The union of a clickable group's shapes, for its hit area.
func specUnionRects(_ rs: [CGRect]) -> CGRect {
    let u = rs.reduce(CGRect.null) { $0.union($1) }
    return u.isNull ? .zero : u
}

/// A `strokeDasharray` value as dash lengths (viewBox units).
func specDash(_ v: Any?) -> [Double] {
    specNumberList(v).filter { $0 >= 0 }
}

/// A registry Button's text: `loadingLabel` while loading, when it is not
/// blank, else the label (button.spec `effectiveLabel`, Vector #2432).
func specButtonLabel(_ label: Any?, loading: Bool, loadingLabel: Any?) -> String {
    let busy = specString(loadingLabel)
    return loading && !busy.isEmpty ? busy : specString(label)
}

/// The look of a Button whose `variant` is known only at run time (spec#411),
/// each the static branch of the SwiftUI emitter for that variant. A value the
/// registry does not declare draws as secondary. Here and not in the view, so
/// the emitted button stays small enough for swiftc to type-check.
func specButtonIsFilled(_ variant: String) -> Bool {
    variant == "primary" || variant == "destructive"
}

/// The label, icon and loading spinner.
func specButtonInk(_ variant: String) -> Color {
    if specButtonIsFilled(variant) { return .white }
    if variant == "primary-outline" { return ThemeManager.shared.color("interactive-text") }
    // The web's secondary text, not the accent (I-9928); a link stays interactive.
    if variant == "ghost" { return ThemeManager.shared.color("text-secondary") }
    return ThemeManager.shared.color(variant == "destructive-outline" ? "destructive" : "interactive")
}

func specButtonFill(_ variant: String) -> Color {
    switch variant {
    case "primary": return ThemeManager.shared.color("interactive")
    case "destructive": return ThemeManager.shared.color("destructive")
    case "ghost", "link", "destructive-outline", "outline": return .clear
    case "primary-outline": return ThemeManager.shared.color("surface")
    default: return Color(.tertiarySystemFill)
    }
}

/// What lies under the fill: the system gray is translucent, so it sits on the
/// theme's surface and reads on a colored card too.
func specButtonBacking(_ variant: String) -> Color {
    switch variant {
    case "primary", "destructive", "ghost", "link", "destructive-outline", "outline": return .clear
    default: return ThemeManager.shared.color("surface")
    }
}

func specButtonStroke(_ variant: String) -> Color {
    switch variant {
    case "destructive-outline": return ThemeManager.shared.color("destructive")
    case "outline": return ThemeManager.shared.color("interactive").opacity(0.35)
    case "primary-outline": return ThemeManager.shared.color("interactive")
    // The web's borders.default edge (spec#554), as the static secondary draws.
    case "secondary": return ThemeManager.shared.color("border")
    default: return .clear
    }
}

/// A bound `text-anchor` as a horizontal UnitPoint fraction: middle 0.5, end 1,
/// anything else SVG's default, start (0). Android's twin is specVecAnchor.
func specVecAnchor(_ v: Any?) -> Double {
    switch specString(v).trimmingCharacters(in: .whitespaces) {
    case "middle": return 0.5
    case "end": return 1
    default: return 0
    }
}

/// A bound `stroke-linecap`; anything but round or square is SVG's default, butt.
func specVecCap(_ v: Any?) -> CGLineCap {
    switch specString(v).trimmingCharacters(in: .whitespaces) {
    case "round": return .round
    case "square": return .square
    default: return .butt
    }
}

/// A bound `stroke-linejoin`; anything but round or bevel is SVG's default, miter.
func specVecJoin(_ v: Any?) -> CGLineJoin {
    switch specString(v).trimmingCharacters(in: .whitespaces) {
    case "round": return .round
    case "bevel": return .bevel
    default: return .miter
    }
}

/// A live region: what a `role: 'alert'` / `aria-live` block is on the web.
///
/// SwiftUI has no live region, so the emitter attaches this to such a block
/// and it posts the VoiceOver announcement a browser would have made. It speaks
/// when the region's text CHANGES (and is not empty), and an assertive region
/// also when it appears, since a `visibility:`-gated alert mounts with its
/// words already set. A redraw with the same words posts nothing, so an error
/// left on screen is said once.
///
/// `sets`: how often each state behind the words has emptied or filled
/// (spec#575). An action that clears an error and sets the same one again
/// reaches SwiftUI as unchanged text; only the count moved, by two, and the
/// region says the words again (`specLiveRefilled`). The generated view model
/// counts (`specLiveTurned`), and a region in a mounted component reads its
/// host's counts from the environment (`specLiveSets`).
///
/// Assertive is `.high` (interrupts, is not cut off); polite is `.low`, which
/// VoiceOver queues behind whatever it is saying, as `aria-live: polite` does.
///
/// `collapses`: the region holds only words and the emitter leaves it out of
/// the layout while they are empty (`specLiveHasWords`, #833), so it mounts
/// when they arrive. That appearance IS the change the web reports, so it
/// speaks whatever the politeness. Clearing the words unmounts it, which says
/// nothing, and the next failure mounts it fresh and speaks again.
extension View {
    func specLiveRegion(_ parts: [String], assertive: Bool, collapses: Bool = false, sets: [Int] = []) -> some View {
        modifier(SpecLiveRegion(
            text: specLiveText(parts),
            assertive: assertive,
            speaksOnAppear: assertive || collapses,
            sets: sets))
    }
}

/// A region's words as one utterance: its non-empty texts, space-joined.
func specLiveText(_ parts: [String]) -> String {
    parts.filter { !$0.isEmpty }.joined(separator: " ")
}

/// Whether a words-only live region has anything to show. While it does not,
/// the emitter does not draw it at all: an empty `Text` is a full line tall,
/// and a stack spaces any child it holds, so only an absent view takes no room.
func specLiveHasWords(_ parts: [String]) -> Bool {
    parts.contains { !$0.isEmpty }
}

/// Whether a write empties or fills a live region's word state. Empty is what
/// shows no words: nil, "", false.
func specLiveTurned(_ was: Any?, _ now: Any?) -> Bool {
    specTruthy(was) != specTruthy(now)
}

/// A view model's counts for these states, in this order; 0 for one that has
/// never turned.
func specLiveCount(_ sets: [String: Int], _ names: [String]) -> [Int] {
    names.map { sets[$0] ?? 0 }
}

/// The same for props, from the environment. A prop may stand for several of
/// the host's states.
func specLiveCount(_ sets: [String: [Int]], _ names: [String]) -> [Int] {
    names.flatMap { sets[$0] ?? [] }
}

/// Whether some source was cleared and refilled between two draws. A clear that
/// was drawn arrives as two changes of one, and so does a flag set once.
func specLiveRefilled(_ was: [Int], _ now: [Int]) -> Bool {
    was.count == now.count && zip(was, now).contains { $1 - $0 >= 2 }
}

/// How often what a mounted component's live regions read emptied or filled,
/// under `<Component>.<prop>` (spec#575). Set by the mount site.
private struct SpecLiveSetsKey: EnvironmentKey {
    static let defaultValue: [String: [Int]] = [:]
}

extension EnvironmentValues {
    var specLiveSets: [String: [Int]] {
        get { self[SpecLiveSetsKey.self] }
        set { self[SpecLiveSetsKey.self] = newValue }
    }
}

/// `SPEC_LIVE_REGION_PROBE=1` in the launch environment makes every region
/// that has spoken carry a 1-pt element `spec-live-region` whose label is the
/// last thing it announced and whose value is its politeness and how many
/// times those words have been announced ("assertive 2"). XCUITest cannot
/// hear VoiceOver, so this is how a UI test proves the post ran with the words.
///
/// The count is per WORDS and process-wide, not per view: a collapsing region
/// unmounts when its words clear and mounts fresh on the next failure, and a
/// count kept in the region's own @State restarted at 1 each time, so a
/// repeated error that WAS said again read "assertive 1" (Vector I-411).
let specLiveRegionProbe = ProcessInfo.processInfo.environment["SPEC_LIVE_REGION_PROBE"] == "1"

struct SpecLiveRegion: ViewModifier {
    let text: String
    let assertive: Bool
    let speaksOnAppear: Bool
    let sets: [Int]
    @State private var spoken = ""
    @State private var times = 0
    @State private var again: Task<Void, Never>?

    /// Watched as one value: a first error changes both and is said once.
    private struct Heard: Equatable {
        let text: String
        let sets: [Int]
    }

    func body(content: Content) -> some View {
        content
            .onAppear { if speaksOnAppear { announce(text) } }
            .onChange(of: Heard(text: text, sets: sets)) { was, now in
                again?.cancel()
                if was.text != now.text { announce(now.text) }
                else if specLiveRefilled(was.sets, now.sets) { sayAgain(now.text) }
            }
            .onDisappear { again?.cancel() }
            .overlay(alignment: .topLeading) {
                if specLiveRegionProbe && !spoken.isEmpty {
                    Rectangle()
                        .fill(Color.white.opacity(0.001))
                        .frame(width: 1, height: 1)
                        .allowsHitTesting(false)
                        .accessibilityElement()
                        .accessibilityIdentifier("spec-live-region")
                        .accessibilityLabel(spoken)
                        .accessibilityValue("\(assertive ? "assertive" : "polite") \(times)")
                }
            }
    }

    /// A beat late: a component that shows a prop through its own state
    /// (ErrorLine) draws the new words one update after the counts, and that
    /// change cancels this, so a different error is not preceded by the old one.
    private func sayAgain(_ words: String) {
        guard !words.isEmpty else { return }
        again = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(100))
            if Task.isCancelled { return }
            announce(words)
        }
    }

    private func announce(_ words: String) {
        guard !words.isEmpty else { return }
        var said = AttributedString(words)
        said.accessibilitySpeechAnnouncementPriority = assertive ? .high : .low
        AccessibilityNotification.Announcement(said).post()
        if specLiveRegionProbe { spoken = words; times = SpecLiveRegionProbeCount.bump(words) }
    }
}

/// How many times each set of words has been announced, for the probe above.
@MainActor
enum SpecLiveRegionProbeCount {
    private static var said: [String: Int] = [:]
    static func bump(_ words: String) -> Int {
        let n = (said[words] ?? 0) + 1
        said[words] = n
        return n
    }
}

// MARK: - Animation presets (`animation: "wave"` and friends)

/// The four built-in `animation:` presets, the iOS half of the web's
/// spec-pulse / spec-wave / spec-spin / spec-fade-in keyframes (ir-to-js
/// ANIMATION_PRESETS, same durations). Before this the emitter dropped every
/// `animation:`, so a loading skeleton's shimmer stood still (Vector #1281).
/// A name that is not a preset (an app's own keyframes, which live in the
/// web's CSS where the emitter cannot read them) leaves the view as it is; the
/// build warns at its line.
/// Accepts the bare preset (`wave`) or the web's long form
/// (`spec-wave 1.5s ease-in-out infinite`).
func specAnimationPreset(_ raw: Any?) -> String {
    let s = (_unwrapOptional(raw) as? String ?? "").trimmingCharacters(in: .whitespaces)
    var name = s.split(separator: " ").first.map(String.init) ?? ""
    if name.hasPrefix("spec-") { name = String(name.dropFirst(5)) }
    return ["pulse", "wave", "spin", "fade-in"].contains(name) ? name : ""
}

/// translateX(-100%) → translateX(100%) of the view's OWN width, which a
/// GeometryEffect is handed and a plain `.offset` is not.
struct SpecWaveEffect: GeometryEffect {
    var phase: CGFloat
    var animatableData: CGFloat {
        get { phase }
        set { phase = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: phase * size.width, y: 0))
    }
}

struct SpecAnimationModifier: ViewModifier {
    let preset: String
    @State private var shown = false
    // A loading shimmer or pulse is decoration: with Reduce Motion on it
    // stands still (Vector #1287). A spin is a busy indicator and keeps
    // turning, as the system's own ProgressView does, slowed to one turn per
    // 2.4 s as the web's reduced-motion rule does (Vector #2599).
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // The repeating presets read their phase off the clock (TimelineView),
    // not off a state flipped inside withAnimation(.repeatForever): measured
    // on the flight school Today card, that version parked the shimmer at its
    // first frame and never moved, because the emitted tree re-renders around
    // it and the repeating transaction did not survive.
    func body(content: Content) -> some View {
        // A held wave parks off its clipped box (phase -1), so the Skeleton is
        // a plain grey block, as the web's reduced-motion rule does (#2261).
        switch reduceMotion && (preset == "wave" || preset == "pulse") ? (preset == "wave" ? "held-wave" : "") : preset {
        case "held-wave":
            content.modifier(SpecWaveEffect(phase: -1))
        case "wave", "pulse", "spin":
            TimelineView(.animation) { ctx in
                let t = ctx.date.timeIntervalSinceReferenceDate
                switch preset {
                case "wave":
                    content.modifier(SpecWaveEffect(phase: CGFloat(specEaseInOut(specCycle(t, 1.5)) * 2 - 1)))
                case "pulse":
                    // 1 → 0.5 → 1 over 1.5 s, eased each way.
                    let p = specCycle(t, 1.5)
                    content.opacity(1 - 0.5 * specEaseInOut(p < 0.5 ? p * 2 : (1 - p) * 2))
                default:
                    content.rotationEffect(.degrees(specCycle(t, reduceMotion ? 2.4 : 1) * 360))
                }
            }
        case "fade-in":
            content
                .opacity(shown ? 1 : 0)
                .onAppear { withAnimation(.easeOut(duration: 0.3)) { shown = true } }
        default:
            content
        }
    }
}

/// Where `t` is in a cycle of `period` seconds, 0 ..< 1.
func specCycle(_ t: TimeInterval, _ period: Double) -> Double {
    (t.truncatingRemainder(dividingBy: period)) / period
}

/// CSS `ease-in-out`, near enough: a symmetric quadratic.
func specEaseInOut(_ p: Double) -> Double {
    p < 0.5 ? 2 * p * p : 1 - pow(-2 * p + 2, 2) / 2
}

extension View {
    /// `animation:` on a block; the emitter passes the static preset or the
    /// bound value, and anything that is not a preset is a no-op.
    func specAnimation(_ value: Any?) -> some View {
        modifier(SpecAnimationModifier(preset: specAnimationPreset(value)))
    }
}

// MARK: - transform: and transition: on a block (I-10618)

/// A CSS `transform` as numbers SwiftUI can ease between: seven for each
/// function (x and y in points, x and y as a share of the box, x and y scale
/// less one, degrees), all 0 for a function that does nothing. A missing
/// function reads as zeros, so `none` eases to and from any list, as in CSS.
struct SpecTransformVector: VectorArithmetic {
    static let width = 7
    var n: [Double] = []

    static var zero: SpecTransformVector { SpecTransformVector() }
    private static func zip(_ a: SpecTransformVector, _ b: SpecTransformVector, _ f: (Double, Double) -> Double) -> SpecTransformVector {
        SpecTransformVector(n: (0..<max(a.n.count, b.n.count)).map {
            f($0 < a.n.count ? a.n[$0] : 0, $0 < b.n.count ? b.n[$0] : 0)
        })
    }
    static func + (a: SpecTransformVector, b: SpecTransformVector) -> SpecTransformVector { zip(a, b, +) }
    static func - (a: SpecTransformVector, b: SpecTransformVector) -> SpecTransformVector { zip(a, b, -) }
    static func == (a: SpecTransformVector, b: SpecTransformVector) -> Bool { (a - b).n.allSatisfy { $0 == 0 } }
    mutating func scale(by rhs: Double) { n = n.map { $0 * rhs } }
    var magnitudeSquared: Double { n.reduce(0) { $0 + $1 * $1 } }

    /// The matrix for a box of `size`: the functions apply right to left, about its centre.
    func matrix(_ size: CGSize) -> CGAffineTransform {
        // A zero scale has no inverse, and SwiftUI then draws the view at full size.
        func factor(_ less1: Double) -> Double { abs(1 + less1) < 0.0001 ? 0.0001 : 1 + less1 }
        var m = CGAffineTransform(translationX: -size.width / 2, y: -size.height / 2)
        for i in stride(from: n.count - Self.width, through: 0, by: -Self.width) {
            m = m
                .concatenating(CGAffineTransform(scaleX: factor(n[i + 4]), y: factor(n[i + 5])))
                .concatenating(CGAffineTransform(rotationAngle: n[i + 6] * .pi / 180))
                .concatenating(CGAffineTransform(translationX: n[i] + n[i + 2] * size.width, y: n[i + 1] + n[i + 3] * size.height))
        }
        return m.concatenating(CGAffineTransform(translationX: size.width / 2, y: size.height / 2))
    }
}

/// Reads a CSS `transform` made of translate, translateX/Y, scale, scaleX/Y and
/// rotate, any number in a row. `none`, an empty value, or a list with anything
/// else in it leaves the box where it is; the build warns at the line of one it
/// can see (native-motion.ts holds the same list).
func specTransformVector(_ raw: Any?) -> SpecTransformVector {
    var rest = Substring((_unwrapOptional(raw) as? String ?? "").trimmingCharacters(in: .whitespaces))
    var out = SpecTransformVector()
    // (points, share of the box)
    func length(_ s: String) -> (Double, Double)? {
        if s.hasSuffix("%") { return Double(s.dropLast()).map { (0, $0 / 100) } }
        if s.lowercased().hasSuffix("px") { return Double(s.dropLast(2)).map { ($0, 0) } }
        return Double(s) == 0 ? (0, 0) : nil
    }
    func factor(_ s: String) -> Double? { s.hasSuffix("%") ? Double(s.dropLast()).map { $0 / 100 } : Double(s) }
    func degrees(_ s: String) -> Double? {
        let s = s.lowercased()
        for (unit, each) in [("deg", 1.0), ("grad", 0.9), ("rad", 180 / Double.pi), ("turn", 360)] where s.hasSuffix(unit) {
            return Double(s.dropLast(unit.count)).map { $0 * each }
        }
        return Double(s) == 0 ? 0 : nil
    }
    while !rest.isEmpty {
        guard let open = rest.firstIndex(of: "("), let close = rest.firstIndex(of: ")"), open < close else { return .zero }
        let args = rest[rest.index(after: open)..<close].split(separator: ",", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        let first = args[0], second = args.count > 1 ? args[1] : nil
        var f = [Double](repeating: 0, count: SpecTransformVector.width)
        let name = String(rest[..<open])
        guard args.count == 1 || (args.count == 2 && (name == "translate" || name == "scale")) else { return .zero }
        switch name {
        case "translate", "translateX":
            guard let x = length(first), let y = length(second ?? "0") else { return .zero }
            (f[0], f[2], f[1], f[3]) = (x.0, x.1, y.0, y.1)
        case "translateY":
            guard let y = length(first) else { return .zero }
            (f[1], f[3]) = y
        case "scale":
            guard let x = factor(first), let y = factor(second ?? first) else { return .zero }
            (f[4], f[5]) = (x - 1, y - 1)
        case "scaleX":
            guard let x = factor(first) else { return .zero }
            f[4] = x - 1
        case "scaleY":
            guard let y = factor(first) else { return .zero }
            f[5] = y - 1
        case "rotate":
            guard let a = degrees(first) else { return .zero }
            f[6] = a
        default:
            return .zero
        }
        out.n += f
        rest = rest[rest.index(after: close)...].drop { $0 == " " || $0 == "\n" || $0 == "\t" }
    }
    return out
}

/// How one property eases under a `transition:`: seconds, and the CSS curve's two control points.
struct SpecTransitionTiming: Equatable {
    var duration: Double
    var delay: Double
    var curve: [Double]

    var animation: Animation {
        .timingCurve(curve[0], curve[1], curve[2], curve[3], duration: duration).delay(delay)
    }
}

/// Reads what a CSS `transition` says about `property`, from its last entry
/// naming it or `all`. Nil when it does not ease it: another property, `none`,
/// no duration and no delay, or an entry it cannot read.
func specTransitionTiming(_ raw: Any?, _ property: String) -> SpecTransitionTiming? {
    let curves: [String: [Double]] = [
        "ease": [0.25, 0.1, 0.25, 1], "ease-in": [0.42, 0, 1, 1], "ease-out": [0, 0, 0.58, 1],
        "ease-in-out": [0.42, 0, 0.58, 1], "linear": [0, 0, 1, 1],
    ]
    var found: SpecTransitionTiming?
    var depth = 0
    // Commas and spaces inside cubic-bezier(…) are its own.
    let entries = (_unwrapOptional(raw) as? String ?? "").lowercased().split { c in
        if c == "(" { depth += 1 } else if c == ")" { depth -= 1 }
        return c == "," && depth == 0
    }
    for entry in entries {
        var name: String?, times: [Double] = [], curve = curves["ease"]!, readable = true
        let words = entry.split { c in
            if c == "(" { depth += 1 } else if c == ")" { depth -= 1 }
            return c.isWhitespace && depth == 0
        }.map(String.init)
        for word in words {
            if let c = curves[word] {
                curve = c
            } else if word.hasPrefix("cubic-bezier("), word.hasSuffix(")") {
                let p = word.dropFirst(13).dropLast().split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
                if p.count == 4 { curve = p } else { readable = false }
            } else if word.hasSuffix("ms"), let t = Double(word.dropLast(2)) {
                times.append(t / 1000)
            } else if word.hasSuffix("s"), let t = Double(word.dropLast()) {
                times.append(t)
            } else if name == nil, !word.contains("(") {
                name = word
            } else {
                readable = false
            }
        }
        guard name == nil || name == "all" || name == property else { continue }
        let duration = max(0, times.first ?? 0), delay = times.count > 1 ? times[1] : 0
        found = readable && duration + delay > 0 ? SpecTransitionTiming(duration: duration, delay: delay, curve: curve) : nil
    }
    return found
}

/// Draws the view moved, scaled and turned by a transform, with its taps. Its room in the layout stays.
struct SpecTransformEffect: GeometryEffect {
    var vector: SpecTransformVector
    var animatableData: SpecTransformVector {
        get { vector }
        set { vector = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(vector.matrix(size))
    }
}

/// A bound `transform:` / `opacity:` under a `transition:`. Each eased value is
/// drawn from its own state, moved inside withAnimation when the target
/// changes, so the transition eases that property alone: `.animation(_:value:)`
/// would ease everything inside the block that changed with it. With Reduce
/// Motion on nothing eases, as the web's reduced-motion rule does.
struct SpecMotionModifier: ViewModifier {
    let transform: SpecTransformVector
    let opacity: Double
    let transition: String
    @State private var shownTransform: SpecTransformVector?
    @State private var shownOpacity: Double?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let move = reduceMotion ? nil : specTransitionTiming(transition, "transform")
        let fade = reduceMotion ? nil : specTransitionTiming(transition, "opacity")
        content
            .opacity(fade == nil ? opacity : (shownOpacity ?? opacity))
            .modifier(SpecTransformEffect(vector: move == nil ? transform : (shownTransform ?? transform)))
            .onAppear {
                shownTransform = transform
                shownOpacity = opacity
            }
            .onChange(of: transform) { _, now in
                withAnimation(move?.animation) { shownTransform = now }
            }
            .onChange(of: opacity) { _, now in
                withAnimation(fade?.animation) { shownOpacity = now }
            }
    }
}

extension View {
    /// `transform:` on a block.
    func specTransform(_ value: Any?) -> some View {
        modifier(SpecTransformEffect(vector: specTransformVector(value)))
    }

    /// `transition:` on a block whose `transform:` or `opacity:` is bound.
    func specMotion(transform: Any? = nil, opacity: CGFloat = 1, transition: Any?) -> some View {
        modifier(SpecMotionModifier(transform: specTransformVector(transform), opacity: Double(opacity),
                                    transition: _unwrapOptional(transition) as? String ?? ""))
    }
}

// MARK: - Bound aria-label

extension View {
    /// A bound `aria-label:`: the view is named only while the value has
    /// words. nil or "" leaves the view's own words as its name, which is
    /// what the web does when an aria-label binds to null.
    @ViewBuilder
    func specAriaLabel(_ value: Any?) -> some View {
        let s = specString(value)
        if s.isEmpty { self } else { self.accessibilityLabel(s) }
    }
}

// ── Bound justify (Vector I-612) ─────────────────────────────────────────
// `layout: horizontal, justify: <expression>` lowers to Spacers gated on
// these, so the arrangement follows the value. The value may be a Spec word
// (`end`, `between`) or its CSS spelling (`flex-end`, `space-between`);
// anything else packs at the start, as an unknown justify-content does.
func specJustifyCSS(_ v: Any?) -> String {
    let s = specString(_unwrapOptional(v)).trimmingCharacters(in: .whitespaces)
    let words = ["start": "flex-start", "end": "flex-end", "between": "space-between",
                 "around": "space-around", "evenly": "space-evenly"]
    return words[s] ?? s
}

func specJustifyLead(_ v: Any?) -> Bool {
    ["center", "flex-end", "space-around", "space-evenly"].contains(specJustifyCSS(v))
}

func specJustifyBetween(_ v: Any?) -> Bool {
    ["space-between", "space-around", "space-evenly"].contains(specJustifyCSS(v))
}

func specJustifyTrail(_ v: Any?) -> Bool {
    ["center", "space-around", "space-evenly"].contains(specJustifyCSS(v))
}

// ── Bound row align (Vector I-2670) ──────────────────────────────────────
// `layout: horizontal, align: <expression>` is the HStack's cross axis, read
// when the view draws. Spec words or their CSS spelling; anything else
// (center, stretch, baseline, empty) centers, as a literal one does.
func specRowAlign(_ v: Any?) -> VerticalAlignment {
    switch specString(_unwrapOptional(v)).trimmingCharacters(in: .whitespaces) {
    case "start", "flex-start": return .top
    case "end", "flex-end": return .bottom
    default: return .center
    }
}

// ── Bound column align (Vector #3055) ────────────────────────────────────
// `layout: vertical, align: <expression>` is the VStack's cross axis, read
// when the view draws. Spec words or their CSS spelling; anything else
// (start, stretch, an unknown word, empty) is leading, as the web's default
// stretch reads.
func specColumnAlign(_ v: Any?) -> HorizontalAlignment {
    switch specString(_unwrapOptional(v)).trimmingCharacters(in: .whitespaces) {
    case "center": return .center
    case "end", "flex-end": return .trailing
    default: return .leading
    }
}

// ── Bound direction and wrap (spec#214) ─────────────────────────────────
// `layout: (dir)` is a row only for "horizontal", as the web's
// `_lv === "horizontal" ? "row" : "column"`; anything else is a column.
func specIsRowDirection(_ v: Any?) -> Bool {
    specString(_unwrapOptional(v)) == "horizontal"
}

/// The align a bound-direction stack's children read for their stretch: a
/// row never stretches its children's width, so it answers "center" there.
func specBoundStackAlign(_ dir: Any?, _ align: Any?) -> String {
    specIsRowDirection(dir) ? "center" : specString(_unwrapOptional(align))
}

/// A block whose direction or wrap is BOUND (spec#214). One AnyLayout over
/// HStackLayout, VStackLayout and SpecFlowLayout, so a change of value moves
/// the same children instead of building them again: a field keeps its text
/// and focus, as the web's one element does.
///
/// KNOWN GAP: a wrapping COLUMN draws as a plain column (SpecFlowLayout wraps
/// rows only), and a wrapping row is leading-aligned with its items centered
/// in each line, whatever `align:` / `justify:` say.
struct SpecBoundStack<Content: View>: View {
    let horizontal: Bool
    let wrap: Bool
    let rowAlign: VerticalAlignment
    let columnAlign: HorizontalAlignment
    let spacing: CGFloat
    let content: Content

    init(horizontal: Bool, wrap: Bool, rowAlign: VerticalAlignment, columnAlign: HorizontalAlignment,
         spacing: CGFloat, @ViewBuilder content: () -> Content) {
        self.horizontal = horizontal
        self.wrap = wrap
        self.rowAlign = rowAlign
        self.columnAlign = columnAlign
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        let layout: AnyLayout = !horizontal
            ? AnyLayout(VStackLayout(alignment: columnAlign, spacing: spacing))
            : wrap
                ? AnyLayout(SpecFlowLayout(spacing: spacing))
                : AnyLayout(HStackLayout(alignment: rowAlign, spacing: spacing))
        layout { content }
    }
}

/// Whether a component's mount site stretches its painted root (Vector #4967).
/// The mount sets it (the parent column's stretch gate, false in a row); the
/// component's root frames itself `maxWidth: .infinity` while it holds, as
/// the web's `display: contents` host lets its root block stretch.
private struct SpecMountFillsKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var specMountFills: Bool {
        get { self[SpecMountFillsKey.self] }
        set { self[SpecMountFillsKey.self] = newValue }
    }
}

/// Whether the mount stands in a box with no `layout:`, where the web draws a
/// plain text or vertical button inline (spec#585). Set only for a component whose root
/// `match` has such a button in one arm and a card in another: the card fills
/// the box, the button stays as wide as its content.
private struct SpecMountInlineKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var specMountInline: Bool {
        get { self[SpecMountInlineKey.self] }
        set { self[SpecMountInlineKey.self] = newValue }
    }
}

/// Whether the mount is a cell of a grid that stretches its cells (spec#597):
/// the component's root then fills the row's height before its paint.
private struct SpecGridCellKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var specGridCell: Bool {
        get { self[SpecGridCellKey.self] }
        set { self[SpecGridCellKey.self] = newValue }
    }
}

/// Whether the mount is a cell of any grid, whatever its `align:` (spec#602): a
/// registry Button at the component's root then fills its column's width.
private struct SpecGridColumnKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var specGridColumn: Bool {
        get { self[SpecGridColumnKey.self] }
        set { self[SpecGridColumnKey.self] = newValue }
    }
}

// ── Bound align as stretch (Vector #3061) ────────────────────────────────
// Whether a bound `align:` stretches its children on the cross axis, as the
// web's align-items does: stretch, normal, an unset or empty value, and a
// word it ignores all leave the default, stretch. The emitter gates each
// child's `maxWidth` / `maxHeight: .infinity` on it.
func specAlignStretches(_ v: Any?) -> Bool {
    switch specString(_unwrapOptional(v)).trimmingCharacters(in: .whitespaces) {
    case "start", "flex-start", "center", "end", "flex-end", "baseline": return false
    default: return true
    }
}

// ── Bound text-transform (Vector I-2723) ─────────────────────────────────
// `text-transform: <expression>` as a `.textCase`. nil leaves the text as
// written: `none`, empty, and `capitalize` (no TextCase can say it).
func specTextCase(_ v: Any?) -> Text.Case? {
    switch specString(_unwrapOptional(v)).trimmingCharacters(in: .whitespaces).lowercased() {
    case "uppercase": return .uppercase
    case "lowercase": return .lowercase
    default: return nil
    }
}

// MARK: - on focus-in (Vector #5476, #5499)

/// A block's `on focus-in`: the handler runs when a tap lands anywhere inside
/// the block, as the web's bubbling `focusin` does when a field, a picker or a
/// date inside it takes focus. It began as a SwiftUI `simultaneousGesture`
/// tap (#5476), which only a text field let through: a compact DatePicker
/// (UIDatePicker) and a Select (Menu) keep the touch in UIKit, so tapping
/// "Date of examination" on Scan a Form opened the calendar and lit no read
/// box (#5499). So on UIKit the tap is watched from the WINDOW: a recognizer
/// there sees every touch before any control does, never cancels or delays
/// one, and never recognizes, so the field still takes the cursor and the
/// picker still opens. It counts a touch that lifts within 10 pt of where it
/// landed, inside the block's frame, on the same layer as the block (a tap
/// on a sheet or menu drawn over the block is not a tap in it).
extension View {
    func specFocusIn(_ action: @escaping () -> Void) -> some View {
        #if canImport(UIKit)
        return self.background(SpecTapWithin(action: action))
        #else
        return self.simultaneousGesture(TapGesture().onEnded { action() })
        #endif
    }
}

#if canImport(UIKit)
struct SpecTapWithin: UIViewRepresentable {
    let action: () -> Void

    func makeUIView(context: Context) -> SpecTapWithinView {
        let v = SpecTapWithinView()
        v.isUserInteractionEnabled = false
        v.backgroundColor = .clear
        v.action = action
        return v
    }

    func updateUIView(_ v: SpecTapWithinView, context: Context) { v.action = action }

    static func dismantleUIView(_ v: SpecTapWithinView, coordinator: ()) { v.detach() }
}

final class SpecTapWithinView: UIView {
    var action: (() -> Void)?
    private var recognizer: SpecTapWithinRecognizer?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        detach()
        guard let window else { return }
        let r = SpecTapWithinRecognizer(owner: self)
        window.addGestureRecognizer(r)
        recognizer = r
    }

    func detach() {
        if let r = recognizer { r.view?.removeGestureRecognizer(r) }
        recognizer = nil
    }

    /// Shown: no ancestor hidden or faded out (a kept-alive match arm).
    var isShown: Bool {
        var v: UIView? = self
        while let cur = v {
            if cur.isHidden || cur.alpha < 0.01 { return false }
            v = cur.superview
        }
        return window != nil
    }
}

/// The window's child a view lives under: the app's own screen, or the
/// transition view a sheet, popover or menu is presented in.
func specWindowLayer(_ view: UIView) -> UIView {
    var v = view
    while let s = v.superview, !(s is UIWindow) { v = s }
    return v
}

final class SpecTapWithinRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {
    weak var owner: SpecTapWithinView?
    private var start: CGPoint?

    init(owner: SpecTapWithinView) {
        self.owner = owner
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
        delegate = self
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let owner, owner.isShown, let hit = touch.view, hit.window === owner.window else { return false }
        guard owner.bounds.contains(touch.location(in: owner)) else { return false }
        if hit.isDescendant(of: owner) { return true }
        return specWindowLayer(hit) === specWindowLayer(owner)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard touches.count == 1, start == nil, let t = touches.first else { state = .failed; return }
        start = t.location(in: nil)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let start, let t = touches.first else { return }
        let p = t.location(in: nil)
        if hypot(p.x - start.x, p.y - start.y) > 10 { state = .failed }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        if let start, let t = touches.first {
            let p = t.location(in: nil)
            if hypot(p.x - start.x, p.y - start.y) <= 10 { owner?.action?() }
        }
        state = .failed
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { state = .failed }

    override func reset() { start = nil }
}
#endif

// MARK: - Anchored panels (`anchor:` on a block, I-9457)

/// One `anchor:` panel waiting to be drawn: the bounds of the element before
/// it (its anchor), where it goes, and the panel itself.
struct SpecAnchoredPanelItem: Identifiable {
    let id: UUID
    let anchor: Anchor<CGRect>
    let placement: String
    let matchWidth: Bool
    let view: AnyView
}

/// The panels a subtree holds, collected for the host above it.
struct SpecAnchoredPanelKey: PreferenceKey {
    static var defaultValue: [SpecAnchoredPanelItem] = []
    static func reduce(value: inout [SpecAnchoredPanelItem], nextValue: () -> [SpecAnchoredPanelItem]) {
        value.append(contentsOf: nextValue())
    }
}

private struct SpecInAnchorHostKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// True under a host that draws anchored panels, so one nested in it passes them up.
    var specInAnchorHost: Bool {
        get { self[SpecInAnchorHostKey.self] }
        set { self[SpecInAnchorHostKey.self] = newValue }
    }
}

/// The anchor side: hands its panel to the host as a preference keyed to this
/// view's bounds. The panel is built here, in this body, so what it reads is
/// tracked here and a change re-sends it. Nothing is added to the flow.
struct SpecAnchoredPanelModifier<Panel: View>: ViewModifier {
    let placement: String
    let matchWidth: Bool
    @ViewBuilder let panel: () -> Panel
    @State private var id = UUID()

    func body(content: Content) -> some View {
        let view = AnyView(panel())
        content.anchorPreference(key: SpecAnchoredPanelKey.self, value: .bounds) { a in
            [SpecAnchoredPanelItem(id: id, anchor: a, placement: placement, matchWidth: matchWidth, view: view)]
        }
    }
}

/// The host: draws every panel its subtree holds in an overlay over the
/// whole subtree, so a panel lies over the rows after its anchor at every
/// level (not only its own stack) and takes their taps, and a scroll view
/// between them does not clip it. The outermost host in a presentation draws;
/// one inside another passes its panels up. A sheet's content is a host of
/// its own (`root`), since a presentation does not pass preferences out.
/// Where a panel draws nothing (its `visibility:` false) nothing is there to
/// take a tap: the overlay's empty space is not hit-tested.
struct SpecAnchoredPanelHost: ViewModifier {
    let root: Bool
    @Environment(\.specInAnchorHost) private var inHost

    func body(content: Content) -> some View {
        if inHost && !root {
            content
        } else {
            content
                .environment(\.specInAnchorHost, true)
                .overlayPreferenceValue(SpecAnchoredPanelKey.self) { items in
                    GeometryReader { proxy in
                        ZStack(alignment: .topLeading) {
                            ForEach(items) { item in Self.place(item, proxy) }
                        }
                        .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                    }
                }
                .transformPreference(SpecAnchoredPanelKey.self) { $0 = [] }
        }
    }

    /// Under (`bottom`, `bottom-end`) or over (`top`, `top-end`) the anchor,
    /// 4pt off it as positionDropdown leaves it, its leading edge on the
    /// anchor's (its trailing edge for `-end`). A listbox with no width of its
    /// own is the anchor's width. It is held to the room left on that side
    /// (the keyboard takes its share of the host), and scrolls inside that.
    @ViewBuilder
    static func place(_ item: SpecAnchoredPanelItem, _ proxy: GeometryProxy) -> some View {
        let r = proxy[item.anchor]
        let gap: CGFloat = 4
        let top = item.placement == "top" || item.placement == "top-end"
        let end = item.placement.hasSuffix("-end")
        let room = max(0, top ? r.minY - gap : proxy.size.height - r.maxY - gap)
        let across = max(0, end ? r.maxX : proxy.size.width - r.minX)
        item.view
            .frame(width: item.matchWidth ? r.width : nil)
            .frame(maxHeight: room, alignment: top ? .bottom : .top)
            .fixedSize(horizontal: !item.matchWidth, vertical: false)
            .frame(width: across, height: room,
                   alignment: top ? (end ? .bottomTrailing : .bottomLeading) : (end ? .topTrailing : .topLeading))
            .offset(x: end ? 0 : r.minX, y: top ? 0 : r.maxY + gap)
    }
}

extension View {
    /// `anchor:` (I-9457): [panel] floats against this view instead of taking room after it.
    func specAnchoredPanel<P: View>(placement: String, matchWidth: Bool, @ViewBuilder panel: @escaping () -> P) -> some View {
        modifier(SpecAnchoredPanelModifier(placement: placement, matchWidth: matchWidth, panel: panel))
    }

    /// Draws the `anchor:` panels this subtree holds over it (see SpecAnchoredPanelHost).
    func specAnchoredPanelHost(root: Bool = false) -> some View {
        modifier(SpecAnchoredPanelHost(root: root))
    }
}
