import SwiftUI

// A "Browse by type" tile.
struct ExploreExperienceTileView: View {
    let tile: ExploreCatalog.ExperienceTile

    var body: some View {
        ExploreCoverPhoto(hash: tile.photo)
            .frame(height: tile.height)
            .overlay(alignment: .top) {
                LinearGradient(stops: [
                    .init(color: Color(hex: 0x0A0A08, opacity: 0.75), location: 0),
                    .init(color: Color(hex: 0x0A0A08, opacity: 0.35), location: 0.55),
                    .init(color: Color(hex: 0x0A0A08, opacity: 0), location: 1)
                ], startPoint: .top, endPoint: .bottom)
                .frame(height: tile.scrimHeight)
            }
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tile.experience.title)
                        .font(NewspaperFont.system(size: 17, weight: .semibold))
                        .frame(height: 22)
                    Text(tile.subtitle)
                        .font(NewspaperFont.system(size: 13))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(height: 18)
                }
                .foregroundStyle(.white)
                .lineLimit(1)
                .padding(14)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
    }
}
