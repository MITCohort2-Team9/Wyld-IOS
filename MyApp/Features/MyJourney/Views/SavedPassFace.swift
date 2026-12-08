import SwiftUI

// The picture of a saved pass.
struct SavedPassFace: View {
    let saved: SavedTrek
    var body: some View {
        // Always drawn, so its text is live (the Figma pictures aren't used).
        Group {
            let trek = saved.trek
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    TrekPhotoView(imageName: trek.photo.imageNames[0])
                        .overlay(alignment: .topLeading) {
                            Text("PNQ → \(trek.pass.code)")
                                .font(WyldType.displayFixed(24))
                                .foregroundStyle(.white)
                                .padding(10)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    HStack {
                        Text("Pick a day")
                            .font(NewspaperFont.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12).frame(height: 26)
                            .background(JourneyStyle.forest, in: Capsule())
                        Text("Kept since \(saved.savedOn.formatted(.dateTime.day().month(.abbreviated)))")
                            .font(NewspaperFont.system(size: 11))
                            .foregroundStyle(JourneyStyle.ink.opacity(0.6))
                    }
                }
                .padding(10)
                Text("No date yet")
                    .font(NewspaperFont.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .rotationEffect(.degrees(-90))
                    .fixedSize()
                    .frame(width: 44)
                    .padding(.top, 34)
                    // Top of the stub, so it stays visible when passes are stacked.
                    .frame(maxHeight: .infinity, alignment: .top)
                    .background(JourneyStyle.forest)
            }
            .background(Color(hex: trek.pass.paper))
        }
    }
}
