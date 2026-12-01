import SwiftUI

/// EX/3.1 · Explore — home (and EX/3.1f when filters are active: badge on the filter button).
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
                .padding(.horizontal, 20)
                .padding(.top, 56 + topAdjust)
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
        .ignoresSafeArea(edges: [.top, .bottom])
        .background(ExploreColor.bgBase.ignoresSafeArea())
    }

    // Header: "Explore" + "Around Pune". In Figma the whole header opens search.
    private var header: some View {
        Button { store.isSearching = true } label: {
            HStack {
                ExploreDisplayTitle(text: "Explore")
                Spacer(minLength: 8)
                HStack(spacing: 5) {
                    Image(systemName: "location")
                        .font(.system(size: 10, weight: .semibold))
                        .frame(width: 12, height: 12)
                    Text("Around Pune")
                        .font(.system(size: 15, weight: .semibold))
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

    private var experienceGrid: some View {
        HStack(alignment: .top, spacing: 11) {
            column(ExploreCatalog.leftColumn)
            column(ExploreCatalog.rightColumn)
        }
        .frame(height: 550, alignment: .top)
    }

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

    private var offlineNotice: some View {
        Button { store.open(.downloads) } label: {
            HStack(spacing: 10) {
                Image(systemName: "arrow.down.circle")
                    .font(.system(size: 14))
                    .foregroundStyle(ExploreColor.textSecondary)
                    .frame(width: 16, height: 16)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Going where signal drops?")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(ExploreColor.textPrimary)
                    Text("3 trails downloaded · Manage downloads")
                        .font(.system(size: 13))
                        .foregroundStyle(ExploreColor.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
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

// MARK: - EX/3.1c · Search active

struct ExploreSearchView: View {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust
    @FocusState private var focused: Bool

    var body: some View {
        @Bindable var store = store
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                recent
                browseByType
            }
            .padding(.horizontal, 20)
            .padding(.top, 62 + topAdjust)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.never)
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(ExploreColor.textTertiary)
                        .frame(width: 16, height: 16)
                    TextField("", text: $store.searchText)
                        .font(.system(size: 17))
                        .foregroundStyle(ExploreColor.textPrimary)
                        .tint(ExploreColor.textPrimary)
                        .focused($focused)
                        .submitLabel(.search)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onSubmit { focused = false }   // no designed result for submit
                }
                .padding(.horizontal, 14)
                .frame(height: 48)
                .background(Capsule().fill(ExploreColor.bgRaised))
                .overlay(Capsule().strokeBorder(ExploreColor.textPrimary, lineWidth: 1.5))

                Button("Cancel") { close() }
                    .font(.system(size: 17))
                    .foregroundStyle(ExploreColor.actionPrimaryText)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .ignoresSafeArea(.container, edges: .top)
        .background(ExploreColor.bgBase.ignoresSafeArea())
        .onAppear { focused = true }
    }

    private func close() {
        focused = false
        store.searchText = ""
        store.isSearching = false
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Recent")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                Spacer()
                // "Clear recent" has no prototype connection in Figma.
                Text("Clear recent")
                    .font(.system(size: 15))
                    .foregroundStyle(ExploreColor.actionPrimaryText)
            }
            .padding(.vertical, 6)

            recentRow("Plus Valley Trail") { open(.detail(.plusValley)) }
            recentRow("Waterfalls near Tamhini") { open(.waterfallResults) }
            recentRow("Andharban", action: nil)   // no prototype connection
        }
    }

    private func open(_ route: ExploreRoute) {
        focused = false
        store.isSearching = false
        store.push(route)
    }

    @ViewBuilder
    private func recentRow(_ title: String, action: (() -> Void)?) -> some View {
        let row = HStack(spacing: 12) {
            Image(systemName: "clock")
                .font(.system(size: 12))
                .foregroundStyle(ExploreColor.textTertiary)
                .frame(width: 14, height: 14)
            Text(title)
                .font(.system(size: 17))
                .foregroundStyle(ExploreColor.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) { Rectangle().fill(ExploreColor.lineSeparator).frame(height: 1) }
        .contentShape(Rectangle())

        if let action {
            Button(action: action) { row }.buttonStyle(.plain)
        } else {
            row
        }
    }

    private var browseByType: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Browse by type")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(ExploreColor.textPrimary)
            // Chips have no prototype connection in Figma (shown as designed).
            ExploreFlowLayout(spacing: 8) {
                ForEach(["Waterfalls", "Forts & history", "Forest trails", "Lakes & dams", "Viewpoints", "Birding"], id: \.self) {
                    GSChip(label: $0)
                }
            }
        }
    }
}

// MARK: - EX/3.2 · Filters sheet (3.2r after Reset, 3.2b applied)

struct ExploreFiltersSheet: View {
    @Environment(ExploreStore.self) private var store

    var body: some View {
        @Bindable var store = store
        VStack(spacing: 0) {
            ZStack {
                Text("Filters")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                HStack {
                    Spacer()
                    Button { store.isShowingFilters = false } label: {
                        Image("explore_filters_close").resizable().frame(width: 36, height: 36)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close")
                }
                .padding(.trailing, 16)
            }
            .frame(height: 64)
            .overlay(alignment: .top) {
                Capsule().fill(ExploreColor.textPrimary.opacity(0.2))
                    .frame(width: 36, height: 5)
                    .padding(.top, 7)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    ExploreDistanceSlider(stop: $store.filters.distance)
                    chipSection("Difficulty", hint: "Pick any", ExploreDifficulty.allCases, \.chipLabel, \.difficulty)
                    chipSection("Trek duration", hint: "Pick any", ExploreDuration.allCases, \.chipLabel, \.duration)
                    chipSection("Trail type", hint: nil, ExploreTrailType.allCases, \.chipLabel, \.trailTypes)
                    chipSection("Experience", hint: nil, ExploreExperience.allCases, \.title, \.experiences)
                    chipSection("Best season", hint: nil, ExploreSeason.allCases, \.chipLabel, \.seasons)
                    more
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)

            footer
        }
        .background(ExploreColor.sheetBackground)
    }

    private func chipSection<Item: Hashable & Identifiable>(
        _ title: String, hint: String?, _ items: [Item], _ label: KeyPath<Item, String>,
        _ selection: WritableKeyPath<ExploreFilters, Set<Item>>
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                Spacer()
                if let hint {
                    Text(hint).font(.system(size: 13)).foregroundStyle(ExploreColor.textPrimary.opacity(0.55))
                }
            }
            ExploreFlowLayout(spacing: 8) {
                ForEach(items) { item in
                    let isOn = store.filters[keyPath: selection].contains(item)
                    ExploreFilterChip(label: item[keyPath: label], isOn: isOn) {
                        if isOn { store.filters[keyPath: selection].remove(item) }
                        else { store.filters[keyPath: selection].insert(item) }
                    }
                }
            }
        }
    }

    private var more: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("More")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(ExploreColor.textPrimary)
            ForEach(ExploreMoreOption.allCases) { option in
                let isOn = store.filters.more.contains(option)
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(option.title).font(.system(size: 17)).foregroundStyle(ExploreColor.textPrimary)
                        Text(option.subtitle).font(.system(size: 13)).foregroundStyle(ExploreColor.textPrimary.opacity(0.55))
                    }
                    Spacer()
                    ExploreToggle(isOn: isOn) {
                        if isOn { store.filters.more.remove(option) } else { store.filters.more.insert(option) }
                    }
                    .accessibilityLabel(option.title)
                }
                .frame(height: 62)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(ExploreColor.textPrimary.opacity(0.08)).frame(height: 1)
                }
            }
        }
    }

    private var footer: some View {
        let count = store.filteredResults.count
        return HStack(spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { store.filters = ExploreFilters() }
            } label: {
                Text("Reset")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                    .frame(width: 108, height: 52)
                    .overlay(Capsule().strokeBorder(ExploreColor.textPrimary.opacity(0.3), lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)

            Button {
                store.isShowingFilters = false
                store.push(.filteredResults)
            } label: {
                Text("Show \(count) trail\(count == 1 ? "" : "s")")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Capsule().fill(ExploreColor.primaryButton))
            }
            .buttonStyle(.plain)
            .animation(.easeInOut(duration: 0.2), value: count)
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background(ExploreColor.sheetBackground)
        .overlay(alignment: .top) { Rectangle().fill(ExploreColor.textPrimary.opacity(0.1)).frame(height: 1) }
    }
}

#Preview("Home") {
    NavigationStack { ExploreHomeView() }.environment(ExploreStore())
}
