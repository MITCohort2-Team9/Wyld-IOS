import SwiftUI

// Demo content: photos from Wikimedia Commons (see PhotoCredits.md); each set shows its own destination.
// Trek photos, named Photos/<trek id>-1…n. Treks with fewer genuine photos have shorter sets.
enum DiscoverPhoto: String, CaseIterable {
    case visapurFort = "visapur-fort"
    case lohagadFort = "lohagad-fort"
    case rajmachiFort = "rajmachi-fort"
    case sinhagadFort = "sinhagad-fort"
    case rajgadFort = "rajgad-fort"
    case tornaFort = "torna-fort"
    case tikonaFort = "tikona-fort"
    case harishchandragad = "harishchandragad"
    case kaasPlateau = "kaas-plateau"
    case plusValley = "plus-valley"
    case devkundWaterfall = "devkund-waterfall"
    case andharban = "andharban"

    // How many licensed photos the set has.
    var count: Int {
        switch self {
        case .devkundWaterfall: 3
        case .plusValley: 2
        default: 4
        }
    }

    var imageNames: [String] { (1...count).map { "Photos/\(rawValue)-\($0)" } }
    var images: [Image] { imageNames.map { Image($0) } }
}
