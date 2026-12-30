import SwiftUI
import SpecRuntime

// Auto-generated navigation shell from @navigation.
// Do not edit: `spec build --target ios` rewrites this file on every build.
// The app entry (SpectestApp.swift) is the app's own and shows AdaptiveRootView().

// MARK: - Navigation Model

enum NavDestination: String, CaseIterable, Identifiable {
  case dashboard, analytics
  case detail, create, wizard
  case datagrid, editgrid, categories
  case team
  case activity, notifications
  case perfgrid, perfsignals, reactivityperf
  case themepreview
  case charts, drag, formdemo, routing, mobiledemo, layouts
  case featuretest
  case settings

  var id: String { rawValue }

  var title: String {
    switch self {
    case .dashboard: return "Dashboard"
    case .analytics: return "Analytics"
    case .detail: return "Task Detail"
    case .create: return "Create Task"
    case .wizard: return "Task Wizard"
    case .datagrid: return "Product Catalog"
    case .editgrid: return "Editable Grid"
    case .categories: return "Categories"
    case .team: return "Team"
    case .activity: return "Activity"
    case .notifications: return "Notifications"
    case .perfgrid: return "Grid 10K"
    case .perfsignals: return "Signal Test"
    case .reactivityperf: return "Reactivity Perf"
    case .themepreview: return "Theme Preview"
    case .charts: return "Charts"
    case .drag: return "Drag & Drop"
    case .formdemo: return "Form Validation"
    case .routing: return "Routing"
    case .mobiledemo: return "Mobile Demo"
    case .layouts: return "Layout Packages"
    case .featuretest: return "Feature Test (P1-P8)"
    case .settings: return "Settings"
    }
  }

  var icon: String {
    switch self {
    case .dashboard: return "house.fill"
    case .analytics: return "chart.bar.fill"
    case .detail: return "eye.fill"
    case .create: return "plus.circle.fill"
    case .wizard: return "list.bullet.clipboard.fill"
    case .datagrid: return "tablecells.fill"
    case .editgrid: return "pencil.and.list.clipboard"
    case .categories: return "list.bullet.clipboard.fill"
    case .team: return "person.2.fill"
    case .activity: return "clock.fill"
    case .notifications: return "bell.fill"
    case .perfgrid: return "bolt.fill"
    case .perfsignals: return "waveform.path.ecg"
    case .reactivityperf: return "bolt.fill"
    case .themepreview: return "paintpalette.fill"
    case .charts: return "chart.bar.fill"
    case .drag: return "tablecells.fill"
    case .formdemo: return "pencil.and.list.clipboard"
    case .routing: return "arrow.triangle.branch"
    case .mobiledemo: return "iphone"
    case .layouts: return "tablecells.fill"
    case .featuretest: return "checkmark.seal.fill"
    case .settings: return "gearshape.fill"
    }
  }

  static var sections: [(heading: String, items: [NavDestination])] {
    [
      ("Overview", [.dashboard, .analytics]),
      ("Tasks", [.detail, .create, .wizard]),
      ("Data", [.datagrid, .editgrid, .categories]),
      ("People", [.team]),
      ("Monitoring", [.activity, .notifications]),
      ("Performance", [.perfgrid, .perfsignals, .reactivityperf]),
      ("Design", [.themepreview]),
      ("Components", [.charts, .drag, .formdemo, .routing, .mobiledemo, .layouts]),
      ("Testing", [.featuretest]),
      ("System", [.settings]),
    ]
  }
}

// MARK: - Routes

/// A screen navigate() pushed: the @router route it matched and the route
/// values it was pushed with, which its view keeps reading after the next push.
struct SpecRoutePage: Hashable {
  let id = UUID()
  let route: Int
  let path: String
  let params: Any
  let query: Any
  /// SpecRouteStore.depth once this screen was shown.
  let depth: Int
  /// The depth of the screen under it: Back returns the store there, past any
  /// navigate() in between that matched no route and so showed no screen.
  let below: Int
  static func == (a: SpecRoutePage, b: SpecRoutePage) -> Bool { a.id == b.id }
  func hash(into h: inout Hasher) { h.combine(id) }
}

/// What a navigation stack holds: a page from the More list, or a pushed route.
enum SpecNavItem: Hashable {
  case page(NavDestination)
  case route(SpecRoutePage)
}

enum SpecNavRoutes {
  /// Every @router's routes in source order. The first match wins.
  static let table: [(String, [String])] = [
    ("^\\/$", []),  // 0: '/' -> RouterHome
    ("^\\/about$", []),  // 1: '/about' -> RouterAbout
    ("^\\/users\\/([^/]+)$", ["id"]),  // 2: '/users/:id' -> RouterUser
  ]
  /// The `/` routes: the stack root, so navigating to one pops to it.
  static let roots: Set<Int> = [0]
  /// Routes whose target has no iOS view: they match, and push nothing.
  static let noScreen: Set<Int> = []

  /// The first route matching a bare path, with what its `:name`s captured.
  static func match(_ path: String) -> (route: Int, params: [String: Any])? {
    let ns = path as NSString
    for (i, (pattern, names)) in table.enumerated() {
      guard let re = try? NSRegularExpression(pattern: pattern),
            let m = re.firstMatch(in: path, range: NSRange(location: 0, length: ns.length)) else { continue }
      var params: [String: Any] = [:]
      for (j, name) in names.enumerated() where j + 1 < m.numberOfRanges {
        let r = m.range(at: j + 1)
        if r.location != NSNotFound { params[name] = ns.substring(with: r) }
      }
      return (i, params)
    }
    return nil
  }
}

/// A pushed route's screen: its target view, given the route's props.
struct SpecRouteView: View {
  let page: SpecRoutePage

  var body: some View {
    ScrollView {
      screen
        .padding(.horizontal)
        .padding(.bottom, 20)
        .specPaneContent()
    }
    .navigationBarTitleDisplayMode(.inline)
  }

  @ViewBuilder
  private var screen: some View {
    switch page.route {
    case 1:
      RouterAboutView()
    case 2:
      let _routeParams: Any = page.params
      RouterUserView(userId: specGet(_routeParams, "id"))
    default:
      EmptyView()
    }
  }
}

/// Each NavigationStack's screens, kept in step with SpecRouteStore.
@MainActor
@Observable
final class SpecNavRouter {
  /// The screens above each stack's root, by the tab or sidebar page showing it.
  var stacks: [String: [SpecNavItem]] = [:]
  /// The stack a push goes on: the visible tab, or the sidebar page on iPad.
  var visible = ""
  /// Each stack root's depth in the store: 0, or where a `/` route last popped to it.
  var rootDepth: [String: Int] = [:]

  /// A tab or sidebar page came up. With no screen pushed on it, its root
  /// is the store's route now: the store's history is one for every tab.
  func show(_ key: String) {
    visible = key
    let pushed = (stacks[key] ?? []).contains { if case .route = $0 { return true } else { return false } }
    if !pushed { rootDepth[key] = SpecRouteStore.shared.depth }
  }

  func path(_ key: String) -> Binding<[SpecNavItem]> {
    Binding(get: { self.stacks[key] ?? [] }, set: { self.stackSet(key, $0) })
  }

  /// The stack changed itself: a More row pushed a page, or the native Back or
  /// edge swipe popped. The store goes back to the route of the screen now on top.
  private func stackSet(_ key: String, _ items: [SpecNavItem]) {
    let old = stacks[key] ?? []
    stacks[key] = items
    guard items.count < old.count else { return }
    for case .route(let page) in old[items.count...] {
      let store = SpecRouteStore.shared
      while store.depth > page.below, store.back() {}
      return
    }
  }

  /// SpecRouteStore changed: a navigate(), a navigateReplace() or a back().
  func storeChanged() {
    let store = SpecRouteStore.shared
    // iPad with no page selected shows no stack, so nothing is pushed.
    guard !visible.isEmpty else { return }
    var items = stacks[visible] ?? []
    // The store went below this root (a back() from code past it): the root is there now.
    if let root = rootDepth[visible], root > store.depth { rootDepth[visible] = store.depth }
    switch store.lastChange {
    case .back?:
      // A back() from code, or the ones a native Back made: drop each screen
      // past the store's route. After a native Back there is none left.
      while case .route(let top)? = items.last, top.depth > store.depth { items.removeLast() }
    case .push?, .replace?:
      let path = specString(store.path)
      // A path no route matches shows no screen, as the web's router shows none.
      guard let m = SpecNavRoutes.match(path), !SpecNavRoutes.noScreen.contains(m.route) else { return }
      if SpecNavRoutes.roots.contains(m.route) {
        // `/` is the root: the More list too, on the More tab.
        items = []
        rootDepth[visible] = store.depth
      } else {
        // A screen at or past the store's depth is a route the store no longer holds:
        // the one a replace swaps, or one a back() in the same handler left behind.
        // After a navigate() no route matched, the replaced route had no screen,
        // so the new one goes on top and Back returns to the screen under it.
        while case .route(let top)? = items.last, top.depth >= store.depth { items.removeLast() }
        let under = items.last { if case .route = $0 { return true } else { return false } }
        var below = min(rootDepth[visible] ?? 0, store.depth - 1)
        if case .route(let p)? = under { below = p.depth }
        items.append(.route(SpecRoutePage(route: m.route, path: path, params: m.params, query: store.query, depth: store.depth, below: below)))
      }
    case nil:
      return
    }
    stacks[visible] = items
  }
}

extension View {
  /// The screens a stack pushes: a More-list page or a route.
  func specNavDestinations() -> some View {
    navigationDestination(for: SpecNavItem.self) { item in
      switch item {
      case .page(let dest): ContentDestinationView(destination: dest)
      case .route(let page): SpecRouteView(page: page)
      }
    }
  }
}

// MARK: - Content View

struct ContentDestinationView: View {
  let destination: NavDestination
  @State private var showThemeDrawer = false

  var body: some View {
    ScrollView {
      destinationContent
        .padding(.horizontal)
        .padding(.bottom, 20)
        .specPaneContent()
    }
    .navigationTitle(destination.title)
    .navigationBarTitleDisplayMode(.large)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        Button {
          showThemeDrawer = true
        } label: {
          Image(systemName: "paintpalette")
        }
      }
    }
    .sheet(isPresented: $showThemeDrawer) {
      NavigationStack {
        ScrollView {
          SpecThemePickerView()
            .padding()
            .specPaneContent()
        }
        .navigationTitle("Theme")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .topBarTrailing) {
            Button("Done") { showThemeDrawer = false }
          }
        }
      }
      .presentationDetents([.medium, .large])
    }
  }

  @ViewBuilder
  private var destinationContent: some View {
    switch destination {
    case .dashboard: DashboardHomeView()
    case .analytics: AnalyticsViewView()
    case .detail: TaskDetailView()
    case .create: TaskFormView()
    case .wizard: TaskWizardView()
    case .datagrid: DataGridDemoView()
    case .editgrid: EditableGridDemoView()
    case .categories: TreeDemoView()
    case .team: TeamDirectoryView()
    case .activity: ActivityFeedView()
    case .notifications: NotificationsPanelView()
    case .perfgrid: PerfGridView()
    case .perfsignals: PerfSignalsView()
    case .reactivityperf: ReactivityPerfView()
    case .themepreview: ThemePreviewView()
    case .charts: ChartDemoView()
    case .drag: DragDemoView()
    case .formdemo: FormDemoView()
    case .routing: RoutingDemoView()
    case .mobiledemo: MobileDemoView()
    case .layouts: LayoutsDemoView()
    case .featuretest: FeatureTestView()
    case .settings: SettingsPanelView()
    }
  }
}

// MARK: - Sidebar

struct SidebarListView: View {
  @Binding var selection: NavDestination?

  var body: some View {
    List(selection: $selection) {
      ForEach(NavDestination.sections, id: \.heading) { section in
        Section(section.heading) {
          ForEach(section.items) { item in
            Label(item.title, systemImage: item.icon).tag(item)
          }
        }
      }
    }
    .navigationTitle("Spectest")
  }
}

// MARK: - Tab Items

enum TabItem: String, CaseIterable {
  case dashboard, team, activity, notifications, more

  var destination: NavDestination? {
    switch self {
    case .dashboard: return .dashboard
    case .team: return .team
    case .activity: return .activity
    case .notifications: return .notifications
    case .more: return nil
    }
  }

  var title: String {
    switch self {
    case .dashboard: return "Dashboard"
    case .team: return "Team"
    case .activity: return "Activity"
    case .notifications: return "Notifications"
    case .more: return "More"
    }
  }

  var icon: String {
    switch self {
    case .dashboard: return "house.fill"
    case .team: return "person.2.fill"
    case .activity: return "clock.fill"
    case .notifications: return "bell.fill"
    case .more: return "ellipsis.circle.fill"
    }
  }
}

// MARK: - More Destinations

private let moreDestinations: [NavDestination] = [
  .analytics,
  .detail,
  .create,
  .wizard,
  .datagrid,
  .editgrid,
  .categories,
  .perfgrid,
  .perfsignals,
  .reactivityperf,
  .themepreview,
  .charts,
  .drag,
  .formdemo,
  .routing,
  .mobiledemo,
  .layouts,
  .featuretest,
  .settings,
]

// MARK: - Adaptive Root

struct AdaptiveRootView: View {
  @Environment(\.horizontalSizeClass) private var sizeClass
  @State private var sidebarSelection: NavDestination? = .dashboard
  @State private var selectedTab: TabItem = .dashboard
  @State private var router = SpecNavRouter()

  /// The stack a navigate() pushes on: the detail column on iPad, else the tab.
  private var visibleStack: String {
    sizeClass == .regular ? (sidebarSelection?.rawValue ?? "") : selectedTab.rawValue
  }

  var body: some View {
    Group {
      if sizeClass == .regular {
        NavigationSplitView {
          SidebarListView(selection: $sidebarSelection)
        } detail: {
          if let dest = sidebarSelection {
            NavigationStack(path: router.path(dest.rawValue)) {
              ContentDestinationView(destination: dest)
                .specNavDestinations()
            }
            .id(dest)
          } else {
            ContentUnavailableView("Select a page", systemImage: "sidebar.left", description: Text("Choose from the sidebar"))
          }
        }
      } else {
        TabView(selection: $selectedTab) {
          ForEach(TabItem.allCases, id: \.self) { tab in
            NavigationStack(path: router.path(tab.rawValue)) {
              Group {
                if let dest = tab.destination {
                  ContentDestinationView(destination: dest)
                } else {
                  List {
                    ForEach(moreDestinations) { dest in
                      NavigationLink(value: SpecNavItem.page(dest)) {
                        Label(dest.title, systemImage: dest.icon)
                      }
                    }
                  }
                  .navigationTitle("More")
                }
              }
              .specNavDestinations()
            }
            .tabItem {
              Label(tab.title, systemImage: tab.icon)
            }
            .tag(tab)
          }
        }
      }
    }
    .onAppear {
      router.show(visibleStack)
      // A page that navigates before any @router view is made still gets its params.
      if SpecRouteStore.shared.routes.isEmpty { SpecRouteStore.shared.routes = SpecNavRoutes.table }
    }
    .onChange(of: visibleStack) { _, key in router.show(key) }
    .onChange(of: SpecRouteStore.shared.revision) { _, _ in router.storeChanged() }
  }
}
