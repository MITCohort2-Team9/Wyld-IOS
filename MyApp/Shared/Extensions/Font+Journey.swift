import SwiftUI

// Legacy helper names; all render in the one WYLD typeface (AppFont).
extension Font {
    // Playfair Display Bold (titles).
    static func playfair(_ size: CGFloat) -> Font { AppFont.fixed(size) }
    // Anek Latin Bold or ExtraBold.
    static func anek(_ size: CGFloat, extraBold: Bool = false) -> Font {
        AppFont.fixed(size)
    }
    // Martian Mono Medium or SemiBold (labels and numbers).
    static func martian(_ size: CGFloat, semibold: Bool = false) -> Font {
        AppFont.fixed(size)
    }
}
