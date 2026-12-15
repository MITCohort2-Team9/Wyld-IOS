import SwiftUI

// The app entry point. Creates the shared app data and shows ContentView.
@main struct MyApp: App {
    @State private var appState = AppState()
    // Name, photo and interests shown on the Profile.
    @State private var profile = UserProfile()
    // Active Trek / After Trek services (Wyld-Active-Trek module).
    @State private var trekEnvironment: AppEnvironment

    init() {
        // Loads the onboarding fonts.
        FontRegistrar.registerBundledFonts()
        // Loads the Jersey 10 pixel font used on completed tickets.
        AppFonts.register()
        // Trails for every trek in the app: mapped ones plus GPS-only ones (WyldTrailCatalog).
        _trekEnvironment = State(initialValue: AppEnvironment(trails: WyldTrailCatalog()))
        Self.applyTypefaceToSystemBars()
    }

    /// UIKit draws navigation bars, tab labels, segmented controls and search fields;
    /// give them the one WYLD typeface too.
    private static func applyTypefaceToSystemBars() {
        let nav = UINavigationBarAppearance()
        nav.configureWithDefaultBackground()
        nav.titleTextAttributes = [.font: NewspaperFont.uiFont(18)]
        nav.largeTitleTextAttributes = [.font: NewspaperFont.uiFont(36)]
        let button = UIBarButtonItemAppearance()
        button.normal.titleTextAttributes = [.font: NewspaperFont.uiFont(17)]
        nav.buttonAppearance = button
        nav.backButtonAppearance = button
        nav.doneButtonAppearance = button
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        let navEdge = UINavigationBarAppearance()
        navEdge.configureWithTransparentBackground()
        navEdge.titleTextAttributes = nav.titleTextAttributes
        navEdge.largeTitleTextAttributes = nav.largeTitleTextAttributes
        navEdge.buttonAppearance = button
        navEdge.backButtonAppearance = button
        navEdge.doneButtonAppearance = button
        UINavigationBar.appearance().scrollEdgeAppearance = navEdge

        UITabBarItem.appearance().setTitleTextAttributes([.font: NewspaperFont.uiFont(11)], for: .normal)
        UITabBarItem.appearance().setTitleTextAttributes([.font: NewspaperFont.uiFont(11)], for: .selected)
        let tab = UITabBarAppearance()
        tab.configureWithDefaultBackground()
        for layout in [tab.stackedLayoutAppearance, tab.inlineLayoutAppearance, tab.compactInlineLayoutAppearance] {
            layout.normal.titleTextAttributes = [.font: NewspaperFont.uiFont(11)]
            layout.selected.titleTextAttributes = [.font: NewspaperFont.uiFont(11)]
        }
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
        UISegmentedControl.appearance().setTitleTextAttributes([.font: NewspaperFont.uiFont(14)], for: .normal)
        UISegmentedControl.appearance().setTitleTextAttributes([.font: NewspaperFont.uiFont(14)], for: .selected)
        UITextField.appearance(whenContainedInInstancesOf: [UISearchBar.self]).font = NewspaperFont.uiFont(17)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                // Default for any text that doesn't set its own font.
                .font(NewspaperFont.font(.body))
                .environment(appState)
                .environment(profile)
                .environment(trekEnvironment)
        }
    }
}
