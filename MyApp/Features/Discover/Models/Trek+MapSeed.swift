import SwiftUI

// Seed for the trail map drawing.
extension Trek {
    // Stable per-trek seed for the illustrated map.
    var mapSeed: UInt64 { id.unicodeScalars.reduce(UInt64(5381)) { ($0 &* 33) &+ UInt64($1.value) } }
}
