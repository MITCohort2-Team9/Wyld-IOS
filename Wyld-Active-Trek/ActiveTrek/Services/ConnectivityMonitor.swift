import Foundation
import Network
import Observation

/// Tracks network reachability so findings and trek data can be buffered
/// offline and synced when a connection returns.
@Observable
final class ConnectivityMonitor {
    private(set) var networkAvailable = true
    /// Debug-only switch to exercise offline states without disabling the Mac's network.
    var simulateOffline = false {
        didSet { notify() }
    }

    var isOnline: Bool { networkAvailable && !simulateOffline }

    @ObservationIgnored var onChange: ((Bool) -> Void)?
    @ObservationIgnored private let monitor = NWPathMonitor()

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let available = path.status == .satisfied
            Task { @MainActor in
                guard let self, self.networkAvailable != available else { return }
                self.networkAvailable = available
                self.notify()
            }
        }
        monitor.start(queue: DispatchQueue(label: "wyld.connectivity"))
    }

    private func notify() { onChange?(isOnline) }
}
