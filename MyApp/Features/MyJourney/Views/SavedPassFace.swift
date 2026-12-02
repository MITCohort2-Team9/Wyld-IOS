import SwiftUI

// The picture of a saved pass.
struct SavedPassFace: View {
    let saved: SavedTrek
    var body: some View {
        if let image = saved.image {
            Image(image).resizable()
                .accessibilityLabel("\(saved.trek.name), saved")
        } else {
            let trek = saved.trek
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    TrekPhotoView(imageName: trek.photo.imageNames[0])
                        .overlay(alignment: .topLeading) {
                            Text("PNQ → \(trek.pass.code)")
                                .font(.system(size: 22, weight: .heavy))
                                .foregroundStyle(.white)
                                .padding(10)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    HStack {
                        Text("Pick a day")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12).frame(height: 26)
                            .background(JourneyStyle.forest, in: Capsule())
                        Text("Kept since \(saved.savedOn.formatted(.dateTime.day().month(.abbreviated)))")
                            .font(.system(size: 11))
                            .foregroundStyle(JourneyStyle.ink.opacity(0.6))
                    }
                }
                .padding(10)
                Text("No date yet")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .rotationEffect(.degrees(-90))
                    .fixedSize()
                    .frame(width: 44)
                    .frame(maxHeight: .infinity)
                    .background(JourneyStyle.forest)
            }
            .background(Color(hex: trek.pass.paper))
        }
    }
}
