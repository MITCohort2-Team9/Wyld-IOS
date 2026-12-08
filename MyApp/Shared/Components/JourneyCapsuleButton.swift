import SwiftUI

// Capsule action button (Open memory, Turn over, Directions, …).
struct JourneyCapsuleButton: View {
    let title: String
    var systemImage: String? = nil
    var width: CGFloat? = nil
    var height: CGFloat = 44
    var fill: Color = JourneyStyle.laterite
    var tint: Color = .white
    var font: Font = NewspaperFont.system(size: 15, weight: .semibold)
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title)
            }
            .font(font)
            .foregroundStyle(tint)
            .frame(maxWidth: width == nil ? .infinity : nil)
            .frame(width: width, height: height)
            .background(fill, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
    }
}
