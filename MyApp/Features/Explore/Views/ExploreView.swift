import SwiftUI

// The Explore tab (Figma Section 17). Links to other parts of the app go to onExternalRoute;
// without a handler (previews) it shows an alert instead.
struct ExploreView: View {
    @State private var store: ExploreStore
    @State private var pendingExternal: ExploreExternalRoute?
    private let hasHost: Bool

    // The host app owns the store so the tab bar's search field can drive Explore's search.
    init(store: ExploreStore) {
        hasHost = true
        _store = State(initialValue: store)
    }

    // The optional values start Explore on a given screen (for previews and testing).
    init(initialPath: [ExploreRoute] = [], searching: Bool = false,
         filters: ExploreFilters = ExploreFilters(), showingFilters: Bool = false,
         onExternalRoute: ((ExploreExternalRoute) -> Void)? = nil) {
        hasHost = onExternalRoute != nil
        let store = ExploreStore(onExternalRoute: onExternalRoute ?? { _ in })
        store.path = initialPath
        store.isSearching = searching
        store.filters = filters
        store.isShowingFilters = showingFilters
        _store = State(initialValue: store)
    }

    var body: some View {
        @Bindable var store = store
        GeometryReader { geo in
            NavigationStack(path: $store.path) {
                ExploreHomeView()
                    .toolbar(.hidden, for: .navigationBar)
                    .toolbar(hasHost ? .hidden : .automatic, for: .tabBar)   // the host draws Explore's search bar
                    .navigationDestination(for: ExploreRoute.self) { route in
                        destination(route)
                            .toolbar(.hidden, for: .navigationBar)
                            .toolbar(hasHost ? .hidden : .automatic, for: .tabBar)
                            .background(ExploreSwipeBackEnabler().frame(width: 0, height: 0))
                    }
            }
            .overlay {
                // Search runs from the field in the tab bar (the Explore circle expands into it).
                if store.isSearching || !store.searchText.isEmpty {
                    ExploreSearchView()
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: store.isSearching || !store.searchText.isEmpty)
            .sheet(isPresented: $store.isShowingFilters) {
                ExploreFiltersSheet()
                    .presentationDetents([.height(max(geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom - 60, 400))])
                    .presentationCornerRadius(28)
                    .presentationBackground(ExploreColor.sheetBackground)
                    .presentationDragIndicator(.hidden)
                    .environment(store)
            }
            .environment(\.exploreTopAdjust, geo.safeAreaInsets.top >= 47 ? 0 : geo.safeAreaInsets.top - 54)
        }
        .environment(store)
        .onAppear { _ = ExploreFont.registerOnce }
        .onChange(of: store.lastExternal) { _, route in
            if !hasHost, let route { pendingExternal = route }
        }
        .alert(pendingExternal.map(Self.title) ?? "", isPresented: Binding(
            get: { pendingExternal != nil }, set: { if !$0 { pendingExternal = nil; store.lastExternal = nil } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("This destination belongs to another WYLD module and is opened by the host app.")
        }
    }

    // The screen for each pushed route.
    @ViewBuilder
    private func destination(_ route: ExploreRoute) -> some View {
        switch route {
        case .collection(let id): ExploreCollectionView(collection: ExploreCatalog.collection(id))
        case .category(let experience): ExploreCategoryView(experience: experience)
        case .waterfallResults: ExploreResultsView()
        case .filteredResults: ExploreFilteredResultsView()
        // The same trek page as Discover, so Explore shows the same facts.
        case .detail(let id): TrekDetailView(trek: id.trek)
        }
    }

    // Name of a destination, for the preview alert.
    private static func title(_ route: ExploreExternalRoute) -> String {
        switch route {
        case .discover: "Discover (DW/01)"
        case .myJourney: "My Journey (MJ/01)"
        case .community: "Community (CO/8.1)"
        case .downloads: "Downloads (DL/9.8)"
        case .trailMap(let place, let r): "Trail map · \(ExploreCatalog.place(place).name) · \(r) (MP)"
        case .schedule(let place, let r): "Schedule · \(ExploreCatalog.place(place).name) · \(r) (SW)"
        }
    }
}

// Storage for exploreTopAdjust.
private struct ExploreTopAdjustKey: EnvironmentKey { static let defaultValue: CGFloat = 0 }

// Explore layout value shared with all its screens.
extension EnvironmentValues {
    // Moves content up on phones with a shorter status bar than Figma's 54 pt.
    var exploreTopAdjust: CGFloat {
        get { self[ExploreTopAdjustKey.self] }
        set { self[ExploreTopAdjustKey.self] = newValue }
    }
}

#Preview("Explore") {
    ExploreView()
}
