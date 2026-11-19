import Foundation
import CoreLocation
import Observation

/// Wraps Core Location authorisation for onboarding and Preferences.
/// Requests "When In Use" only, only after the user taps Allow, and never
/// re-requests once the user has decided (iOS shows the prompt once anyway).
/// No background location is requested.
@MainActor
@Observable
final class LocationManager: NSObject {
    private(set) var status: CLAuthorizationStatus

    @ObservationIgnored private let manager: CLLocationManager

    override init() {
        let manager = CLLocationManager()
        self.manager = manager
        status = manager.authorizationStatus
        super.init()
        manager.delegate = self
    }

    var isAuthorized: Bool { status == .authorizedWhenInUse || status == .authorizedAlways }

    /// The app-level record of this status, saved in `UserPreferences`.
    var access: LocationAccess {
        switch status {
        case .authorizedWhenInUse, .authorizedAlways: .whenInUse
        case .denied: .denied
        case .restricted: .restricted
        default: .notDetermined
        }
    }

    func requestWhenInUse() {
        guard status == .notDetermined else { return }
        manager.requestWhenInUseAuthorization()
    }
}

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let newStatus = manager.authorizationStatus
        Task { @MainActor in self.status = newStatus }
    }
}
