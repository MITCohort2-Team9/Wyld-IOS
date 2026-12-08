import SwiftUI

// Start-time chip on the Schedule sheet ("6:30 AM").
struct TimeChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(NewspaperFont.system(size: 14, weight: .medium))
                .foregroundStyle(Color.wyld.textPrimary)
                .padding(.horizontal, 12).frame(height: 36)
                .background {
                    Capsule().fill(isSelected ? Color.wyld.forestTint : .clear)
                    Capsule().stroke(isSelected ? Color.wyld.forest : Color.wyld.separator, lineWidth: isSelected ? 1.5 : 1)
                }
                .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
