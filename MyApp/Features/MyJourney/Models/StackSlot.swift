import SwiftUI

// One card position in a pass stack, in points below the top of the stack area (Figma y − 150).
struct StackSlot: Equatable {
    let width: CGFloat
    let height: CGFloat
    let y: CGFloat

    static let front = StackSlot(width: 345, height: 176, y: 114)
    // Scheduled: one card behind the front.
    static let scheduledPair = [StackSlot(width: 321, height: 164, y: 30), front]
    // Saved (and any stack of three or more): two cards behind the front.
    static let triple = [StackSlot(width: 311, height: 158, y: 30), StackSlot(width: 328, height: 167, y: 106),
                         StackSlot(width: 345, height: 176, y: 182)]

    // Card positions for the Scheduled stack.
    static func scheduled(count: Int) -> [StackSlot] {
        switch count {
        case 0, 1: [front]
        case 2: scheduledPair
        default: triple
        }
    }

    // Card positions for the Saved stack.
    static func saved(count: Int) -> [StackSlot] {
        switch count {
        case 0, 1: [triple[2]]
        case 2: Array(triple.suffix(2))
        default: triple
        }
    }
}
