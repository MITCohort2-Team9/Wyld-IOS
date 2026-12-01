import SwiftUI

/// Discover · My Journey · Community, with Search as the separate system search tab
/// (matches the Figma tab bar: three tabs in one pill + a search circle).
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

    /// Explore (Section 17) hands off to the other tabs. There is no separate Downloads screen,
    /// trail-map or schedule host for Explore places yet, so those open Discover / My Journey.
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

struct PlaceholderTabView: View {
    let title: String
    #if DEBUG
    @AppStorage("wyld.onboardingComplete") private var onboardingComplete = true
    #endif

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                Text("\(title) is coming soon")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.wyld.textPrimary)
                Text("This screen isn't in the current build yet.")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.wyld.textSecondary)
                    .multilineTextAlignment(.center)
                #if DEBUG
                // Testing only (Debug builds): onboarding normally shows on first launch only.
                Button("Show onboarding again") { onboardingComplete = false }
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.top, 24)
                #endif
            }
            .padding(32)
            .navigationTitle(title)
        }
    }
}

#Preview {
    RootTabView().environment(AppState()).environment(AppEnvironment())
}
