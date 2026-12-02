import SwiftUI

// A community find on a place's detail page.
struct ExploreFind: Identifiable, Sendable {
    var id: String { title }
    let photo: String
    let when: String
    let title: String
    let quote: String
}
