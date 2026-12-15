import SwiftUI
import CoreLocation

// The whole trek flow, shown full screen from a pass (TREKFLOW_HANDOFF §A).
// From the review on the screens are replaced, so Back can't return into a finished trek.
struct TrekFlowView: View {
    let run: TrekRun
    let onExit: (TrekFlowExit) -> Void

    @Environment(AppEnvironment.self) private var env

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
                if let trail = env.trails.trail(id: run.pass.trek.id) {
                    // Active Trek: live map, GPS tracking, checkpoints, quests, finds.
                    ActiveTrekStage(run: run, trail: trail, onExit: exit)
                        .transition(.opacity)
                } else {
                    sampleTrek
                }
            case .review, .personalize, .reveal, .card, .wrapped:
                TrekAfterFlow(run: run, onExit: exit)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: run.stage)
    }

    // Leaving the flow also clears a finished trek off the trail map.
    private func exit(_ how: TrekFlowExit) {
        if let trail = env.trails.trail(id: run.pass.trek.id) { env.controller(for: trail).resetAfterFinish() }
        onExit(how)
    }

    // The original sample start / active screens, kept for treks with no trail data at all.
    private var sampleTrek: some View {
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
    }
}
