import SwiftUI
import Photos

// "How rarity works" — small sheet listing the tiers.
struct TrekRarityInfoSheet: View {
    @Environment(\.dismiss) private var dismiss
    private let tiers: [(Rarity, String)] = [
        (.common, "Most treks on a well-known trail."),
        (.uncommon, "Off-peak timing or a quieter route."),
        (.rare, "Verified finds or a hard-to-time season."),
        (.epic, "Several rare finds on one trek."),
        (.legendary, "Something almost nobody has logged."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("How rarity works").font(NewspaperFont.system(size: 20, weight: .bold))
                Spacer()
                Button("Done") { dismiss() }.fontWeight(.semibold)
            }
            ForEach(tiers, id: \.0) { tier, line in
                HStack(spacing: 12) {
                    Image(systemName: "diamond.fill").foregroundStyle(tier.color).shadow(color: tier.color, radius: 4)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tier.rawValue).font(NewspaperFont.system(size: 15, weight: .semibold))
                        Text(line).font(NewspaperFont.system(size: 13)).foregroundStyle(.secondary)
                    }
                }
            }
            Text("Score combines distance, climb, finds and quests (sample).")
                .font(NewspaperFont.system(size: 12)).foregroundStyle(.secondary)
        }
        .padding(24)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}
