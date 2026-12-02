import SwiftUI

// Section title on Explore home.
struct ExploreSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(ExploreFont.titleS)
            .foregroundStyle(ExploreColor.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}
