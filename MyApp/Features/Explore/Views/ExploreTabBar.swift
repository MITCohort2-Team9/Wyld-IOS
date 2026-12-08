import SwiftUI
import UIKit

// The tab bar drawn on Explore sub-screens.
struct ExploreTabBar: View {
    let onSelect: (ExploreExternalRoute) -> Void

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 0.67) {
                tab("Discover", "safari", .discover)
                tab("My Journey", "figure.hiking", .myJourney)
                tab("Community", "person.3", .community)
            }
            .padding(3.5)
            .frame(width: 283, height: 62)
            .background(Capsule().fill(.ultraThinMaterial))
            .background(Capsule().fill(ExploreColor.glassFill))
            .overlay(Capsule().strokeBorder(ExploreColor.glassRim, lineWidth: 0.5))
            .exploreShadow(opacity: 0.12, radius: 8, y: 4)

            Image(systemName: "magnifyingglass")
                .font(NewspaperFont.system(size: 19, weight: .medium))
                .foregroundStyle(ExploreColor.bgBase)
                .frame(width: 62, height: 62)
                .background(Circle().fill(ExploreColor.textPrimary))
                .overlay(Circle().strokeBorder(ExploreColor.glassRim, lineWidth: 0.5))
                .exploreShadow(opacity: 0.12, radius: 8, y: 4)
                .accessibilityLabel("Explore")
                .accessibilityAddTraits(.isSelected)
        }
        .frame(maxWidth: .infinity)
    }

    // One tab.
    private func tab(_ title: String, _ symbol: String, _ route: ExploreExternalRoute) -> some View {
        Button { onSelect(route) } label: {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(NewspaperFont.system(size: 19, weight: .regular))
                    .frame(width: 22, height: 22)
                Text(title).font(NewspaperFont.system(size: 11, weight: .medium))
            }
            .foregroundStyle(ExploreColor.textSecondary)
            .frame(width: 91, height: 54)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
