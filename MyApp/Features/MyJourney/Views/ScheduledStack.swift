import SwiftUI

// The Scheduled stack. Tapping the front pass opens its details.
struct ScheduledStack: View {
    let passes: [TrekPlan]
    var onFront: ((TrekPlan) -> Void)? = nil
    let onOpen: (TrekPlan) -> Void

    var body: some View {
        if passes.isEmpty {
            JourneyEmptyState(text: "No treks scheduled yet. Pick a day from Discover or Saved.")
        } else {
            PassStack(cards: passes, slots: StackSlot.scheduled(count:), caption: caption, face: { pass, _ in
                ScheduledPassFace(pass: pass)
            }, onFront: onFront, onOpen: onOpen)
        }
    }

    // Caption under the front pass; the soonest trek says "Next up".
    private func caption(_ pass: TrekPlan) -> String {
        let soonest = passes.min { $0.date < $1.date }?.id == pass.id
        return (soonest ? "Next up · " : "") + "\(pass.date.journeyDay) · \(pass.meetPoint)"
    }
}
