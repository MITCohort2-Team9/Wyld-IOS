import SwiftUI
import UIKit
import CoreText

// A photo by asset name ("Photos/visapur-fort-1"), or a legacy Explore.xcassets Figma hash.
struct ExplorePhoto: View {
    let hash: String

    var body: some View {
        Image(hash.contains("/") ? hash : "explore_\(hash)")
            .resizable()
            .scaledToFill()
    }
}
