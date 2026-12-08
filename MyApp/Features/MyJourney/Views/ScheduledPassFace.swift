import SwiftUI

// The picture of a scheduled pass (Figma art, or a drawn boarding pass).
struct ScheduledPassFace: View {
    let pass: TrekPlan
    var body: some View {
        // Always the drawn pass, so its text is live (the Figma pictures aren't used).
        Group {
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
