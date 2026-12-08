import SwiftUI

// The Filters sheet: distance, difficulty, duration, type, season and more.
struct ExploreFiltersSheet: View {
    @Environment(ExploreStore.self) private var store

    var body: some View {
        @Bindable var store = store
        VStack(spacing: 0) {
            ZStack {
                Text("Filters")
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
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

    // A titled group of chips that can be turned on and off.
    private func chipSection<Item: Hashable & Identifiable>(
        _ title: String, hint: String?, _ items: [Item], _ label: KeyPath<Item, String>,
        _ selection: WritableKeyPath<ExploreFilters, Set<Item>>
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                Spacer()
                if let hint {
                    Text(hint).font(NewspaperFont.system(size: 13)).foregroundStyle(ExploreColor.textPrimary.opacity(0.55))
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

    // The "More" switches.
    private var more: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("More")
                .font(NewspaperFont.system(size: 17, weight: .semibold))
                .foregroundStyle(ExploreColor.textPrimary)
            ForEach(ExploreMoreOption.allCases) { option in
                let isOn = store.filters.more.contains(option)
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(option.title).font(NewspaperFont.system(size: 17)).foregroundStyle(ExploreColor.textPrimary)
                        Text(option.subtitle).font(NewspaperFont.system(size: 13)).foregroundStyle(ExploreColor.textPrimary.opacity(0.55))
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

    // Clear all and Show N places.
    private var footer: some View {
        let count = store.filteredResults.count
        return HStack(spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { store.filters = ExploreFilters() }
            } label: {
                Text("Reset")
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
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
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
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
