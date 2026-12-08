import SwiftUI

// EX/3.1 · Explore — home (and EX/3.1f when filters are active: badge on the filter button).
struct ExploreHomeView: View {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    VStack(spacing: 12) {
                        ExploreSectionHeader(title: "Collections")
                        ExploreCollectionsCarousel(collections: ExploreCatalog.collections) { id in
                            store.push(.collection(id))
                        }
                    }
                    VStack(spacing: 12) {
                        ExploreSectionHeader(title: "Browse by experience")
                        experienceGrid
                    }
                    offlineNotice
                }
                .padding(.horizontal, TabHeader.leading)
                .padding(.top, TabHeader.top)
                .padding(.bottom, 130)
            }
            .scrollIndicators(.hidden)

            ExploreHomeBottomBar(
                activeFilters: store.filters.activeCount,
                onDiscover: { store.open(.discover) },
                onSearch: { store.isSearching = true },
                onFilters: { store.isShowingFilters = true }
            )
            .padding(.bottom, 16)
            .animation(.easeInOut(duration: 0.2), value: store.filters.activeCount)
        }
        .ignoresSafeArea(edges: .bottom)
        .background(ExploreColor.bgBase.ignoresSafeArea())
    }

    // Header: "Explore" + "Around Pune". In Figma the whole header opens search.
    private var header: some View {
        Button { store.isSearching = true } label: {
            HStack {
                TabTitle(text: "Explore", color: ExploreColor.textPrimary)
                Spacer(minLength: 8)
                HStack(spacing: 5) {
                    Image(systemName: "location")
                        .font(NewspaperFont.system(size: 10, weight: .semibold))
                        .frame(width: 12, height: 12)
                    Text("Around Pune")
                        .font(NewspaperFont.system(size: 15, weight: .semibold))
                }
                .foregroundStyle(ExploreColor.textPrimary)
                .padding(.horizontal, 12)
                .frame(height: 36)
                .background(Capsule().fill(ExploreColor.fillSegmented))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
    NavigationStack { ExploreHomeView() }.environment(ExploreStore())
}
