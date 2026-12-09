import SwiftUI

// A collection screen (EX/2.x): cover photo and its list of places.
struct ExploreCollectionView: View {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust
    let collection: ExploreCollection

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                VStack(spacing: 12) {
                    ForEach(ExploreCatalog.rows(for: collection.id)) { row in
                        Button { store.push(.detail(row.place)) } label: { ExploreCollectionRowView(row: row) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 100)
            }
        }
        .scrollIndicators(.hidden)
        .exploreListChrome(showsTabBar: false) { store.popToRoot() }
        .preferredColorScheme(.dark)   // light status bar over the photo, as designed
    }

    // Cover photo with the title.
    private var hero: some View {
        ExploreCoverPhoto(hash: collection.photo)
            .frame(height: 360 + topAdjust)
            .overlay {
                LinearGradient(stops: [
                    .init(color: .black.opacity(0.3), location: 0),
                    .init(color: .clear, location: 0.4),
                    .init(color: .black.opacity(0.75), location: 1)
                ], startPoint: .top, endPoint: .bottom)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("COLLECTION")
                        .font(ExploreFont.stamp)
                        .tracking(0.66)
                        .foregroundStyle(ExploreColor.collectionKicker)
                        .frame(height: 14)
                    ExploreDisplayTitle(text: collection.title, color: .white)
                        .padding(.top, 6)
                    Text(collection.pageSubtitle)
                        .font(NewspaperFont.system(size: 15))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(height: 20)
                        .padding(.top, 10)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 22)
            }
            .clipped()
    }
}
