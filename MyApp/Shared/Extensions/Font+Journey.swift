import SwiftUI

// Bundled OFL fonts (registered in MyApp-Info.plist › UIAppFonts).
extension Font {
    // Playfair Display Bold (titles).
    static func playfair(_ size: CGFloat) -> Font { .custom("PlayfairDisplay-Bold", fixedSize: size) }
    // Anek Latin Bold or ExtraBold.
    static func anek(_ size: CGFloat, extraBold: Bool = false) -> Font {
        .custom(extraBold ? "AnekLatin-ExtraBold" : "AnekLatin-Bold", fixedSize: size)
    }
    // Martian Mono Medium or SemiBold (labels and numbers).
    static func martian(_ size: CGFloat, semibold: Bool = false) -> Font {
        .custom(semibold ? "MartianMono-SemiBold" : "MartianMono-Medium", fixedSize: size)
    }
}
