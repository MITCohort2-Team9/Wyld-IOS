import SwiftUI

// Reusable components mirroring the "GS / …" components in Figma.

// MARK: - GS / Button / Primary (ledge)

/// Red face sitting on a dark ledge; the face drops onto the ledge when pressed.
struct LedgeButtonStyle: ButtonStyle {
    var face: Color = WyldColor.actionPrimary
    var foreground: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 26)
                .fill(WyldColor.actionLedge)
                .frame(height: 52)
                .offset(y: 4)
            configuration.label
                .font(NewspaperFont.font(.headline))
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(face, in: RoundedRectangle(cornerRadius: 26))
                .offset(y: pressed ? 4 : 0)
        }
        .frame(height: 56, alignment: .top)
        .animation(.spring(duration: 0.15), value: pressed)
        .sensoryFeedback(.impact(weight: .light), trigger: pressed) { _, new in new }
    }
}

struct PrimaryLedgeButton: View {
    let title: String
    var systemImage: String?
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage).font(NewspaperFont.system(size: 16, weight: .semibold))
                }
                Text(title)
            }
        }
        .buttonStyle(LedgeButtonStyle(face: isEnabled ? WyldColor.actionPrimary : WyldColor.textTertiary))
        .disabled(!isEnabled)
    }
}

// MARK: - GS / Button / Tertiary

struct TertiaryButton: View {
    let title: String
    var color: Color = WyldColor.actionPrimaryText
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .font(NewspaperFont.font(.headline))
            .foregroundStyle(color)
            .frame(minHeight: 44)
            .padding(.horizontal, 12)
    }
}

// MARK: - Pill buttons (Pause / Camera / Resume / End trek / Finish)

enum PillKind {
    case neutral, primary, dangerSoft, violet, ink

    var background: Color {
        switch self {
        case .neutral: WyldColor.fillSegmented
        case .primary: WyldColor.actionPrimary
        case .dangerSoft: WyldColor.actionDangerSoft
        case .violet: WyldColor.rewardViolet
        case .ink: WyldColor.lineInk
        }
    }

    var foreground: Color {
        switch self {
        case .neutral: WyldColor.textPrimary
        case .primary, .violet, .ink: .white
        case .dangerSoft: WyldColor.actionPrimary
        }
    }
}

struct PillButton: View {
    let title: String
    var systemImage: String?
    var kind: PillKind = .neutral
    var height: CGFloat = 44
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage).font(NewspaperFont.system(size: 13, weight: .semibold))
                }
                Text(title).font(NewspaperFont.font(.subheadline).weight(.semibold))
            }
            .foregroundStyle(kind.foreground)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(kind.background, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Glass

struct GlassBackground<S: Shape>: ViewModifier {
    let shape: S
    var shadowRadius: CGFloat = 8
    var shadowY: CGFloat = 4

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: shape)
            .background(WyldColor.glassFill, in: shape)
            .overlay(shape.stroke(WyldColor.lineGlassRim, lineWidth: 0.5))
            .shadow(color: .black.opacity(0.12), radius: shadowRadius / 2, y: shadowY)
    }
}

extension View {
    func glass<S: Shape>(_ shape: S, shadowRadius: CGFloat = 8, shadowY: CGFloat = 4) -> some View {
        modifier(GlassBackground(shape: shape, shadowRadius: shadowRadius, shadowY: shadowY))
    }
}

/// GS / Nav button (glass 44)
struct GlassCircleButton: View {
    let systemImage: String
    var size: CGFloat = 44
    var iconSize: CGFloat = 17
    var accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(NewspaperFont.system(size: iconSize, weight: .semibold))
                .foregroundStyle(WyldColor.textPrimary)
                .frame(width: size, height: size)
                .glass(Circle(), shadowRadius: 5, shadowY: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

// MARK: - Sheets

struct SheetGrabber: View {
    var body: some View {
        Capsule()
            .fill(WyldColor.fillGrabber)
            .frame(width: 36, height: 5)
            .accessibilityHidden(true)
    }
}

struct WyldProgressBar: View {
    let value: Double
    var tint: Color = WyldColor.routeMain

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(WyldColor.lineSeparator)
                Capsule().fill(tint)
                    .frame(width: max(0, min(1, value)) * proxy.size.width)
            }
        }
        .frame(height: 6)
        .animation(.easeOut(duration: 0.4), value: value)
        .accessibilityElement()
        .accessibilityValue("\(Int((value * 100).rounded())) percent")
    }
}

/// Mono uppercase tag (e.g. "AVAILABLE · CHECKPOINT 2").
struct StampTag: View {
    let text: String
    var foreground: Color = WyldColor.rewardViolet
    var background: Color = WyldColor.rewardVioletSoft

    var body: some View {
        Text(text)
            .stampStyle(foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(background, in: RoundedRectangle(cornerRadius: 7))
    }
}

/// Small rounded status chip (e.g. "✓ Offline ready").
struct StatusChip: View {
    let text: String
    var systemImage: String?
    var foreground: Color = WyldColor.statusSuccess
    var background: Color = WyldColor.statusSuccessSoft

    var body: some View {
        HStack(spacing: 5) {
            if let systemImage {
                Image(systemName: systemImage).font(NewspaperFont.system(size: 10, weight: .bold))
            }
            Text(text).font(NewspaperFont.font(.caption))
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(background, in: Capsule())
    }
}

/// White grouped list container with a separator border (Facts / Attached automatically).
struct FactList<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(WyldColor.lineSeparator, lineWidth: 1))
    }
}

struct FactRow: View {
    let systemImage: String
    let label: String
    let value: String
    var labelWidth: CGFloat = 96
    var valueColor: Color = WyldColor.textPrimary
    var verticalPadding: CGFloat = 10

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: systemImage)
                .font(NewspaperFont.system(size: 12, weight: .medium))
                .foregroundStyle(WyldColor.textSecondary)
                .frame(width: 15)
            Text(label)
                .font(NewspaperFont.font(.footnote))
                .foregroundStyle(WyldColor.textSecondary)
                .frame(width: labelWidth, alignment: .leading)
            Text(value)
                .font(NewspaperFont.font(.footnote).weight(.semibold))
                .foregroundStyle(valueColor)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, verticalPadding)
        .accessibilityElement(children: .combine)
    }
}

/// Floating dark capsule toast used for "Back online · synced", offline notices, etc.
struct InkToast: View {
    let text: String
    var systemImage: String?

    var body: some View {
        HStack(spacing: 8) {
            if let systemImage {
                Image(systemName: systemImage).font(NewspaperFont.system(size: 12, weight: .semibold))
            }
            Text(text).font(NewspaperFont.font(.footnote).weight(.semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(WyldColor.lineInk, in: Capsule())
        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
    }
}

/// Text field matching "GS / Text field".
struct WyldTextField: View {
    let placeholder: String
    @Binding var text: String

    var body: some View {
        TextField(placeholder, text: $text, axis: .vertical)
            .font(NewspaperFont.font(.body))
            .foregroundStyle(WyldColor.textPrimary)
            .lineLimit(1...4)
            .padding(.horizontal, 15)
            .padding(.vertical, 14)
            .frame(minHeight: 52)
            .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(WyldColor.lineSeparator, lineWidth: 1))
    }
}

/// Bottom-attached panel with rounded top corners (Quest panel, confirm sheets).
struct BottomPanel<Content: View>: View {
    var spacing: CGFloat = 10
    var alignment: HorizontalAlignment = .leading
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: alignment, spacing: spacing) {
            SheetGrabber().frame(maxWidth: .infinity)
            content
        }
        .padding(.top, 8)
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                .fill(WyldColor.bgSurface)
                .shadow(color: .black.opacity(0.16), radius: 7, y: -4)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
