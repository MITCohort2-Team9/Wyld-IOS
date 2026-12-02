import SwiftUI
import CoreLocation

// The whole trek flow, shown full screen from a pass (TREKFLOW_HANDOFF §A).
// From the review on the screens are replaced, so Back can't return into a finished trek.
struct TrekFlowView: View {
    let run: TrekRun
    let onExit: (TrekFlowExit) -> Void

    @State private var location = LocationPermission()
    @State private var path: [TrekFlowRoute]

    init(run: TrekRun, onExit: @escaping (TrekFlowExit) -> Void) {
        self.run = run
        self.onExit = onExit
        _path = State(initialValue: run.hasStarted ? [.active] : [])
    }

    var body: some View {
        ZStack {
            switch run.stage {
            case .trek:
                NavigationStack(path: $path) {
                    TrekStartView(run: run, location: location, onClose: { onExit(.cancel) }) {
                        run.hasStarted = true
                        path = [.active]
                    }
                    .navigationDestination(for: TrekFlowRoute.self) { route in
                        switch route {
                        case .active:
                            TrekActiveView(run: run, location: location, path: $path, onExit: onExit)
                        case .allQuests:
                            TrekQuestListView()
                        }
                    }
                }
                .transition(.opacity)
            case .review, .reveal, .card, .wrapped:
                TrekAfterFlow(run: run, onExit: onExit)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: run.stage)
    }
}
