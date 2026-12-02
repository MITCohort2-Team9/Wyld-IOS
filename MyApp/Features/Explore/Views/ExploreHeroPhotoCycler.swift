import SwiftUI

// Cycles through the photos every 3.2 s with a 0.9 s crossfade. On prototyped
// screens, 64 pt tap zones on the left/right edges go to the previous/next photo.
struct ExploreHeroPhotoCycler: View {
    let photos: [String]
    let interactive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0
    @State private var epoch = 0

    var body: some View {
        ZStack {
            ExploreColor.heroFallback
            ForEach(photos.indices, id: \.self) { i in
                ExploreCoverPhoto(hash: photos[i]).opacity(i == index ? 1 : 0)
            }
            if interactive, photos.count > 1 {
                HStack {
                    Color.clear.frame(width: 64).contentShape(Rectangle()).onTapGesture { step(-1) }
                    Spacer()
                    Color.clear.frame(width: 64).contentShape(Rectangle()).onTapGesture { step(1) }
                }
            }
        }
        .task(id: epoch) {
            guard photos.count > 1 else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3.2))
                if Task.isCancelled { break }
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.9)) { index = (index + 1) % photos.count }
            }
        }
        .accessibilityHidden(true)
    }

    // Changes photo and restarts the timer.
    private func step(_ delta: Int) {
        withAnimation(.easeInOut(duration: 0.35)) { index = (index + delta + photos.count) % photos.count }
        epoch += 1
    }
}
