import SwiftUI

// The four collections.
enum ExploreCollectionID: String, CaseIterable, Identifiable, Hashable, Sendable {
    case chaseTheMonsoon, leavingToday, bestOfSaturday, waterfallsAtFullFlow
    var id: String { rawValue }
}
