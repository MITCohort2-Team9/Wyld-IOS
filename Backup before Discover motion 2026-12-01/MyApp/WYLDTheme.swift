// WYLD — Discover design tokens, generated from Figma (HIGH-FIDELITY REDESIGN — REVIEW, Section 11).
// Add WYLDDiscover.xcassets to your target, then use e.g. Color.wyld.forest, Image(wyld: .heart), DiscoverPhoto.visapurFort.images.

import SwiftUI

extension Color {
    enum wyld {
        // MARK: Brand
        /// #244C35 — Primary brand / CTA fill (Schedule trek), selected tab icon + label, main route line
        static let forest = Color("Colors/forest")
        /// #376B49 — Secondary green text & buttons (personalised reason, Open map)
        static let forestMid = Color("Colors/forestMid")
        /// #DCE9DF — Selected tab pill background, Download button background
        static let forestTint = Color("Colors/forestTint")
        /// #1E2A22 — Card / hero background while the photo loads
        static let photoPlaceholder = Color("Colors/photoPlaceholder")
        // MARK: Text
        /// #171717 — Titles, body, icons on light surfaces
        static let textPrimary = Color("Colors/textPrimary")
        /// #858585 — Meta lines, stat labels, unselected tab icon + label
        static let textSecondary = Color("Colors/textSecondary")
        /// #5F5F5F — Notes, map attribution
        static let textTertiary = Color("Colors/textTertiary")
        /// #FFFFFF — Card title over photography
        static let textOnPhoto = Color("Colors/textOnPhoto")
        /// #FFFFFF @ 85% — Card meta line over photography
        static let textOnPhotoSecondary = Color("Colors/textOnPhotoSecondary")
        // MARK: Surface
        /// #FFFFFF — Screen + detail sheet background
        static let background = Color("Colors/background")
        /// #F5F5F3 — Weather card, difficulty note card
        static let surfaceMuted = Color("Colors/surfaceMuted")
        /// #E7E7E7 — Hairlines, tab bar + chip outlines
        static let separator = Color("Colors/separator")
        /// #D9D9D9 — Sheet grabber
        static let grabber = Color("Colors/grabber")
        // MARK: Overlay
        /// #FFFFFF @ 88% — Genre tag background on the card photo
        static let tagOnPhoto = Color("Colors/tagOnPhoto")
        /// #FFFFFF @ 22% — km / time / rating pills on the card photo
        static let pillOnPhoto = Color("Colors/pillOnPhoto")
        /// #FFFFFF @ 35% — Glass circle buttons (back, share, heart) over the photo
        static let glassButton = Color("Colors/glassButton")
        // MARK: Difficulty
        /// #2F8F5B — Easy pill + Level stat
        static let difficultyEasy = Color("Colors/difficultyEasy")
        /// #C27C0E — Moderate pill + Level stat
        static let difficultyModerate = Color("Colors/difficultyModerate")
        /// #C0392B — Hard pill + Level stat
        static let difficultyHard = Color("Colors/difficultyHard")
        // MARK: Status
        /// #F5B400 — Rating star, sun symbol
        static let rating = Color("Colors/rating")
        /// #9A5B00 — Know before you go title / chevron
        static let alertText = Color("Colors/alertText")
        /// #FBF1E2 — Know before you go + placeholder-data note background
        static let alertBackground = Color("Colors/alertBackground")
        // MARK: Weather
        /// #3A8DDE — Rain streaks
        static let weatherRain = Color("Colors/weatherRain")
        /// #8E9AA6 — Rain cloud
        static let weatherCloudDark = Color("Colors/weatherCloudDark")
        /// #A7B0BA — Plain cloud
        static let weatherCloudLight = Color("Colors/weatherCloudLight")
        // MARK: Map
        /// #9FB394 — Illustrated map contours
        static let mapContour = Color("Colors/mapContour")
        /// #C0612B — Long route
        static let routeLong = Color("Colors/routeLong")
        /// #5B7FA6 — Sunrise / nature route
        static let routeSunrise = Color("Colors/routeSunrise")
    }
}

/// Custom Discover icons (vector, from Figma). `sfSymbol` is the closest system symbol if you prefer SF Symbols.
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

extension Image {
    init(wyld icon: WYLDIcon) { self.init(icon.rawValue) }
}

/// Discover card photos (4 per destination, cycled on tap).
enum DiscoverPhoto: String, CaseIterable {
    case visapurFort = "visapur-fort"
    case kaasPlateau = "kaas-plateau"
    case plusValley = "plus-valley"
    case devkundWaterfall = "devkund-waterfall"

    var imageNames: [String] { (1...4).map { "Photos/\(rawValue)-\($0)" } }
    var images: [Image] { imageNames.map { Image($0) } }
}

extension Color.wyld {
    /// Community difficulty → colour (pill + Level stat).
    static func difficulty(_ level: String) -> Color {
        switch level.lowercased() {
        case "easy": return difficultyEasy
        case "moderate": return difficultyModerate
        default: return difficultyHard
        }
    }
}
