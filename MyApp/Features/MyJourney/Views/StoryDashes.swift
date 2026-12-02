import SwiftUI

// Story-style progress dashes; the current one fills linearly.
struct StoryDashes: View {
    let count: Int
    let index: Int
    let progress: CGFloat
    var color: Color = .white
    var width: CGFloat? = nil

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { i in
                GeometryReader { geo in
                    Capsule().fill(color.opacity(0.3))
                        .overlay(alignment: .leading) {
                            Capsule().fill(color)
                                .frame(width: geo.size.width * (i < index ? 1 : i == index ? progress : 0))
                        }
                }
                .frame(width: width, height: 3)
            }
        }
        .animation(nil, value: index)
        .accessibilityHidden(true)
    }
}
