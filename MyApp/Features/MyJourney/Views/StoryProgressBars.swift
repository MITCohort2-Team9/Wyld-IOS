import SwiftUI

// Instagram-style story bars: one 2.5 pt segment per slide, filled from the story's elapsed time.
// The timeline drives the fill every frame; jumps are instant because the bars never animate.
struct StoryProgressBars: View {
    let story: WrapStoryModel

    var body: some View {
        TimelineView(.animation(paused: story.isPaused)) { context in
            HStack(spacing: 4) {
                ForEach(0..<story.count, id: \.self) { i in
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 1.25).fill(.white.opacity(0.3))
                            RoundedRectangle(cornerRadius: 1.25).fill(.white)
                                .frame(width: geo.size.width * story.fill(for: i))
                        }
                    }
                    .frame(height: 2.5)
                }
            }
            .shadow(color: .black.opacity(0.15), radius: 2)
            .onChange(of: context.date) { _, date in story.tick(date) }
        }
        .transaction { $0.animation = nil }
        .padding(.horizontal, 12)
        .accessibilityElement()
        .accessibilityLabel("Slide \(story.currentIndex + 1) of \(story.count)")
    }
}
