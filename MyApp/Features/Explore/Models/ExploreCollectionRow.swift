import SwiftUI

// A row on a collection screen (EX/2.x). The copy differs from the
// destination cards, so it is stored as designed.
struct ExploreCollectionRow: Identifiable, Sendable {
    var id: ExplorePlaceID { place }
    let place: ExplorePlaceID
    let title: String
    let meta: String
    let photo: String
}
