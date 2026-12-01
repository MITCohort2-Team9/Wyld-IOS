import SwiftUI

// MARK: - Shared chrome for pushed list screens (glass back + GS tab bar)

private struct ExploreListChrome: ViewModifier {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust
    var showsTabBar = true
    let onBack: () -> Void

    func body(content: Content) -> some View {
        ZStack(alignment: .bottom) {
            content
            if showsTabBar {
                ExploreTabBar { store.open($0) }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
            }
        }
        .overlay(alignment: .topLeading) {
            ExploreGlassBackButton(action: onBack)
                .padding(.leading, 16)
                .padding(.top, 56 + topAdjust)
        }
        .ignoresSafeArea(edges: [.top, .bottom])
        .background(ExploreColor.bgBase.ignoresSafeArea())
    }
}

private extension View {
    func exploreListChrome(showsTabBar: Bool = true, onBack: @escaping () -> Void) -> some View {
        modifier(ExploreListChrome(showsTabBar: showsTabBar, onBack: onBack))
    }
}

// MARK: - EX/3.4 · Results · Waterfalls

struct ExploreResultsView: View {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ExploreDisplayTitle(text: "Waterfalls")
                Text("At their best now · 9 near Pune · sorted by distance")
                    .font(.system(size: 15))
                    .foregroundStyle(ExploreColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                // Active filter chips have no prototype connection in Figma.
                HStack(spacing: 8) {
                    GSChip(label: "Within 50 km ✕", selected: true)
                    GSChip(label: "Easy–Moderate ✕", selected: true)
                }
                ForEach(ExploreCatalog.waterfallResults) { row in
                    if row.opensDetail {
                        Button { store.push(.detail(row.place)) } label: { ExploreResultCard(row: row) }
                            .buttonStyle(.plain)
                    } else {
                        ExploreResultCard(row: row)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 112 + topAdjust)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .exploreListChrome { store.popToRoot() }
    }
}

// MARK: - Destination grid (EX/4.x categories and EX/3.5 filtered results)

private struct ExploreDestinationGridScreen: View {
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
                    .font(.system(size: 15))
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

struct ExploreCategoryView: View {
    let experience: ExploreExperience

    var body: some View {
        ExploreDestinationGridScreen(
            title: experience.title,
            subtitle: ExploreCatalog.categorySubtitle(experience),
            places: ExploreCatalog.members(of: experience).map(ExploreCatalog.place))
    }
}

/// EX/3.5 · "Your filters". Back returns to home, where the badge shows the active count (EX/3.1f).
struct ExploreFilteredResultsView: View {
    @Environment(ExploreStore.self) private var store

    var body: some View {
        ExploreDestinationGridScreen(
            title: "Your filters",
            subtitle: store.filteredSubtitle(),
            places: store.filteredResults)
    }
}

// MARK: - EX/2.x · Collection

struct ExploreCollectionView: View {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust
    let collection: ExploreCollection

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                VStack(spacing: 12) {
                    ForEach(ExploreCatalog.collectionRows) { row in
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
                        .font(.system(size: 15))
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
