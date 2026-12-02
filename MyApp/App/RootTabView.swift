import SwiftUI

// The main tab bar: Discover, My Journey, Community, and Search (Explore) as the separate circle.
struct RootTabView: View {
    @Environment(AppState.self) private var appState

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
            Tab(value: AppTab.search, role: .search) {
                ExploreView(onExternalRoute: openFromExplore)
            }
        }
        .tint(Color.wyld.forest)
    }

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
    RootTabView().environment(AppState()).environment(AppEnvironment())
}
