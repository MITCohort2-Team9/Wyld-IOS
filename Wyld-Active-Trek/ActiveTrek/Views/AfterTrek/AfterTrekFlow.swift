import SwiftUI

/// After a completed trek: TN/01 review (optional) → RV tear-the-stub reveal.
/// Partial treks don't earn a ticket and keep `TrekEndedView`.
struct AfterTrekFlow: View {
    let trail: Trail
    let session: TrekSession
    let onFinish: () -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step: Step = .review

    enum Step { case review, reveal }

    var body: some View {
        ZStack {
            switch step {
            case .review:
                TrekReviewView(trail: trail, session: session,
                               existing: env.store.review(forSession: session.id),
                               onBack: nil) { review in
                    if let review {
                        env.store.save(review)
                        env.sync.enqueue(.review(session: session.id))
                    }
                    go(.reveal)
                }
                .transition(.opacity)
            case .reveal:
                StubRevealView(
                    content: TicketContent.make(session: env.store.session(id: session.id) ?? session,
                                                trail: trail, store: env.store, trails: env.trails),
                    onBack: { go(.review) },
                    onDone: onFinish)
                .transition(.opacity)
            }
        }
        .background(Color(hex: 0x141210).ignoresSafeArea())
    }

    private func go(_ next: Step) {
        withAnimation(.easeInOut(duration: reduceMotion ? 0.25 : 0.4)) { step = next }
    }
}
