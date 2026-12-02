import SwiftUI

// Discover card photos (4 per destination, cycled on tap).
enum DiscoverPhoto: String, CaseIterable {
    case visapurFort = "visapur-fort"
    case kaasPlateau = "kaas-plateau"
    case plusValley = "plus-valley"
    case devkundWaterfall = "devkund-waterfall"

    var imageNames: [String] { (1...4).map { "Photos/\(rawValue)-\($0)" } }
    var images: [Image] { imageNames.map { Image($0) } }
}
