import SwiftUI

// A place card with photo, heart and stat pills.
struct ExploreDestinationCard: View {
    let place: ExplorePlace
    let isSaved: Bool
    let onOpen: () -> Void
    let onToggleSave: () -> Void

    var body: some View {
        Button(action: onOpen) {
            ExploreCoverPhoto(hash: place.card.photo)
                .background(ExploreColor.forest)
                .overlay {
                    LinearGradient(stops: [
                        .init(color: .clear, location: 0.42),
                        .init(color: .black.opacity(0.7), location: 1)
                    ], startPoint: .top, endPoint: .bottom)
                }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(place.name)
                            .font(NewspaperFont.system(size: 19, weight: .bold))
                            .lineSpacing(-1)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                        Text(place.card.meta)
                            .font(NewspaperFont.system(size: 12))
                            .foregroundStyle(.white.opacity(0.85))
                            .lineLimit(1)
                        HStack(spacing: 4) {
                            pill(place.card.level.rawValue, fill: place.card.level.color)
                            pill(place.card.rating, fill: .white.opacity(0.22))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 12)
                }
                .overlay(alignment: .topLeading) {
                    Text(place.card.tag)
                        .font(NewspaperFont.system(size: 11, weight: .semibold))
                        .foregroundStyle(ExploreColor.forest)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.88)))
                        .padding(10)
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .frame(height: 272)
                .exploreShadow(opacity: 0.18, radius: 15, y: 10)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) {
            ExploreSaveHeart(isOn: isSaved, size: 32, action: onToggleSave)
                .padding(.top, 8)
                .padding(.trailing, 10)
        }
        .accessibilityElement(children: .contain)
    }

    // A small stat pill.
    private func pill(_ text: String, fill: Color) -> some View {
        Text(text)
            .font(NewspaperFont.system(size: 11, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .frame(height: 22)
            .background(Capsule().fill(fill))
    }
}
