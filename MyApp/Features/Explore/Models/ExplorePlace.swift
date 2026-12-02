import SwiftUI

// One place in Explore: its card and its detail page content.
struct ExplorePlace: Identifiable, Sendable {
    let id: ExplorePlaceID
    let name: String
    let card: ExploreCardContent
    let detail: ExploreDetailContent
    // Attributes used by the Filters sheet (derived from the designed copy).
    let distanceKm: Int
    let durationHours: Double
    let trailTypes: Set<ExploreTrailType>
    let experiences: Set<ExploreExperience>
}
