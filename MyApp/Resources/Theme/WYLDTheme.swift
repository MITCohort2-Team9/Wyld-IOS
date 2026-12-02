import SwiftUI

// The WYLD colours from Figma (Section 11). Use them as Color.wyld.forest and so on.
// The colours live in WYLDDiscover.xcassets/Colors.
extension Color {
    // Namespace for the colours.
    enum wyld {
        // #244C35 — Primary brand / CTA fill (Schedule trek), selected tab icon + label, main route line
        static let forest = Color("Colors/forest")
        // #376B49 — Secondary green text & buttons (personalised reason, Open map)
        static let forestMid = Color("Colors/forestMid")
        // #DCE9DF — Selected tab pill background, Download button background
        static let forestTint = Color("Colors/forestTint")
        // #1E2A22 — Card / hero background while the photo loads
        static let photoPlaceholder = Color("Colors/photoPlaceholder")
        // #171717 — Titles, body, icons on light surfaces
        static let textPrimary = Color("Colors/textPrimary")
        // #858585 — Meta lines, stat labels, unselected tab icon + label
        static let textSecondary = Color("Colors/textSecondary")
        // #5F5F5F — Notes, map attribution
        static let textTertiary = Color("Colors/textTertiary")
        // #FFFFFF — Card title over photography
        static let textOnPhoto = Color("Colors/textOnPhoto")
        // #FFFFFF @ 85% — Card meta line over photography
        static let textOnPhotoSecondary = Color("Colors/textOnPhotoSecondary")
        // #FFFFFF — Screen + detail sheet background
        static let background = Color("Colors/background")
        // #F5F5F3 — Weather card, difficulty note card
        static let surfaceMuted = Color("Colors/surfaceMuted")
        // #E7E7E7 — Hairlines, tab bar + chip outlines
        static let separator = Color("Colors/separator")
        // #D9D9D9 — Sheet grabber
        static let grabber = Color("Colors/grabber")
        // #FFFFFF @ 88% — Genre tag background on the card photo
        static let tagOnPhoto = Color("Colors/tagOnPhoto")
        // #FFFFFF @ 22% — km / time / rating pills on the card photo
        static let pillOnPhoto = Color("Colors/pillOnPhoto")
        // #FFFFFF @ 35% — Glass circle buttons (back, share, heart) over the photo
        static let glassButton = Color("Colors/glassButton")
        // #2F8F5B — Easy pill + Level stat
        static let difficultyEasy = Color("Colors/difficultyEasy")
        // #C27C0E — Moderate pill + Level stat
        static let difficultyModerate = Color("Colors/difficultyModerate")
        // #C0392B — Hard pill + Level stat
        static let difficultyHard = Color("Colors/difficultyHard")
        // #F5B400 — Rating star, sun symbol
        static let rating = Color("Colors/rating")
        // #9A5B00 — Know before you go title / chevron
        static let alertText = Color("Colors/alertText")
        // #FBF1E2 — Know before you go + placeholder-data note background
        static let alertBackground = Color("Colors/alertBackground")
        // #3A8DDE — Rain streaks
        static let weatherRain = Color("Colors/weatherRain")
        // #8E9AA6 — Rain cloud
        static let weatherCloudDark = Color("Colors/weatherCloudDark")
        // #A7B0BA — Plain cloud
        static let weatherCloudLight = Color("Colors/weatherCloudLight")
        // #9FB394 — Illustrated map contours
        static let mapContour = Color("Colors/mapContour")
        // #C0612B — Long route
        static let routeLong = Color("Colors/routeLong")
        // #5B7FA6 — Sunrise / nature route
        static let routeSunrise = Color("Colors/routeSunrise")
    }
}

// Colour helpers.
extension Color.wyld {
    // Community difficulty → colour (pill + Level stat).
    static func difficulty(_ level: String) -> Color {
        switch level.lowercased() {
        case "easy": return difficultyEasy
        case "moderate": return difficultyModerate
        default: return difficultyHard
        }
    }
}
