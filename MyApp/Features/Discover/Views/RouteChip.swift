import SwiftUI

// Route option on the trail page ("Main", "Long" …).
struct RouteChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(NewspaperFont.system(size: 14, weight: .semibold))
                .foregroundStyle(isSelected ? Color.white : Color.wyld.textPrimary)
                .padding(.horizontal, 14).frame(height: 36)
                .background {
                    if isSelected { Capsule().fill(Color.wyld.forest) }
                    else { Capsule().stroke(Color.wyld.separator) }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
