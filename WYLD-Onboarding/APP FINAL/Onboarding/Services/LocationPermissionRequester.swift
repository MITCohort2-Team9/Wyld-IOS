import CoreLocation

// MARK: - Location

/// Wraps CLLocationManager so the system "Allow location" prompt can be awaited.
final class LocationPermissionRequester: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<Void, Never>?

    override init() {
        super.init()
        manager.delegate = self
    }

    /// Shows the system prompt and waits until the user responds.
    /// Returns immediately if the user has already made a choice.
    func requestWhenInUse() async {
        // Xcode Previews never show the system prompt, so the delegate would never fire.
        let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        guard !isPreview, manager.authorizationStatus == .notDetermined else { return }
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            manager.requestWhenInUseAuthorization()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            // The delegate also fires once on setup with .notDetermined; ignore that.
            guard status != .notDetermined else { return }
            self.continuation?.resume()
            self.continuation = nil
        }
    }
}
