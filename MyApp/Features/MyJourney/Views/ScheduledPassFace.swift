import SwiftUI

// A scheduled trek in My Journey: its Trek Ticket, with live text from the plan.
struct ScheduledPassFace: View {
    let pass: TrekPlan
    var body: some View {
        TrekTicketView(scheduled: pass)
    }
}
