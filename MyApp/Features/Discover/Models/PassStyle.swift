import SwiftUI

// Ticket identity for a destination (ink + paper colours, short code, genre line).
struct PassStyle: Hashable {
    let code: String
    let genre: String
    let ink: UInt32
    let paper: UInt32
}
