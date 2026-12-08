import SwiftUI

// "What to expect now" card. Uses a tinted placeholder + symbol until community photos are uploaded.
struct FindCard: View {
    let find: CommunityFind
    let imageName: String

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
            LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .center, endPoint: .bottom)
        }
        .overlay(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 0) {
                Text(find.when)
                    .font(NewspaperFont.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.wyld.textPrimary)
                    .padding(.horizontal, 8).frame(height: 24)
                    .background(Color.wyld.tagOnPhoto, in: Capsule())
                    .padding(12)
                Spacer(minLength: 0)
                // Name sits ~100 pt above the bottom edge; quote 14 pt below it.
                VStack(alignment: .leading, spacing: 14) {
                    Text(find.name).font(NewspaperFont.system(size: 16, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                    Text(find.quote).font(NewspaperFont.system(size: 12.5)).foregroundStyle(.white.opacity(0.85)).lineLimit(2)
                }
                .padding(.horizontal, 14)
                .frame(height: 100, alignment: .top)
            }
        }
        .frame(width: 250, height: 210)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
