import SwiftUI

// EX/3.1 · Explore — home (and EX/3.1f when filters are active: badge on the filter button).
// Search is the field the Explore tab-bar circle expands into (RootTabView).
struct ExploreHomeView: View {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust

    // Profile opened from the avatar.
    @State private var showProfile = false
    // Photo of the collection on show; the backdrop follows it.
    @State private var backdropPhoto = ExploreCatalog.collections[0].photo

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                VStack(spacing: 12) {
                    ExploreSectionHeader(title: "Collections")
                    ExploreCollectionsCarousel(collections: ExploreCatalog.collections, onOpen: { id in
                        store.push(.collection(id))
                    }, onShow: { backdropPhoto = $0.photo })
                }
                VStack(spacing: 12) {
                    ExploreSectionHeader(title: "Browse by experience")
                    experienceGrid
                }
                offlineNotice
            }
            .padding(.horizontal, TabHeader.leading)
            .padding(.top, TabHeader.top)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background { PhotoBackdrop(photoName: backdropPhoto) }
        .navigationDestination(isPresented: $showProfile) { ProfileView() }
        .onChange(of: showProfile) { _, shown in store.isShowingProfile = shown }
        #if DEBUG
        .onAppear { if DebugLaunch.is("exploreProfile") { showProfile = true } }
        #endif
    }

    // Header: "Explore", the filters button and the profile avatar. Search lives in the tab bar.
    private var header: some View {
        HStack(spacing: 10) {
            TabTitle(text: "Explore", color: ExploreColor.textPrimary)
            Spacer(minLength: 8)
            Button { store.isShowingFilters = true } label: {
                Image(systemName: "line.3.horizontal.decrease")
                    .font(NewspaperFont.system(size: 15, weight: .medium))
                    .foregroundStyle(ExploreColor.filterIcon)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(ExploreColor.fillSegmented))
                    .overlay(alignment: .topTrailing) {
                        if store.filters.activeCount > 0 {
                            Text("\(store.filters.activeCount)")
                                .font(NewspaperFont.system(size: 10, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 16, height: 16)
                                .background(Circle().fill(ExploreColor.primaryButton))
                                .offset(x: 2, y: -2)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(store.filters.activeCount > 0 ? "Filters, \(store.filters.activeCount) active" : "Filters")
            .animation(.easeInOut(duration: 0.2), value: store.filters.activeCount)
            ProfileAvatarButton { showProfile = true }
        }
    }

    // The two-column "Browse by type" grid.
    private var experienceGrid: some View {
        HStack(alignment: .top, spacing: 11) {
            column(ExploreCatalog.leftColumn)
            column(ExploreCatalog.rightColumn)
        }
        .frame(height: 550, alignment: .top)
    }

    // One column of tiles.
    private func column(_ tiles: [ExploreCatalog.ExperienceTile]) -> some View {
        VStack(spacing: 10) {
            ForEach(tiles) { tile in
                Button { store.push(.category(tile.experience)) } label: {
                    ExploreExperienceTileView(tile: tile)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // Downloads notice.
    private var offlineNotice: some View {
        Button { store.open(.downloads) } label: {
            HStack(spacing: 10) {
                Image(systemName: "arrow.down.circle")
                    .font(NewspaperFont.system(size: 14))
                    .foregroundStyle(ExploreColor.textSecondary)
                    .frame(width: 16, height: 16)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Going where signal drops?")
                        .font(NewspaperFont.system(size: 15, weight: .semibold))
                        .foregroundStyle(ExploreColor.textPrimary)
                    Text("3 trails downloaded · Manage downloads")
                        .font(NewspaperFont.system(size: 13))
                        .foregroundStyle(ExploreColor.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(NewspaperFont.system(size: 9, weight: .semibold))
                    .foregroundStyle(ExploreColor.textTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(ExploreColor.bgRaised))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(ExploreColor.lineSeparator, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

#Preview("Home") {
    NavigationStack { ExploreHomeView() }.environment(ExploreStore()).environment(AppState()).environment(UserProfile())
}
