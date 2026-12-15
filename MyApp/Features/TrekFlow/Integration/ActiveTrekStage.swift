import SwiftUI

// The "trek" stage of TrekFlowView, run by the Active Trek module: the live trail
// map (GPS tracking, checkpoints, quests, finds, detours, simulated crew).
// When the trek ends, the recorded session becomes `run.record` and the flow moves
// on to the After Trek screens (complete) or files a partial ticket.
struct ActiveTrekStage: View {
    let run: TrekRun
    let trail: Trail
    let onExit: (TrekFlowExit) -> Void

    @Environment(AppEnvironment.self) private var env

    var body: some View {
        let vm = env.controller(for: trail)
        NavigationStack {
            TrailMapScreen(
                vm: vm,
                scheduledTrekID: nil,
                crew: run.crew,
                isGroupTrek: run.pass.isGroup,
                onClose: { onExit(vm.hasStarted ? .leave : .cancel) },
                onEnded: { session in finish(session) }
            )
        }
        .onAppear { run.hasStarted = vm.hasStarted }
        .onChange(of: vm.hasStarted) { _, started in run.hasStarted = started }
    }

    private func finish(_ session: TrekSession) {
        run.record = TrekRecord.make(session: session, trail: trail, env: env, crew: run.crew)
        run.earnedTicket = nil
        if session.status == .completed {
            run.stage = .review
        } else {
            onExit(.partial)
        }
    }
}
