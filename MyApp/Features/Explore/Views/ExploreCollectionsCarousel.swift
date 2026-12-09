import SwiftUI

// The collections carousel on Explore home. Changes every 3 s and loops; swipe to change, tap to open.
struct ExploreCollectionsCarousel: View {
    let collections: [ExploreCollection]
    let onOpen: (ExploreCollectionID) -> Void
    // Reports the collection on show (Explore's backdrop follows it).
    var onShow: ((ExploreCollection) -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0          // unbounded "virtual" index, mapped modulo count
    @State private var timerEpoch = 0

    // Keeps the index inside the list so it loops.
    private func wrap(_ i: Int) -> Int { ((i % collections.count) + collections.count) % collections.count }
    private var current: ExploreCollection { collections[wrap(index)] }

    var body: some View {
        VStack(spacing: 12) {
            GeometryReader { geo in
                let w = geo.size.width
                ZStack {
                    ForEach((index - 1)...(index + 1), id: \.self) { i in
                        card(collections[wrap(i)])
                            .frame(width: w, height: 200)
                            .offset(x: CGFloat(i - index) * (w + 12))
                    }
                }
                .frame(width: w, height: 200)
                .clipped()
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { value in
                            if abs(value.translation.width) < 10, abs(value.translation.height) < 10 {
                                onOpen(current.id)
                            } else if abs(value.translation.width) > abs(value.translation.height) {
                                move(by: value.startLocation.x < w / 2 ? -1 : 1, duration: 0.35)
                            }
                        }
                )
            }
            .frame(height: 200)

            HStack(spacing: 6) {
                ForEach(collections.indices, id: \.self) { i in
                    Capsule()
                        .fill(ExploreColor.pageDot.opacity(i == wrap(index) ? 0.85 : 0.22))
                        .frame(width: i == wrap(index) ? 18 : 6, height: 6)
                }
            }
            .frame(height: 6)
            .padding(.bottom, 4)
        }
        .frame(height: 222, alignment: .top)
        .onChange(of: wrap(index), initial: true) { onShow?(current) }
        .task(id: timerEpoch) {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3))
                if Task.isCancelled { break }
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.5)) { index += 1 }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Collection: \(current.title). \(current.carouselSubtitle)")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onOpen(current.id) }
        .accessibilityAdjustableAction { move(by: $0 == .increment ? 1 : -1, duration: 0.35) }
    }

    // Moves to another collection and restarts the timer.
    private func move(by delta: Int, duration: Double) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: duration)) { index += delta }
        timerEpoch += 1
    }

    // One collection card.
    private func card(_ c: ExploreCollection) -> some View {
        ExploreCoverPhoto(hash: c.photo)
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 124)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.title)
                        .font(ExploreFont.titleS)
                        .foregroundStyle(.white)
                        .frame(height: 24)
                    Text(c.carouselSubtitle)
                        .font(NewspaperFont.system(size: 13))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(height: 18)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 8)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
