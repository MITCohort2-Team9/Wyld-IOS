import SwiftUI

// EX/3.5 · "Your filters". Back returns to home, where the badge shows the active count (EX/3.1f).
struct ExploreFilteredResultsView: View {
    @Environment(ExploreStore.self) private var store

    var body: some View {
        ExploreDestinationGridScreen(
            title: "Your filters",
            subtitle: store.filteredSubtitle(),
            places: store.filteredResults)
    }
}
