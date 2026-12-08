import SwiftUI

// A row in a collection list.
struct ExploreCollectionRowView: View {
    let row: ExploreCollectionRow

    var body: some View {
        HStack(spacing: 12) {
            ExploreCoverPhoto(hash: row.photo)
                .frame(width: 72, height: 72)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title)
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                Text(row.meta)
                    .font(NewspaperFont.system(size: 13))
                    .foregroundStyle(ExploreColor.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // "Save · 44" has no prototype connection in Figma — drawn as designed, not interactive.
            Image(systemName: "bookmark")
                .font(NewspaperFont.system(size: 13, weight: .medium))
                .foregroundStyle(ExploreColor.textPrimary)
                .frame(width: 44, height: 44)
                .background(Circle().fill(ExploreColor.fillSegmented))
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
    }
}
