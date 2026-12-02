import SwiftUI

// Instagram-story style bar: one segment per photo, past segments full, current segment filling.
struct StoryProgressBar: View {
    let count: Int
    let index: Int
    let progress: CGFloat

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { i in
                GeometryReader { geo in
                    Capsule().fill(.white.opacity(0.35))
                        .overlay(alignment: .leading) {
                            Capsule().fill(.white)
                                .frame(width: geo.size.width * fill(for: i))
                        }
                }
                .frame(height: 3)
            }
        }
        .animation(nil, value: index)   // segments snap when the photo changes; only the fill animates
        .accessibilityHidden(true)
    }

    // How full bar i is: 1 for past photos, the progress for the current one, 0 after.
    private func fill(for i: Int) -> CGFloat {
        if i < index { return 1 }
        if i == index { return progress }
        return 0
    }
}
