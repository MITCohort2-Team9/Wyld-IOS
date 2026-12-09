import SwiftUI

// The Saved stack. Tapping the front pass opens the Schedule sheet.
struct SavedStack: View {
    let saved: [SavedTrek]
    var onFront: ((SavedTrek) -> Void)? = nil
    let onPickDay: (SavedTrek) -> Void

    var body: some View {
        if saved.isEmpty {
            JourneyEmptyState(text: "Nothing saved yet. Tap the heart on a Discover card to keep it here.")
        } else {
            PassStack(cards: saved, slots: StackSlot.saved(count:), caption: \.caption, face: { item, _ in
                SavedPassFace(saved: item)
            }, onFront: onFront, onOpen: onPickDay)
        }
    }
}
