import SwiftUI
import Observation

/// Persisted map style and layer choices.
@Observable
final class MapPreferencesStore {
    var preferences: MapPreferences {
        didSet { save() }
    }

    @ObservationIgnored private let key = "wyld.activeTrek.mapPreferences"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(MapPreferences.self, from: data) {
            preferences = saved
        } else {
            preferences = MapPreferences()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(preferences) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

/// Shared services for the Active Trek module, injected through the SwiftUI environment.
@Observable
final class AppEnvironment {
    let location: LocationService
    let connectivity: ConnectivityMonitor
    let store: TrekStore
    let sync: SyncQueue
    let trails: any TrailProviding
    let mapPreferences: MapPreferencesStore

    @ObservationIgnored private var controllers: [String: ActiveTrekViewModel] = [:]

    init(
        trails: any TrailProviding = SampleTrailRepository(),
        backend: any TrekSyncBackend = MockTrekSyncBackend(),
        storeFolder: String = "ActiveTrek"
    ) {
        let location = LocationService()
        let connectivity = ConnectivityMonitor()
        let store = TrekStore(folderName: storeFolder)
        self.location = location
        self.connectivity = connectivity
        self.store = store
        self.trails = trails
        self.mapPreferences = MapPreferencesStore()
        self.sync = SyncQueue(store: store, backend: backend, connectivity: connectivity)

        // Resume a trek that was running when the app was last terminated.
        if let unfinished = store.unfinishedSession, let trail = trails.trail(id: unfinished.trailID) {
            controller(for: trail).restore(unfinished)
        }
    }

    /// One controller per trail, kept alive so tracking continues while the
    /// person navigates elsewhere in the app.
    func controller(for trail: Trail) -> ActiveTrekViewModel {
        if let existing = controllers[trail.id] { return existing }
        let controller = ActiveTrekViewModel(trail: trail, environment: self)
        controllers[trail.id] = controller
        return controller
    }

    /// The trek currently in progress (active or paused), if any.
    var trekInProgress: TrekSession? { store.unfinishedSession }
}
