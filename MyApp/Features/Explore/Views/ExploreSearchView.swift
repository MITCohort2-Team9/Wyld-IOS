import SwiftUI

// Search screen: search field, recent searches and "Browse by type".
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
                        .font(NewspaperFont.system(size: 14, weight: .medium))
                        .foregroundStyle(ExploreColor.textTertiary)
                        .frame(width: 16, height: 16)
                    TextField("", text: $store.searchText)
                        .font(NewspaperFont.system(size: 17))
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
                    .font(NewspaperFont.system(size: 17))
                    .foregroundStyle(ExploreColor.actionPrimaryText)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .ignoresSafeArea(.container, edges: .top)
        .background(ExploreColor.bgBase.ignoresSafeArea())
        .onAppear { focused = true }
    }

    // Closes search and clears the text.
    private func close() {
        focused = false
        store.searchText = ""
        store.isSearching = false
    }

    // Recent searches.
    private var recent: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Recent")
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                Spacer()
                // "Clear recent" has no prototype connection in Figma.
                Text("Clear recent")
                    .font(NewspaperFont.system(size: 15))
                    .foregroundStyle(ExploreColor.actionPrimaryText)
            }
            .padding(.vertical, 6)

            recentRow("Plus Valley Trail") { open(.detail(.plusValley)) }
            recentRow("Waterfalls near Tamhini") { open(.waterfallResults) }
            recentRow("Andharban", action: nil)   // no prototype connection
        }
    }

    // Closes search and opens a screen.
    private func open(_ route: ExploreRoute) {
        focused = false
        store.isSearching = false
        store.push(route)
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

    // Category list.
    private var browseByType: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Browse by type")
                .font(NewspaperFont.system(size: 17, weight: .semibold))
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
