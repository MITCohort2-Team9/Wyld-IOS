import SwiftUI

// "What to expect now" card. Uses a tinted placeholder + symbol until community photos are uploaded.
// The name and report sit on a soft dark panel, inset like the "Seen 2 days ago" chip.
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
        .overlay(alignment: .bottomLeading) {
            VStack(alignment: .leading, spacing: 3) {
                Text(find.name).font(NewspaperFont.system(size: 16, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                Text(find.quote).font(NewspaperFont.system(size: 12.5)).foregroundStyle(.white.opacity(0.9)).lineLimit(2)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.black.opacity(0.42), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .shadow(color: .black.opacity(0.3), radius: 8, y: 3)
            .padding(inset)
        }
        .frame(width: 250, height: 210)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
