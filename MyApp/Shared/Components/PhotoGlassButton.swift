import SwiftUI

// Liquid Glass circle used for back / share / heart controls over photography.
struct PhotoGlassButton: View {
    let systemImage: String
    var tint: Color = Color.wyld.textPrimary
    var size: CGFloat = 40
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(NewspaperFont.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
    }
}
