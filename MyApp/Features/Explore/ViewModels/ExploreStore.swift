import SwiftUI
import Observation

// Shared state for the Explore tab: navigation, search, filters and saved places.
@MainActor
@Observable
final class ExploreStore {
    var path: [ExploreRoute] = []
    var isSearching = false
    var isShowingFilters = false
    var filters = ExploreFilters()
    var saved: Set<ExplorePlaceID> = []
    var searchText = ""
    // The Profile is open on top of Explore: the search bar steps aside.
    var isShowingProfile = false

    var onExternalRoute: (ExploreExternalRoute) -> Void

    init(onExternalRoute: @escaping (ExploreExternalRoute) -> Void = { _ in }) {
        self.onExternalRoute = onExternalRoute
    }

    // Navigation inside Explore.
    func push(_ route: ExploreRoute) { path.append(route) }
    func pop() { if !path.isEmpty { path.removeLast() } }
    func popToRoot() { path.removeAll() }
    // Last destination handed to the host (used for the preview/testing alert).
    var lastExternal: ExploreExternalRoute?

    // Sends the person to another part of the app.
    func open(_ external: ExploreExternalRoute) {
        lastExternal = external
        onExternalRoute(external)
    }

    // Saved places (heart).
    func isSaved(_ id: ExplorePlaceID) -> Bool { saved.contains(id) }
    func toggleSave(_ id: ExplorePlaceID) {
        if saved.contains(id) { saved.remove(id) } else { saved.insert(id) }
    }

    // Places that match the filters, in browse order.
    func results(for filters: ExploreFilters) -> [ExplorePlace] {
        ExploreCatalog.browseOrder.map(ExploreCatalog.place).filter(filters.matches)
    }

    var filteredResults: [ExplorePlace] { results(for: filters) }

    // "3 sample places · Waterfall · easy or moderate · within 100 km" (EX/3.5).
    func filteredSubtitle() -> String {
        let count = filteredResults.count
        var parts = ["\(count) place\(count == 1 ? "" : "s")"]
        let types = ExploreTrailType.allCases.filter(filters.trailTypes.contains).map(\.chipLabel)
        if !types.isEmpty { parts.append(types.joined(separator: ", ")) }
        let levels = ExploreDifficulty.allCases.filter(filters.difficulty.contains).map(\.summary)
        if !levels.isEmpty { parts.append(levels.joined(separator: " or ")) }
        if let km = filters.distance.kilometres { parts.append("within \(km) km") }
        return parts.joined(separator: " · ")
    }
}
