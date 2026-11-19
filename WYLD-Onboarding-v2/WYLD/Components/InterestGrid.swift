import SwiftUI

/// Three-column grid of interest tiles bound to the shared `UserPreferences`.
/// Used by both onboarding pages and by Preferences → Interests.
struct InterestGrid: View {
    let categories: [InterestCategory]
    @Environment(UserPreferences.self) private var preferences

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(categories) { category in
                InterestTile(category: category,
                             isSelected: preferences.selectedInterests.contains(category)) {
                    withAnimation(WYLD.Motion.standard) { preferences.toggle(category) }
                }
            }
        }
    }
}
