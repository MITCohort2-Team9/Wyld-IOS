import SwiftUI

// "Explore" / category titles — GS/Display L.
struct ExploreDisplayTitle: View {
    let text: String
    var color: Color = ExploreColor.textPrimary

    var body: some View {
        Text(text)
            .font(ExploreFont.displayL)
            .tracking(-0.17)
            .foregroundStyle(color)
            .frame(minHeight: 38, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}
