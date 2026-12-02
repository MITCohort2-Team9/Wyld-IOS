import SwiftUI

// A trek destination: name, photos, stats, routes, community finds and pass colours.
struct Trek: Identifiable, Hashable {
    // Stable slug, also used as the zoom-transition source id.
    let id: String
    let name: String
    let location: String
    let tag: String
    let photo: DiscoverPhoto
    let distanceLabel: String
    let durationLabel: String
    let climbValue: String
    let climbLabel: String
    let difficulty: String
    let rating: Double
    let routes: [String]
    let finds: [CommunityFind]
    let safetyNotes: [SafetyNote]
    let meetPoint: String
    let startTip: String
    let pass: PassStyle

    var ratingLabel: String { String(format: "%.1f ★", rating) }

    // Asset name for the i-th "What to expect now" photo, e.g. "Finds/find-plus-valley-2".
    func findImageName(_ i: Int) -> String { "Finds/find-\(id)-\(i + 1)" }
}
