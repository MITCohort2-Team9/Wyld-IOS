import SwiftUI
import Observation

// Screens pushed inside the Explore navigation stack.
enum ExploreRoute: Hashable {
    case collection(ExploreCollectionID)            // EX/2.3 – 2.6
    case category(ExploreExperience)                // EX/4.1 – 4.6
    case waterfallResults                           // EX/3.4
    case filteredResults                            // EX/3.5
    case detail(ExplorePlaceID)                     // EXD
}
