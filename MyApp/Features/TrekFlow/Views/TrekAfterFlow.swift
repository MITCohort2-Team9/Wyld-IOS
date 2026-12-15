import SwiftUI
import Photos

// The screens after a trek: Review → Make it yours → Reveal → Adventure Card → Wrapped.
// Nothing here can go back into the active trek.
struct TrekAfterFlow: View {
    let run: TrekRun
    let onExit: (TrekFlowExit) -> Void

    @Environment(AppState.self) private var appState

    var body: some View {
        ZStack {
            if let ticket = run.earnedTicket {
                stage(ticket)
            } else {
                Color(hex: 0x141210).ignoresSafeArea()
            }
        }
        .animation(.easeInOut(duration: 0.35), value: run.stage)
        .onAppear {
            if run.earnedTicket == nil { run.earnedTicket = run.makeTicket(findings: appState.findings(of: run)) }
        }
    }

    // The screen for the current stage.
    @ViewBuilder private func stage(_ ticket: CompletedTrek) -> some View {
        Group {
            switch run.stage {
            case .review:
                TrekReviewScreen(run: run) { run.stage = .personalize }
            case .personalize:
                TrekPersonalizeScreen(run: run, onBack: { run.stage = .review }, onContinue: { run.stage = .reveal })
            case .reveal:
                TrekRevealScreen(run: run, ticket: ticket,
                                 onBackToReview: { run.stage = .personalize },
                                 onCard: { run.revealDone = true; run.stage = .card })
            case .card:
                TrekCardScreen(ticket: ticket, onBack: { run.stage = .reveal }, onDone: { run.stage = .wrapped },
                               onMemory: { run.stage = .wrapped })
            case .wrapped, .trek:
                TrekWrappedView(ticket: ticket, onClose: {}, onPlanNext: { onExit(.planNext) },
                                onFile: { onExit(.file) })
            }
        }
        .transition(.opacity)
    }
}
