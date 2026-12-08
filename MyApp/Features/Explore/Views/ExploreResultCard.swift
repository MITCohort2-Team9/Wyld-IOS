import SwiftUI

// A result row with photo and details.
struct ExploreResultCard: View {
    let row: ExploreCatalog.ResultRow

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ExploreCoverPhoto(hash: row.photo).frame(height: 150)
            VStack(alignment: .leading, spacing: 3) {
                Text(row.title)
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                    .frame(height: 22)
                Text(row.meta)
                    .font(NewspaperFont.system(size: 13))
                    .foregroundStyle(ExploreColor.textSecondary)
                    .frame(height: 18)
                Text(row.status.uppercased())
                    .font(ExploreFont.stamp)
                    .tracking(0.66)
                    .foregroundStyle(row.statusIsPositive ? ExploreColor.statusSuccess : ExploreColor.textTertiary)
                    .frame(height: 14)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(ExploreColor.bgRaised)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(ExploreColor.lineSeparator, lineWidth: 1))
    }
}
