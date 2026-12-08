import SwiftUI

// Waterfall results list (EX/3.4).
struct ExploreResultsView: View {
    @Environment(ExploreStore.self) private var store
    @Environment(\.exploreTopAdjust) private var topAdjust

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ExploreDisplayTitle(text: "Waterfalls")
                Text("At their best now · 9 near Pune · sorted by distance")
                    .font(NewspaperFont.system(size: 15))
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
