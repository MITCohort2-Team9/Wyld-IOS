import SwiftUI
import UIKit

// Circle white 88%, shadow y2 σ4 12%; heart stroke 1.8 (#171717) or filled #E0464E.
struct ExploreSaveHeart: View {
    let isOn: Bool
    var size: CGFloat = 40
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Color.white.opacity(0.88))
                    .exploreShadow(opacity: 0.12, radius: 4, y: 2)
                ExploreHeartShape()
                    .fill(isOn ? ExploreColor.heart : .clear)
                ExploreHeartShape()
                    .stroke(isOn ? ExploreColor.heart : ExploreColor.detailInk,
                            style: StrokeStyle(lineWidth: 1.8 * size / 40, lineJoin: .round))
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.3), value: isOn)
        .accessibilityLabel(isOn ? "Saved" : "Save")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
