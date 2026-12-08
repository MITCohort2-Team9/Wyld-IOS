import SwiftUI

// Two-option segmented control with a sliding white thumb ("Just me" / "Group trek").
struct WhoIsGoingControl: View {
    @Binding var isGroup: Bool
    @Namespace private var thumb

    var body: some View {
        HStack(spacing: 0) {
            option("Just me", selected: !isGroup) { isGroup = false }
            option("Group trek", selected: isGroup) { isGroup = true }
        }
        .padding(3)
        .background(Color.wyld.surfaceMuted, in: Capsule())
        .sensoryFeedback(.selection, trigger: isGroup)
    }

    // One half of the switch.
    private func option(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.spring(duration: 0.3, bounce: 0.15)) { action() }
        } label: {
            Text(title)
                .font(NewspaperFont.system(size: 14, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.wyld.textPrimary : Color.wyld.textSecondary)
                .frame(maxWidth: .infinity).frame(height: 36)
                .background {
                    if selected {
                        Capsule().fill(.white)
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 1)
                            .matchedGeometryEffect(id: "thumb", in: thumb)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
