import SwiftUI

// Two-option segmented control with a sliding white thumb ("Just me" / "Group trek").
struct WhoIsGoingControl: View {
    @Binding var isGroup: Bool
    // For the dark My Journey screens.
    var onDark = false
    @Namespace private var thumb

    var body: some View {
        HStack(spacing: 0) {
            option("Just me", selected: !isGroup) { isGroup = false }
            option("Group trek", selected: isGroup) { isGroup = true }
        }
        .padding(3)
        .background(onDark ? Color.white.opacity(0.10) : Color.wyld.surfaceMuted, in: Capsule())
        .sensoryFeedback(.selection, trigger: isGroup)
    }

    // One half of the switch.
    private func option(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.spring(duration: 0.3, bounce: 0.15)) { action() }
        } label: {
            Text(title)
                .font(AppFont.system(size: 14, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? JourneyStyle.ink : (onDark ? JourneyStyle.text.opacity(0.7) : Color.wyld.textSecondary))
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
