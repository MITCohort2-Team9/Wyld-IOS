import SwiftUI

// The Saved stack. Tapping the front pass opens the Schedule sheet.
struct SavedStack: View {
    let saved: [SavedTrek]
    let onPickDay: (SavedTrek) -> Void

    var body: some View {
        if saved.isEmpty {
            JourneyEmptyState(text: "Nothing saved yet. Tap the heart on a Discover card to keep it here.")
        } else {
            PassStack(cards: saved, slots: StackSlot.saved(count:), caption: \.caption, face: { item, isFront in
                SavedPassFace(saved: item)
                    .overlay(alignment: .topLeading) {
                        if isFront {
                            // The "Pick a day" pill is part of the artwork; this makes it a real button.
                            GeometryReader { geo in
                                Button { onPickDay(item) } label: { Color.clear }
                                    .frame(width: geo.size.width * 0.25, height: geo.size.height * 0.16)
                                    .offset(x: geo.size.width * 0.12, y: geo.size.height * 0.75)
                                    .accessibilityLabel("Pick a day")
                            }
                        }
                    }
            }, onOpen: onPickDay)
        }
    }
}
