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
                PlaceholderTabView(title: "Explore")
            }
        }
        .tint(Color.wyld.forest)
    }
}

struct PlaceholderTabView: View {
    let title: String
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
            }
            .padding(32)
            .navigationTitle(title)
        }
    }
}

#Preview {
    RootTabView().environment(AppState()).environment(AppEnvironment())
}
