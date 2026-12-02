import SwiftUI

// "EXD · Detail" screen content.
struct ExploreDetailContent: Sendable {
    let heroTag: String
    let location: String
    let rating: String
    // Four photos cycle on the fully wired screens; sample-data screens have one still.
    let photos: [String]
    let distance: String
    let time: String
    let climb: String
    let climbLabel: String
    let level: ExploreLevel
    let routes: [String]
    let mapStyle: ExploreTrailMapStyle
    let finds: [ExploreFind]
    // Only Visapur, Kaas, Plus Valley and Devkund have prototype interactions beyond Back.
    let isPrototyped: Bool

    var routeCountText: String { "\(routes.count) routes" }
}
