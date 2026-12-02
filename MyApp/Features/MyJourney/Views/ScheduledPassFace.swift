import SwiftUI

// The picture of a scheduled pass (Figma art, or a drawn boarding pass).
struct ScheduledPassFace: View {
    let pass: TrekPlan
    var body: some View {
        if let image = pass.stackImage {
            Image(image).resizable()
                .accessibilityLabel("\(pass.trek.name) boarding pass")
        } else {
            // Passes scheduled in the app: the drawn Discover pass, scaled into the card.
            GeometryReader { geo in
                BoardingPassView(scheduled: pass)
                    .frame(width: 345)
                    .scaleEffect(geo.size.width / 345)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
            .background(Color(hex: pass.trek.pass.paper))
        }
    }
}
