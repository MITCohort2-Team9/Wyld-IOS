import SwiftUI
import Observation

// Which trek is in front of the Discover deck, and where every other card sits around it.
@Observable
final class DiscoverViewModel {
    let treks = Trek.all
    // Index of the front card in `treks`.
    var index = 0

    // The trek on the front card.
    var current: Trek { treks[index] }

    // The "1 / 4" counter in the header.
    var counterText: String { "\(index + 1) / \(treks.count)" }

    // Position of card `i` relative to the front card: -1 (left peek), 0 (front), 1, 2 (right peeks).
    func relativePosition(of i: Int) -> Int {
        let n = treks.count
        guard n > 0 else { return 0 }
        var r = (i - index + n) % n
        if r > n - 2 { r -= n }          // the last card wraps round to the left peek
        return r
    }

    // Moves the front card forward (+1) or back (-1), looping at both ends.
    func move(by delta: Int) {
        let n = treks.count
        index = (index + delta + n) % n
    }
}
