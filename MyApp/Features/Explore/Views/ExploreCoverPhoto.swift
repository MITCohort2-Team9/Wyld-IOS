import SwiftUI
import UIKit
import CoreText

// Fills its frame with a photo cropped like Figma's `object-cover`, without
// letting the image's intrinsic size widen the layout.
struct ExploreCoverPhoto: View {
    let hash: String

    var body: some View {
        Color.clear
            .overlay { ExplorePhoto(hash: hash) }
            .clipped()
    }
}
