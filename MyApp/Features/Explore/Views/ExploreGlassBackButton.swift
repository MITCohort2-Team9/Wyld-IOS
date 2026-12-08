import SwiftUI
import UIKit

// Glass back button on pushed Explore screens.
struct ExploreGlassBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(NewspaperFont.system(size: 17, weight: .semibold))
                .foregroundStyle(ExploreColor.textPrimary)
                .frame(width: 44, height: 44)
                .background(Circle().fill(.ultraThinMaterial))
                .background(Circle().fill(ExploreColor.glassFill))
                .overlay(Circle().strokeBorder(ExploreColor.glassRim, lineWidth: 0.5))
                .exploreShadow(opacity: 0.1, radius: 2.5, y: 2)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back")
    }
}
