import SwiftUI

// A curated collection ("Chase the monsoon" …) shown in the carousel.
struct ExploreCollection: Identifiable, Sendable {
    let id: ExploreCollectionID
    let title: String
    let carouselSubtitle: String
    let pageSubtitle: String
    let photo: String
}
