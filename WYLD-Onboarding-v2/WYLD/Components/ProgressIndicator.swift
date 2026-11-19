import SwiftUI

/// Shared header for the two-step setup (Screen 5 = 1 OF 2, Screen 6 = 2 OF 2):
/// back button · centred logo · step label, with a thin two-segment bar below.
struct OnboardingHeader: View {
    let step: Int          // 1 or 2
    let totalSteps: Int    // 2
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: WYLD.Spacing.s) {
            ZStack {
                WYLDHeaderLogo()                       // truly centred, independent of side items
                HStack {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(WYLD.Palette.charcoal)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(WYLD.Palette.charcoal.opacity(0.06)))
                            .frame(width: 44, height: 44)   // 44 pt touch target
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Go back")
                    Spacer()
                    Text("\(step) OF \(totalSteps)")
                        .font(.footnote.weight(.semibold))
                        .kerning(0.6)
                        .foregroundStyle(WYLD.Palette.charcoal.opacity(0.8))
                        .accessibilityLabel("Step \(step) of \(totalSteps)")
                }
            }
            .frame(height: 44)

            StepProgressBar(step: step, total: totalSteps)
        }
        .padding(.horizontal, WYLD.Spacing.margin - 8)
    }
}

struct StepProgressBar: View {
    let step: Int
    let total: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...total, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? WYLD.Palette.forest : WYLD.Palette.charcoal.opacity(0.12))
                    .frame(height: 4)
            }
        }
        .padding(.horizontal, 8)
        .animation(WYLD.Motion.standard, value: step)
        .accessibilityHidden(true)
    }
}

/// Short curved accent stroke under headings (Screens 3, 5 and 6 references).
struct HeadingAccent: View {
    var color: Color = WYLD.Palette.forest
    var body: some View {
        Path { p in
            p.move(to: CGPoint(x: 0, y: 4))
            p.addQuadCurve(to: CGPoint(x: 44, y: 2), control: CGPoint(x: 22, y: 0))
        }
        .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
        .frame(width: 44, height: 6)
        .accessibilityHidden(true)
    }
}

/// Segmented progress used by the introductory story (one segment per slide).
/// `fraction` is how far the current segment has filled (0…1).
struct StoryProgressBar: View {
    let count: Int
    let current: Int
    let fraction: Double

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { i in
                GeometryReader { geo in
                    Capsule().fill(WYLD.Palette.cream.opacity(0.3))
                        .overlay(alignment: .leading) {
                            Capsule().fill(WYLD.Palette.cream)
                                .frame(width: geo.size.width * fill(for: i))
                        }
                }
                .frame(height: 3)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Slide \(current + 1) of \(count)")
    }

    private func fill(for i: Int) -> CGFloat {
        if i < current { return 1 }
        if i > current { return 0 }
        return CGFloat(min(1, max(0, fraction)))
    }
}
