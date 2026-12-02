import SwiftUI

// Boarding-pass identity for a destination (ink + paper colours, airport-style code).
struct PassStyle: Hashable {
    let code: String
    let genre: String
    let ink: UInt32
    let paper: UInt32
}
