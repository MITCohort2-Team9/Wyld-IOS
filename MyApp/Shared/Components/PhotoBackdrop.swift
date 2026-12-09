import SwiftUI

// Full-screen blurred copy of the page's front photo under a white frost (Figma "Background · blurred photo" +
// "Frost"). Discover, My Journey, Community and Explore each pass the photo of what they show.
struct PhotoBackdrop: View {
    let photoName: String

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.wyld.background
            // Figma: 620 × 1300 at (−113, −224), larger than the screen on every side, 60 pt blur.
            TrekPhotoView(imageName: photoName)
                .frame(width: 620, height: 1300)
                .blur(radius: 60)
                .offset(x: -113, y: -224)
                .id(photoName)
                .transition(.opacity)
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.78), location: 0),
                    .init(color: .white.opacity(0.45), location: 0.5),
                    .init(color: .white.opacity(0.82), location: 1),
                ],
                startPoint: .top, endPoint: .bottom
            )
        }
        .animation(.easeInOut(duration: 0.6), value: photoName)
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
