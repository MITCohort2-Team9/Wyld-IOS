import SwiftUI
import Observation

// A trek the person has scheduled. Shown on its Trek Ticket and in My Journey › Scheduled.
struct TrekPlan: Identifiable, Hashable {
    var id = UUID()
    let trek: Trek
    let route: String
    let date: Date
    let startTime: String
    let meetPoint: String
    let crewLabel: String
    let serial: Int
    // Figma artwork for the sample passes; every plan is drawn as a `TrekTicketView`.
    var stackImage: String? = nil
    var detailImage: String? = nil
    var crewDetail: String? = nil
}
