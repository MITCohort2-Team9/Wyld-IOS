import SwiftUI

// A community report shown under "What to expect now".
struct CommunityFind: Hashable {
    // What was spotted; picks the icon.
    enum Kind: Hashable { case bird, flower, frog, butterfly, plant }
    let kind: Kind
    let name: String
    let quote: String
    let when: String

    var symbol: String {
        switch kind {
        case .bird: return "bird.fill"
        case .flower: return "camera.macro"
        case .frog: return "tortoise.fill"
        case .butterfly: return "ladybug.fill"
        case .plant: return "leaf.fill"
        }
    }
}
