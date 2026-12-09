import SwiftUI

// Search screen shown while the tab-bar search field is active: recent searches and
// "Browse by type" until something is typed, then matching places, treks and waterfalls.
struct ExploreSearchView: View {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust

    private var query: String { store.searchText.trimmingCharacters(in: .whitespaces) }

    // Places whose name, tag or area matches the text.
    private var results: [ExplorePlace] {
        let q = query.lowercased()
        return ExploreCatalog.browseOrder.map(ExploreCatalog.place).filter { place in
            [place.name, place.card.tag, place.card.meta, place.detail.location]
                .contains { $0.lowercased().contains(q) }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Search")
                    .font(WyldType.display(TabHeader.titleSize, relativeTo: .largeTitle))
                    .foregroundStyle(ExploreColor.textPrimary)
                if query.isEmpty {
                    recent
                    browseByType
                } else {
                    resultsList
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, TabHeader.top)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(ExploreColor.bgBase.ignoresSafeArea())
    }

    // Matching places, or a note when nothing matches.
    @ViewBuilder private var resultsList: some View {
        let found = results
        if found.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("No places match “\(query)”")
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                Text("Try a fort, waterfall, lake or area near Pune.")
                    .font(NewspaperFont.system(size: 14))
                    .foregroundStyle(ExploreColor.textSecondary)
            }
            .padding(.top, 8)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(found.count) place\(found.count == 1 ? "" : "s")")
                    .font(NewspaperFont.system(size: 13, weight: .semibold))
                    .foregroundStyle(ExploreColor.textSecondary)
                    .padding(.bottom, 6)
                ForEach(found) { place in
                    Button { open(.detail(place.id)) } label: {
                        HStack(spacing: 12) {
                            ExplorePhoto(hash: place.card.photo)
                                .frame(width: 56, height: 56)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(place.name)
                                    .font(NewspaperFont.system(size: 17, weight: .semibold))
                                    .foregroundStyle(ExploreColor.textPrimary)
                                Text("\(place.card.tag) · \(place.card.meta)")
                                    .font(NewspaperFont.system(size: 13))
                                    .foregroundStyle(ExploreColor.textSecondary)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.right")
                                .font(NewspaperFont.system(size: 12, weight: .semibold))
                                .foregroundStyle(ExploreColor.textTertiary)
                        }
                        .padding(.vertical, 10)
                        .overlay(alignment: .bottom) { Rectangle().fill(ExploreColor.lineSeparator).frame(height: 1) }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // Closes search and opens a screen.
    private func open(_ route: ExploreRoute) {
        store.isSearching = false
        store.searchText = ""
        store.push(route)
    }

    // Recent searches.
    private var recent: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Recent")
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                Spacer()
            }
            .padding(.vertical, 6)

            recentRow("Plus Valley Trail") { open(.detail(.plusValley)) }
            recentRow("Waterfalls near Tamhini") { open(.waterfallResults) }
            recentRow("Andharban") { open(.detail(.andharban)) }
        }
    }


    // One recent search row.
    @ViewBuilder
    private func recentRow(_ title: String, action: (() -> Void)?) -> some View {
        let row = HStack(spacing: 12) {
            Image(systemName: "clock")
                .font(NewspaperFont.system(size: 12))
                .foregroundStyle(ExploreColor.textTertiary)
                .frame(width: 14, height: 14)
            Text(title)
                .font(NewspaperFont.system(size: 17))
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

    private static let types: [(String, ExploreExperience)] = [
        ("Waterfalls", .waterfalls), ("Forts & history", .forts), ("Forest trails", .forest),
        ("Lakes & dams", .lakes), ("Viewpoints", .viewpoints), ("Birding", .birding),
    ]

    // Category list.
    private var browseByType: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Browse by type")
                .font(NewspaperFont.system(size: 17, weight: .semibold))
                .foregroundStyle(ExploreColor.textPrimary)
            // Each chip opens that experience.
            ExploreFlowLayout(spacing: 8) {
                ForEach(Self.types, id: \.0) { label, experience in
                    Button { open(.category(experience)) } label: { GSChip(label: label) }
                        .buttonStyle(.plain)
                }
            }
        }
    }
}
