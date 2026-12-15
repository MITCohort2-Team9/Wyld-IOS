import SwiftUI
import CoreText

// Registers the bundled pixel font once at launch
enum AppFonts {
    static func register() {
        guard let url = Bundle.main.url(forResource: "Jersey10-Regular", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

// Jersey 10 at a fixed size: the ticket is a printed object, so the whole ticket scales instead
extension Font {
    static func pixel(_ size: CGFloat) -> Font { .custom("Jersey10-Regular", fixedSize: size) }
}
