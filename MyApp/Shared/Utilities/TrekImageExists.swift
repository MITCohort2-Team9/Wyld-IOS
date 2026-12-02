import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// True when the asset catalog has an image with this name (photos are added after export from Figma).
func trekImageExists(_ name: String) -> Bool {
    #if canImport(UIKit)
    return UIImage(named: name) != nil
    #elseif canImport(AppKit)
    return NSImage(named: name) != nil
    #else
    return false
    #endif
}
