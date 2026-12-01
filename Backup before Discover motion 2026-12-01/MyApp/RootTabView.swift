import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            Tab("Discover", image: WYLDIcon.tabDiscover.sfSymbol) {
                DiscoverView()
            }
            Tab("My Journey", image: WYLDIcon.tabMyJourney.sfSymbol) {
                PlaceholderTabView(title: "My Journey")
            }
            Tab("Community", image: WYLDIcon.tabCommunity.sfSymbol) {
                PlaceholderTabView(title: "Community")
            }
            Tab("Search", image: WYLDIcon.search.sfSymbol) {
                PlaceholderTabView(title: "Search")
            }
        }
        .tint(Color.wyld.forest)
    }
}

private struct PlaceholderTabView: View {
    let title: String
    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                Text("\(title) is coming soon")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.wyld.textPrimary)
                Text("This screen isn't in the current design handoff yet.")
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
    RootTabView()
}
