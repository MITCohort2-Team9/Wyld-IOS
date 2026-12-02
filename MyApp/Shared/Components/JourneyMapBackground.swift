import SwiftUI

// Sample map tile filling the screen (images have the route and markers baked in).
struct JourneyMapBackground: View {
    let image: String
    var body: some View {
        Color(JourneyStyle.mapGround)
            .overlay { Image(image).resizable().scaledToFill() }
            .clipped()
            .ignoresSafeArea()
            .accessibilityLabel("Sample map")
    }
}
