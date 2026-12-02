import SwiftUI

// The sample trail map behind the active trek, with a blue "you are here" dot moving slowly along the route.
struct TrekMapCanvas: View {
    let image: String
    var isMoving = true

    @State private var start = Date.now

    var body: some View {
        GeometryReader { geo in
            let scale = max(geo.size.width / 393, geo.size.height / 852)
            TimelineView(.animation(minimumInterval: 0.25, paused: !isMoving)) { context in
                let t = min(1, context.date.timeIntervalSince(start) / 240)
                ZStack(alignment: .topLeading) {
                    Image(image).resizable().frame(width: 393, height: 852)
                    positionDot
                        .position(x: 165 + 9 * t, y: 418 - 22 * t)
                }
                .frame(width: 393, height: 852, alignment: .topLeading)
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .ignoresSafeArea()
        .accessibilityLabel("Sample trail map")
    }

    // The blue "you are here" dot.
    private var positionDot: some View {
        ZStack {
            Circle().fill(Color(hex: 0x1F7AE0).opacity(0.18)).frame(width: 44, height: 44)
            Circle().fill(.white).frame(width: 18, height: 18)
            Circle().fill(Color(hex: 0x1F7AE0)).frame(width: 13, height: 13)
        }
    }
}
