import SwiftUI

// The main tab bar: Discover, My Journey and Community together, and Explore as the separate
// circle. Tapping Explore expands the circle into a search field at the bottom and folds the
// three tabs into one round button that returns to the tab you came from (as in Apple Music).
// Each tab keeps its own navigation and state.
struct RootTabView: View {
    @Environment(AppState.self) private var appState
    // Explore's store lives here so the tab bar's search field can drive Explore's search.
    @State private var explore = ExploreStore()

    var body: some View {
        @Bindable var appState = appState
        TabView(selection: $appState.tab) {
            Tab("Discover", systemImage: WYLDIcon.tabDiscover.sfSymbol, value: AppTab.discover) {
                DiscoverView()
            }
            Tab("My Journey", systemImage: WYLDIcon.tabMyJourney.sfSymbol, value: AppTab.myJourney) {
                MyJourneyView()
            }
            Tab("Community", systemImage: WYLDIcon.tabCommunity.sfSymbol, value: AppTab.community) {
                PlaceholderTabView(title: "Community")
            }
            // The separate circle at the trailing end of the bar (iOS 27 prominent tab).
            Tab("Explore", systemImage: "magnifyingglass", value: AppTab.search, role: .prominent) {
                ExploreView(store: explore)
                    // Explore draws its own bar: the circle expanded into a search field.
                    .toolbar(.hidden, for: .tabBar)
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        if !explore.isShowingProfile {
                            ExploreSearchBar(store: explore, returnTab: appState.lastMainTab) { tab in
                                appState.tab = tab
                            }
                        }
                    }
            }
        }
        .tint(Color.wyld.forest)
        .onAppear { explore.onExternalRoute = openFromExplore }
        .onChange(of: appState.tab) { _, tab in
            // Leaving Explore puts the bar back to the three tabs and the circle.
            if tab != .search {
                explore.isSearching = false
                explore.searchText = ""
            }
        }
        #if DEBUG
        .onAppear(perform: applyDebugLaunch)
        #endif
    }

    #if DEBUG
    // Simulator checks: `-wyldScreen journey|completed|saved|community|explore|exploreSearch`.
    private func applyDebugLaunch() {
        switch DebugLaunch.screen {
        case "journey", "activeTrek", "atlas": appState.tab = .myJourney
        case "completed", "wrapNoticed": appState.journeySegment = .completed; appState.tab = .myJourney
        case "saved": appState.journeySegment = .saved; appState.tab = .myJourney
        case "exploreForts": appState.tab = .search; Task { try? await Task.sleep(for: .seconds(1)); explore.push(.category(.forts)) }
        case "community": appState.tab = .community
        case "explore", "exploreProfile": appState.tab = .search
        case "exploreSearch":
            appState.tab = .search
            Task { try? await Task.sleep(for: .seconds(1)); explore.isSearching = true; explore.searchText = DebugLaunch.query ?? "" }
        default: break
        }
    }
    #endif

    // Links from Explore to other tabs. Downloads, trail map and schedule have no screen of their
    // own yet, so they open Discover or My Journey.
    private func openFromExplore(_ route: ExploreExternalRoute) {
        switch route {
        case .discover, .trailMap, .schedule:
            appState.tab = .discover
        case .myJourney, .downloads:
            appState.journeySegment = .scheduled
            appState.tab = .myJourney
        case .community:
            appState.tab = .community
        }
    }
}

#Preview {
    RootTabView().environment(AppState()).environment(UserProfile()).environment(AppEnvironment())
}
