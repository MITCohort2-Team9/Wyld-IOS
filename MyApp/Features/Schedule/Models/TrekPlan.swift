import SwiftUI
import Observation

// A trek the person has scheduled. Shown on the boarding pass and in My Journey › Scheduled.
struct TrekPlan: Identifiable, Hashable {
    var id = UUID()
    let trek: Trek
    let route: String
    let date: Date
    let startTime: String
    let meetPoint: String
    let crewLabel: String
    let serial: Int
    // Figma artwork for the sample passes; passes scheduled in the app draw `BoardingPassView` instead.
    var stackImage: String? = nil
    var detailImage: String? = nil
    var crewDetail: String? = nil
}
