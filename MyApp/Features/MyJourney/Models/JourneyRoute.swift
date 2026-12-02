import SwiftUI

// Screens pushed on the My Journey NavigationStack. Each appears at most once in the path.
enum JourneyRoute: Hashable {
    case passDetail(UUID)
    case directions(UUID)
    case atlas
    case stamps
}
