import SwiftUI

// MARK: - Buttons

/// Full-width capsule button used for Continue, Allow Location and Get Started.
struct WYLDPrimaryButtonStyle: ButtonStyle {
    var fill: Color = WYLD.Palette.forest
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(isEnabled ? Color.white : WYLD.Palette.mutedGrey)
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.horizontal, WYLD.Spacing.l)
            .background(
                Capsule().fill(isEnabled ? fill : WYLD.Palette.charcoal.opacity(0.08))
            )
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(WYLD.Motion.press, value: configuration.isPressed)
    }
}

/// Neutral rounded-rectangle button used for Google / Email sign-in.
struct WYLDSecondaryButtonStyle: ButtonStyle {
    var fill: Color = .white
    var stroke: Color = WYLD.Palette.charcoal.opacity(0.12)

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(WYLD.Palette.charcoal)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(RoundedRectangle(cornerRadius: WYLD.Radius.control, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: WYLD.Radius.control, style: .continuous).strokeBorder(stroke))
            .contentShape(RoundedRectangle(cornerRadius: WYLD.Radius.control, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(WYLD.Motion.press, value: configuration.isPressed)
    }
}
