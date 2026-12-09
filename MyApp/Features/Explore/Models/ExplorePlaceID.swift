import SwiftUI

// Every place in Explore: the same treks as Discover (ids map to `Trek.id`).
enum ExplorePlaceID: String, CaseIterable, Hashable, Codable, Sendable {
    case visapur = "visapur-fort", lohagad = "lohagad-fort", rajmachi = "rajmachi-fort"
    case sinhagad = "sinhagad-fort", rajgad = "rajgad-fort", torna = "torna-fort", tikona = "tikona-fort"
    case harishchandragad = "harishchandragad", kaas = "kaas-plateau", plusValley = "plus-valley"
    case devkund = "devkund-waterfall", andharban = "andharban"

    var trekID: String { rawValue }
    var trek: Trek { Trek.all.first { $0.id == rawValue }! }
}
