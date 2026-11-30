import SwiftUI

/// Navigation container for the Active Trek module.
struct ActiveTrekRootView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var path: [ActiveTrekRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            AdventuresView(path: $path)
                .navigationDestination(for: ActiveTrekRoute.self) { route in
                    switch route {
                    case .planned(let id):
                        PlannedAdventureView(trekID: id, path: $path)
                    case .trailMap(let trailID, let scheduledID):
                        if let trail = env.trails.trail(id: trailID) {
                            TrailMapScreen(vm: env.controller(for: trail), scheduledTrekID: scheduledID,
                                           onExitToJourney: { path.removeAll() })
                        }
                    }
                }
        }
        .tint(WyldColor.actionPrimary)
    }
}
