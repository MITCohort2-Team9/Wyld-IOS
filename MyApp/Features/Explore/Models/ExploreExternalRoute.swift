import SwiftUI
import Observation

// Places outside Explore that it can send you to. The tab view decides how to open them.
enum ExploreExternalRoute: Hashable {
    case discover            // DW/01 Discover
    case myJourney           // MJ/01 My Journey — Scheduled
    case community           // CO/8.1 Community — stories & finds
    case downloads           // DL/9.8 Downloads — manage offline content
    case trailMap(place: ExplorePlaceID, route: String)   // MP/… map screens
    case schedule(place: ExplorePlaceID, route: String)   // SW/… schedule screens
}
