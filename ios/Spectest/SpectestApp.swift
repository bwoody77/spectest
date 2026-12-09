import SwiftUI

// The app's own entry: `spec build --target ios` writes it only when it is
// missing and never overwrites it. The nav shell (NavDestination through
// AdaptiveRootView) is generated into Views/NavShell.swift on every build;
// scripts/check-ios-emit.mjs fails when that copy is stale (rule 67).

@main
struct SpectestApp: App {
  init() {
    SpecThemeRegistry.registerAll()
    SpecThemeRegistry.loadSavedTheme()
    // Set the dev server address for physical devices.
    // On simulator, localhost works automatically.
    #if !targetEnvironment(simulator)
    SpecBaseURL.override = "http://172.20.10.2"
    #endif
  }

  var body: some Scene {
    WindowGroup {
      AdaptiveRootView()
        .preferredColorScheme(.light) // Theme tokens are light-mode hex; force light until dark-mode variants land
    }
  }
}
