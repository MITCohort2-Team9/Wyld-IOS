import SwiftUI

/// Entry point of the Explore feature (Figma Section 17).
///
/// Integration: show `ExploreView { route in … }` as the app's Search/Explore tab
/// and handle `ExploreExternalRoute` (Discover, My Journey, Community, Downloads,
/// trail map, schedule) in the host. When no handler is given (previews, local
/// testing) Explore shows an alert naming the destination instead.
struct ExploreView: View {
    @State private var store: ExploreStore
    @State private var pendingExternal: ExploreExternalRoute?
    private let hasHost: Bool

    /// - Parameters:
    ///   - initialPath / searching / filters / showingFilters: optional starting state
    ///     (used by previews and for checking individual screens in the simulator).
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
                    // One bottom bar only: the Explore root draws its own (Discover circle + "Search trails"
                    // pill), so the system tab bar is hidden there; sub-screens show the normal tab bar.
                    .toolbar(store.path.isEmpty ? .hidden : .visible, for: .tabBar)
                    .navigationDestination(for: ExploreRoute.self) { route in
                        destination(route)
                            .toolbar(.hidden, for: .navigationBar)
                            .background(ExploreSwipeBackEnabler().frame(width: 0, height: 0))
                    }
            }
            .overlay {
                if store.isSearching {
                    ExploreSearchView()
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: store.isSearching)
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

    @ViewBuilder
    private func destination(_ route: ExploreRoute) -> some View {
        switch route {
        case .collection(let id): ExploreCollectionView(collection: ExploreCatalog.collection(id))
        case .category(let experience): ExploreCategoryView(experience: experience)
        case .waterfallResults: ExploreResultsView()
        case .filteredResults: ExploreFilteredResultsView()
        case .detail(let id): ExplorePlaceDetailView(place: ExploreCatalog.place(id))
        }
    }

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

// MARK: - Top offset helper

private struct ExploreTopAdjustKey: EnvironmentKey { static let defaultValue: CGFloat = 0 }

extension EnvironmentValues {
    /// Figma frames place content from the top of a 54 pt status bar. On devices
    /// with a shorter status area (no Dynamic Island) this shifts content up to match.
    var exploreTopAdjust: CGFloat {
        get { self[ExploreTopAdjustKey.self] }
        set { self[ExploreTopAdjustKey.self] = newValue }
    }
}

#Preview("Explore") {
    ExploreView()
}
