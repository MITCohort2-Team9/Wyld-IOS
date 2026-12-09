import SwiftUI

// Explore's bottom bar. On arrival the Explore circle grows into a search field while the
// Discover · My Journey · Community bar shrinks into one round button showing the tab you came
// from; that button shrinks the field back and returns there (the Apple Music interaction).
struct ExploreSearchBar: View {
    @Bindable var store: ExploreStore
    let returnTab: AppTab
    let onReturn: (AppTab) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var focused: Bool
    // false = the normal tab bar shape, true = round button + search field.
    @State private var expanded = false

    private let height: CGFloat = 62

    private var morph: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.5, bounce: 0.2)
    }

    var body: some View {
        GeometryReader { geo in
            let full = geo.size.width
            let tabsWidth = full - height - 12      // the 3-tab bar beside the Explore circle
            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 12) {
                    backButton(width: expanded ? height : tabsWidth)
                    searchField
                        .frame(width: expanded ? full - height - 12 : height)
                }
            }
            .frame(width: full, alignment: .leading)
        }
        .frame(height: height)
        .padding(.horizontal, 20)
        .padding(.bottom, -13)   // same height as the system tab bar it replaces
        .onAppear {
            withAnimation(morph.delay(0.05)) { expanded = true }
        }
        .onDisappear { expanded = false }
        .onChange(of: store.isSearching) { _, searching in
            if focused != searching { focused = searching }
        }
        .onChange(of: focused) { _, isFocused in
            if isFocused { store.isSearching = true }
        }
    }

    // Left: the folded tab bar. Shows the tab you came from; tap to go back.
    private func backButton(width: CGFloat) -> some View {
        Button(action: goBack) {
            ZStack {
                if expanded {
                    Image(systemName: icon(for: returnTab))
                        .font(NewspaperFont.system(size: 20, weight: .medium))
                        .foregroundStyle(Color.wyld.textPrimary)
                        .transition(.opacity.combined(with: .scale(scale: 0.6)))
                } else {
                    HStack(spacing: 0) {
                        ForEach([AppTab.discover, .myJourney, .community], id: \.self) { tab in
                            Image(systemName: icon(for: tab))
                                .font(NewspaperFont.system(size: 19))
                                .foregroundStyle(Color.wyld.textPrimary)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .transition(.opacity)
                }
            }
            .frame(width: width, height: height)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: Capsule())
        .accessibilityLabel("Back to \(title(for: returnTab))")
    }

    // Right: the search field the Explore circle turned into.
    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(NewspaperFont.system(size: 17, weight: .medium))
                .foregroundStyle(Color.wyld.textSecondary)
            if expanded {
                TextField("Search treks, waterfalls, forts", text: $store.searchText)
                    .font(NewspaperFont.system(size: 17))
                    .foregroundStyle(Color.wyld.textPrimary)
                    .tint(Color.wyld.forest)
                    .focused($focused)
                    .submitLabel(.search)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onSubmit { focused = false }
                    .transition(.opacity)
                if !store.searchText.isEmpty || focused {
                    Button {
                        store.searchText = ""
                        focused = false
                        store.isSearching = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(NewspaperFont.system(size: 17))
                            .foregroundStyle(Color.wyld.textSecondary)
                            .frame(width: 32, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close search")
                    .transition(.opacity)
                }
            }
        }
        .padding(.horizontal, expanded ? 18 : 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: expanded ? .leading : .center)
        .frame(height: height)
        .contentShape(Capsule())
        .onTapGesture { focused = true }
        .glassEffect(.regular.interactive(), in: Capsule())
    }

    // Shrink the field back into the circle, then show the tab you came from.
    private func goBack() {
        focused = false
        store.isSearching = false
        store.searchText = ""
        withAnimation(morph) { expanded = false }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 120 : 260))
            onReturn(returnTab)
        }
    }

    private func icon(for tab: AppTab) -> String {
        switch tab {
        case .discover: WYLDIcon.tabDiscover.sfSymbol
        case .myJourney: WYLDIcon.tabMyJourney.sfSymbol
        case .community: WYLDIcon.tabCommunity.sfSymbol
        case .search: "magnifyingglass"
        }
    }

    private func title(for tab: AppTab) -> String {
        switch tab {
        case .discover: "Discover"
        case .myJourney: "My Journey"
        case .community: "Community"
        case .search: "Explore"
        }
    }
}
