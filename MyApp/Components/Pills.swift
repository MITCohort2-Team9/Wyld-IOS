import SwiftUI

/// Capsule tag drawn over a photo (e.g. "Fort · best in monsoon").
struct PhotoTagPill: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.wyld.textPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.wyld.tagOnPhoto, in: Capsule())
    }
}

/// Stat capsule over a photo. Difficulty uses a solid fill (Easy green / Moderate amber / Hard red).
struct PhotoStatPill: View {
    let text: String
    var fill: Color? = nil

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Color.wyld.textOnPhoto)
            .padding(.horizontal, 10)
            .frame(height: 26)
            .background {
                if let fill {
                    Capsule().fill(fill)
                } else {
                    Capsule().fill(.black.opacity(0.28)).background(.ultraThinMaterial, in: Capsule())
                }
            }
            .environment(\.colorScheme, .dark)
    }
}

/// Liquid Glass circle used for back / share / heart controls over photography.
struct GlassCircleButton: View {
    let systemImage: String
    var tint: Color = Color.wyld.textPrimary
    var size: CGFloat = 40
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
    }
}

/// Heart that bounces when toggled. Used on the card, the detail hero and the detail bottom bar.
struct SaveHeartButton: View {
    let isSaved: Bool
    var size: CGFloat = 40
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isSaved ? "heart.fill" : "heart")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(isSaved ? Color.wyld.difficultyHard : Color.wyld.textPrimary)
                .symbolEffect(.bounce, value: isSaved)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .sensoryFeedback(.impact(weight: .light), trigger: isSaved)
        .accessibilityLabel(isSaved ? "Saved" : "Save")
    }
}

/// One column in "Trek information".
struct TrekStatBlock: View {
    let value: String
    let label: String
    var valueColor: Color = Color.wyld.textPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(Color.wyld.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Full-width primary capsule button ("SCHEDULE TREK").
struct PrimaryCapsuleButton: View {
    let title: String
    var isFilled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .tracking(1)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .foregroundStyle(isFilled ? Color.white : Color.wyld.forest)
                .background(isFilled ? Color.wyld.forest : Color.white, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
    }
}

/// Subtle press feedback for custom buttons.
struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
