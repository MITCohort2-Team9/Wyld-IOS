import SwiftUI
import CoreLocation

// Asks for location permission and keeps the last known position for findings.
@Observable
final class LocationPermission: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private(set) var status: CLAuthorizationStatus
    private(set) var lastLocation: CLLocation?
    private var onDecided: (() -> Void)?

    override init() {
        status = manager.authorizationStatus
        super.init()
        manager.delegate = self
    }

    var isAuthorized: Bool { status == .authorizedWhenInUse || status == .authorizedAlways }

    // Shows the system permission prompt if needed, then runs `then` once answered.
    func request(then: @escaping () -> Void) {
        guard status == .notDetermined else { then(); return }
        onDecided = then
        manager.requestWhenInUseAuthorization()
    }

    // Asks for a fresh position (only when allowed).
    func refreshLocation() {
        if isAuthorized { manager.requestLocation() }
    }

    // "18.7299° N, 73.4846° E · ±8 m" — real position when available, otherwise the Figma sample.
    var coordinateText: String {
        guard let loc = lastLocation else { return "18.7299° N, 73.4846° E · ±8 m (sample)" }
        let c = loc.coordinate
        return String(format: "%.4f° %@, %.4f° %@ · ±%.0f m",
                      abs(c.latitude), c.latitude >= 0 ? "N" : "S",
                      abs(c.longitude), c.longitude >= 0 ? "E" : "W", loc.horizontalAccuracy)
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let newStatus = manager.authorizationStatus
        Task { @MainActor in
            self.status = newStatus
            if newStatus != .notDetermined, let done = self.onDecided {
                self.onDecided = nil
                done()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        Task { @MainActor in self.lastLocation = last }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
