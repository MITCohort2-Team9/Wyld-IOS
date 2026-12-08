import SwiftUI
import UIKit
import CoreText

// Fonts for the Explore screens. Every helper renders in the one WYLD typeface (NewspaperFont).
// Inter is bundled in Resources/Fonts and registered at runtime.
enum ExploreFont {
    private static let wght = 0x7767_6874  // 'wght'

    // Registers the bundled Inter once, for this process only.
    static let registerOnce: Void = {
        guard let url = Bundle.main.url(forResource: "Inter", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()

    // Anek Latin — ExtraBold (800) or Bold (700).
    static func anek(_ size: CGFloat, weight: CGFloat) -> Font {
        NewspaperFont.fixed(size)
    }

    // Martian Mono — SemiBold (600) or Medium (500).
    static func martian(_ size: CGFloat, weight: CGFloat) -> Font {
        NewspaperFont.fixed(size)
    }

    // Inter — Regular = 400 (variable font, weight set through the 'wght' axis).
    static func inter(_ size: CGFloat, weight: CGFloat = 400) -> Font {
        NewspaperFont.fixed(size)
    }

    // Named Figma text styles
    static let displayL = WyldType.displayFixed(38)     // GS/Display L — vintage headline face
    static let titleS = WyldType.displayFixed(23)       // GS/Title S — vintage headline face
    static let stamp = martian(11, weight: 600)          // GS/Stamp (tracking 0.66, uppercase)
}
