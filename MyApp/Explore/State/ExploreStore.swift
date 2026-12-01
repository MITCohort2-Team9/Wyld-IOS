import SwiftUI
import Observation

/// Screens pushed inside the Explore navigation stack.
enum ExploreRoute: Hashable {
    case collection(ExploreCollectionID)            // EX/2.3 – 2.6
    case category(ExploreExperience)                // EX/4.1 – 4.6
    case waterfallResults                           // EX/3.4
    case filteredResults                            // EX/3.5
    case detail(ExplorePlaceID)                     // EXD
}

/// Destinations owned by other modules. Explore reports them to the host app,
/// which decides how to show them (tab switch, push, sheet…).
/// Figma frame each one points to is noted for the integrator.
enum ExploreExternalRoute: Hashable {
    case discover            // DW/01 Discover
    case myJourney           // MJ/01 My Journey — Scheduled
    case community           // CO/8.1 Community — stories & finds
    case downloads           // DL/9.8 Downloads — manage offline content
    case trailMap(place: ExplorePlaceID, route: String)   // MP/… map screens
    case schedule(place: ExplorePlaceID, route: String)   // SW/… schedule screens
}

/// Shared, observable Explore state: navigation, search overlay, filters and saves.
@MainActor
@Observable
final class ExploreStore {
    var path: [ExploreRoute] = []
    var isSearching = false
    var isShowingFilters = false
    var filters = ExploreFilters()
    var saved: Set<ExplorePlaceID> = []
    var searchText = ""

    let onExternalRoute: (ExploreExternalRoute) -> Void

    init(onExternalRoute: @escaping (ExploreExternalRoute) -> Void = { _ in }) {
        self.onExternalRoute = onExternalRoute
    }

    // MARK: Navigation

    func push(_ route: ExploreRoute) { path.append(route) }
    func pop() { if !path.isEmpty { path.removeLast() } }
    func popToRoot() { path.removeAll() }
    /// Last destination handed to the host (used for the preview/testing alert).
    var lastExternal: ExploreExternalRoute?

    func open(_ external: ExploreExternalRoute) {
        lastExternal = external
        onExternalRoute(external)
    }

    // MARK: Saves

    func isSaved(_ id: ExplorePlaceID) -> Bool { saved.contains(id) }
    func toggleSave(_ id: ExplorePlaceID) {
        if saved.contains(id) { saved.remove(id) } else { saved.insert(id) }
    }

    // MARK: Filters

    func results(for filters: ExploreFilters) -> [ExplorePlace] {
        ExploreCatalog.browseOrder.map(ExploreCatalog.place).filter(filters.matches)
    }

    var filteredResults: [ExplorePlace] { results(for: filters) }

    /// "3 sample places · Waterfall · easy or moderate · within 100 km" (EX/3.5).
    func filteredSubtitle() -> String {
        let count = filteredResults.count
        var parts = ["\(count) sample place\(count == 1 ? "" : "s")"]
        let types = ExploreTrailType.allCases.filter(filters.trailTypes.contains).map(\.chipLabel)
        if !types.isEmpty { parts.append(types.joined(separator: ", ")) }
        let levels = ExploreDifficulty.allCases.filter(filters.difficulty.contains).map(\.summary)
        if !levels.isEmpty { parts.append(levels.joined(separator: " or ")) }
        if let km = filters.distance.kilometres { parts.append("within \(km) km") }
        return parts.joined(separator: " · ")
    }
}
