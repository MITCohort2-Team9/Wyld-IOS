import SwiftUI

// Custom Discover icons (vector, from Figma). `sfSymbol` is the closest system symbol if you prefer SF Symbols.
enum WYLDIcon: String, CaseIterable {
    case tabDiscover = "Icons/tab-discover"   // Discover tab
    case tabMyJourney = "Icons/tab-my-journey"   // My Journey tab
    case tabCommunity = "Icons/tab-community"   // Community tab
    case search = "Icons/search"   // Search / Explore tab
    case heart = "Icons/heart"   // Save (off)
    case heartFill = "Icons/heart-fill"   // Save (on)
    case back = "Icons/back"   // Back
    case share = "Icons/share"   // Share
    case chevronDown = "Icons/chevron-down"   // Know before you go toggle
    case weatherCloudRain = "Icons/weather-cloud-rain"   // Weather · showers
    case weatherCloud = "Icons/weather-cloud"   // Weather · cloudy
    case weatherSun = "Icons/weather-sun"   // Weather · clear

    var sfSymbol: String {
        switch self {
        case .tabDiscover: return "safari"
        case .tabMyJourney: return "ticket"
        case .tabCommunity: return "person.2"
        case .search: return "magnifyingglass"
        case .heart: return "heart"
        case .heartFill: return "heart.fill"
        case .back: return "chevron.left"
        case .share: return "square.and.arrow.up"
        case .chevronDown: return "chevron.down"
        case .weatherCloudRain: return "cloud.rain.fill"
        case .weatherCloud: return "cloud.fill"
        case .weatherSun: return "sun.max.fill"
        }
    }
}

// Image(wyld: .heart) loads a WYLD icon.
extension Image {
    init(wyld icon: WYLDIcon) { self.init(icon.rawValue) }
}
