import Foundation
import CoreLocation
import Observation

/// Core Location wrapper. Location is only used while the trail map is open
/// or a trek is active ("When In Use"); background updates are enabled only
/// for the duration of an active trek.
@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {
    private(set) var authorization: CLAuthorizationStatus
    private(set) var lastLocation: CLLocation?
    private(set) var lastErrorMessage: String?
    private(set) var isTracking = false

    /// Called for every accepted fix while tracking.
    @ObservationIgnored var onLocation: ((CLLocation) -> Void)?

    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private var backgroundSession: CLBackgroundActivitySession?
    @ObservationIgnored private var previewing = false

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.activityType = .fitness
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
    }

    var isAuthorized: Bool {
        authorization == .authorizedWhenInUse || authorization == .authorizedAlways
    }

    var isDenied: Bool { authorization == .denied || authorization == .restricted }

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    /// Shows the blue dot on the map before a trek starts (foreground only).
    func startPreview() {
        previewing = true
        if isAuthorized { manager.startUpdatingLocation() }
    }

    func stopPreview() {
        previewing = false
        if !isTracking { manager.stopUpdatingLocation() }
    }

    func startTracking() {
        guard isAuthorized else { return }
        isTracking = true
        backgroundSession?.invalidate()
        backgroundSession = CLBackgroundActivitySession()
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.pausesLocationUpdatesAutomatically = false
        manager.startUpdatingLocation()
    }

    func stopTracking() {
        isTracking = false
        manager.allowsBackgroundLocationUpdates = false
        backgroundSession?.invalidate()
        backgroundSession = nil
        if !previewing { manager.stopUpdatingLocation() }
    }

    /// One-off fix, e.g. to retry a finding's location.
    func requestFreshLocation() {
        lastErrorMessage = nil
        manager.requestLocation()
    }

    private func handle(_ location: CLLocation) {
        guard location.horizontalAccuracy >= 0 else { return }
        lastLocation = location
        lastErrorMessage = nil
        if isTracking { onLocation?(location) }
    }

    // MARK: CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorization = status
            if self.isAuthorized, self.previewing || self.isTracking {
                self.manager.startUpdatingLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in
            for location in locations { self.handle(location) }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        let message = (error as? CLError)?.code == .locationUnknown
            ? "Waiting for a GPS fix"
            : error.localizedDescription
        Task { @MainActor in self.lastErrorMessage = message }
    }
}
