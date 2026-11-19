import SwiftUI

/// Photo tile with a subtle dark overlay and the category name at the bottom.
/// Selected: sage border + forest-green checkmark, with a selection haptic.
struct InterestTile: View {
    let category: InterestCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Color.clear
                .aspectRatio(0.9, contentMode: .fit)
                .overlay {
                    AssetImage(name: category.imageName, fallbackSymbol: category.placeholderSymbol)
                        .scaledToFill()
                }
                .clipped()
                .overlay {
                    LinearGradient(colors: [.black.opacity(0.05), .black.opacity(0.65)],
                                   startPoint: .center, endPoint: .bottom)
                }
                .overlay(alignment: .bottomLeading) {
                    Text(category.title)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .padding(10)
                }
                .overlay(alignment: .topTrailing) {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(WYLD.Palette.forest))
                            .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: 1.5))
                            .padding(8)
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(WYLD.Palette.sage, lineWidth: isSelected ? 3 : 0)
                )
                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(TilePressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(category.title)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .sensoryFeedback(.selection, trigger: isSelected)
    }
}

private struct TilePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(WYLD.Motion.press, value: configuration.isPressed)
    }
}
