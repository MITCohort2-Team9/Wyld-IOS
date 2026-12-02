import SwiftUI

// "Explore / Destination card (Discover style)" content.
struct ExploreCardContent: Sendable {
    let tag: String          // genre tag, e.g. "Waterfall"
    let meta: String         // "Bhira · 9 km · ~4 h"
    let level: ExploreLevel
    let rating: String       // "4.6 ★"
    let photo: String        // Figma image hash
}
