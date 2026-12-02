import SwiftUI

// The filter choices on the Filters sheet.
struct ExploreFilters: Equatable, Sendable {
    var distance: ExploreDistanceStop = .any
    var difficulty: Set<ExploreDifficulty> = []
    var duration: Set<ExploreDuration> = []
    var trailTypes: Set<ExploreTrailType> = []
    var experiences: Set<ExploreExperience> = []
    var seasons: Set<ExploreSeason> = []
    var more: Set<ExploreMoreOption> = []

    // Matches the Figma badge: selected chips + switched-on toggles
    // (EX/3.1f shows "6" for 5 chips + 1 toggle; distance is not counted).
    var activeCount: Int {
        difficulty.count + duration.count + trailTypes.count + experiences.count + seasons.count + more.count
    }

    var isEmpty: Bool { self == ExploreFilters() }

    // Seasons and "More" toggles have no matching data in the designed sample
    // set, so they are recorded and counted but do not narrow the results.
    func matches(_ place: ExplorePlace) -> Bool {
        if let km = distance.kilometres, place.distanceKm > km { return false }
        if !difficulty.isEmpty, !difficulty.contains(where: { $0.matches(place.card.level) }) { return false }
        if !duration.isEmpty, !duration.contains(where: { $0.matches(hours: place.durationHours) }) { return false }
        if !trailTypes.isEmpty, trailTypes.isDisjoint(with: place.trailTypes) { return false }
        if !experiences.isEmpty, experiences.isDisjoint(with: place.experiences) { return false }
        return true
    }
}
