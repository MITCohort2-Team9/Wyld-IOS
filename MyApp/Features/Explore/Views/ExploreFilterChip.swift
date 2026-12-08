import SwiftUI
import UIKit

// Filters-sheet chip: h36, r18, px15. Off = 1 pt ink@28% border; on = ink fill, #F4EFE4 text.
struct ExploreFilterChip: View {
    let label: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(NewspaperFont.system(size: 15, weight: .semibold))
                .foregroundStyle(isOn ? ExploreColor.bgBase : ExploreColor.textPrimary)
                .padding(.horizontal, 15)
                .frame(height: 36)
                .background(Capsule().fill(isOn ? ExploreColor.textPrimary : .clear))
                .overlay(Capsule().strokeBorder(isOn ? ExploreColor.textPrimary : ExploreColor.textPrimary.opacity(0.28), lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.18), value: isOn)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
