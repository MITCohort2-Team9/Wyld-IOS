import SwiftUI

// Round glass button used across My Journey (white @10% by default).
struct JourneyCircleButton: View {
    let systemImage: String
    var size: CGFloat = 44
    var fill: Color = JourneyStyle.glass
    var tint: Color = JourneyStyle.text
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(NewspaperFont.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background(fill, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(label)
    }
}
