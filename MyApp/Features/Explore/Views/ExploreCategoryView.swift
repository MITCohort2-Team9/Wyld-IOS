import SwiftUI

// A "Browse by type" category screen (EX/4.x).
struct ExploreCategoryView: View {
    let experience: ExploreExperience

    var body: some View {
        ExploreDestinationGridScreen(
            title: experience.title,
            subtitle: ExploreCatalog.categorySubtitle(experience),
            places: ExploreCatalog.members(of: experience).map(ExploreCatalog.place))
    }
}
