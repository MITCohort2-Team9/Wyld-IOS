import SwiftUI

// "What to expect now" card. Uses a tinted placeholder + symbol until community photos are uploaded.
// The name and report sit on a soft shade that fades up from the bottom of the photo.
struct FindCard: View {
    let find: CommunityFind
    let imageName: String

    // Same inset as the chip at the top, so both line up with the card edge.
    private let inset: CGFloat = 12

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if trekImageExists(imageName) {
                TrekPhotoView(imageName: imageName)
            } else {
                LinearGradient(colors: [Color.wyld.forestMid, Color.wyld.photoPlaceholder], startPoint: .topTrailing, endPoint: .bottomLeading)
                Image(systemName: find.symbol)
                    .font(NewspaperFont.system(size: 54))
                    .foregroundStyle(.white.opacity(0.18))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .overlay(alignment: .topLeading) {
            Text(find.when)
                .font(NewspaperFont.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.wyld.textPrimary)
                .padding(.horizontal, 8).frame(height: 24)
                .background(Color.wyld.tagOnPhoto, in: Capsule())
                .padding(inset)
        }
        .overlay(alignment: .bottom) {
            // Full-width shade along the bottom of the photo, text inset like the chip.
            VStack(alignment: .leading, spacing: 3) {
                Text(find.name).font(NewspaperFont.system(size: 16, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                Text(find.quote).font(NewspaperFont.system(size: 12.5)).foregroundStyle(.white.opacity(0.9)).lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, inset)
            .padding(.top, 28)
            .padding(.bottom, inset)
            .frame(maxWidth: .infinity, alignment: .leading)
            // Soft shade that fades out towards the top, so there's no hard edge.
            .background(
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0), location: 0),
                        .init(color: .black.opacity(0.45), location: 0.4),
                        .init(color: .black.opacity(0.65), location: 1),
                    ],
                    startPoint: .top, endPoint: .bottom
                )
            )
            .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
        }
        .frame(width: 250, height: 210)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
