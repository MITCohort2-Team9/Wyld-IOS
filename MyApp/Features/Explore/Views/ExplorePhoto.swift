import SwiftUI
import UIKit
import CoreText

// Image from Explore.xcassets by Figma image hash (first 10 hex chars of the SHA-1).
struct ExplorePhoto: View {
    let hash: String

    var body: some View {
        Image("explore_\(hash)")
            .resizable()
            .scaledToFill()
    }
}
