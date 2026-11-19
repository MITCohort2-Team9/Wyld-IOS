import SwiftUI

/// "About WYLD" — six full-screen slides in a native paging view.
/// Swipe horizontally to move; slides also advance on their own every
/// `slideDuration` seconds (pausable). Skip jumps to the closing slide,
/// whose Get Started button continues to account creation.
struct IntroContainerView: View {
    let onGetStarted: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection = 0
    @State private var elapsed: Double = 0
    @State private var isPlaying = true

    private let slides = IntroSlide.slides
    /// Long enough to read a heading and a sentence comfortably.
    private let slideDuration: Double = 5
    private let tick: Double = 0.05

    private var closingIndex: Int { slides.count - 1 }
    private var isOnClosing: Bool { selection == closingIndex }

    var body: some View {
        TabView(selection: $selection) {
            ForEach(slides) { slide in
                IntroSlideView(slide: slide, onGetStarted: onGetStarted)
                    .tag(slide.id)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .ignoresSafeArea()
        .background(WYLD.Palette.night.ignoresSafeArea())
        .overlay(alignment: .top) {
            if !isOnClosing { controls.transition(.opacity) }
        }
        .animation(.easeOut(duration: 0.25), value: isOnClosing)
        .onChange(of: selection) { _, _ in elapsed = 0 }
        .task { await runClock() }
    }

    // MARK: Controls — progress, pause/resume, skip

    private var controls: some View {
        VStack(spacing: WYLD.Spacing.xs) {
            StoryProgressBar(count: slides.count, current: selection, fraction: elapsed / slideDuration)
                .animation(.linear(duration: tick), value: elapsed)
            HStack {
                Button {
                    isPlaying.toggle()
                } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(.white.opacity(0.18), in: Circle())
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(isPlaying ? "Pause slideshow" : "Play slideshow")

                Spacer()

                Button("Skip") { go(to: closingIndex) }
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityHint("Goes to the last introduction screen")
            }
        }
        .padding(.horizontal, WYLD.Spacing.m)
        .padding(.top, WYLD.Spacing.xs)
    }

    // MARK: Auto-advance

    @MainActor
    private func runClock() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(tick))
            guard isPlaying, !isOnClosing else { continue }
            elapsed += tick
            if elapsed >= slideDuration { go(to: selection + 1) }
        }
    }

    private func go(to index: Int) {
        let target = min(max(index, 0), closingIndex)
        elapsed = 0
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .easeInOut(duration: 0.45)) {
            selection = target
        }
    }
}

#Preview { IntroContainerView(onGetStarted: {}) }
