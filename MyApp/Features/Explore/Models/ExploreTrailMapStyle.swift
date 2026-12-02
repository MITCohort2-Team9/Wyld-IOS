import SwiftUI

// How the trail map preview is drawn.
enum ExploreTrailMapStyle: Sendable {
    // Shared illustrated map photo with route overlays.
    case photo
    // Vector terrain (forest, water, contours) on #EEF1E8 with route overlays.
    case illustrated
}
