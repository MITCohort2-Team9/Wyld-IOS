import SwiftUI

// A grid of place cards with a title; used by categories and filtered results.
struct ExploreDestinationGridScreen: View {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust
    let title: String
    let subtitle: String
    let places: [ExplorePlace]

    private let columns = [GridItem(.flexible(), spacing: 11), GridItem(.flexible(), spacing: 11)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ExploreDisplayTitle(text: title)
                Text(subtitle)
                    .font(NewspaperFont.system(size: 15))
                    .foregroundStyle(ExploreColor.textSecondary)
                    .frame(minHeight: 20, alignment: .topLeading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(places) { place in
                        ExploreDestinationCard(
                            place: place,
                            isSaved: store.isSaved(place.id),
                            onOpen: { store.push(.detail(place.id)) },
                            onToggleSave: { store.toggleSave(place.id) })
                    }
                }
                .padding(.top, 20)
            }
            .padding(.horizontal, 20)
            .padding(.top, 104 + topAdjust)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .exploreListChrome { store.popToRoot() }
    }
}
