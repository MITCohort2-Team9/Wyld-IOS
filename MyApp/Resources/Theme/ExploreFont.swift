import SwiftUI
import UIKit

// Fonts for the Explore screens. Every helper renders in SF Pro (AppFont).
enum ExploreFont {
    // Kept for existing callers; there is nothing to register with SF Pro.
    static let registerOnce: Void = ()

    // Anek Latin — ExtraBold (800) or Bold (700).
    static func anek(_ size: CGFloat, weight: CGFloat) -> Font {
        AppFont.fixed(size, weight: AppFont.weight(weight))
    }

    // Martian Mono — SemiBold (600) or Medium (500).
    static func martian(_ size: CGFloat, weight: CGFloat) -> Font {
        AppFont.fixed(size, weight: AppFont.weight(weight))
    }

    // Inter — Regular = 400 (variable font, weight set through the 'wght' axis).
    static func inter(_ size: CGFloat, weight: CGFloat = 400) -> Font {
        AppFont.fixed(size, weight: AppFont.weight(weight))
    }

    // Named Figma text styles
    static let displayL = WyldType.displayFixed(38)     // GS/Display L — SF Pro Bold
    static let titleS = WyldType.displayFixed(23)       // GS/Title S — SF Pro Bold
    static let stamp = martian(11, weight: 600)          // GS/Stamp (tracking 0.66, uppercase)
}
