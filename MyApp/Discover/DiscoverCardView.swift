import SwiftUI

/// One destination card in the Discover deck.
///
/// - Four photos per destination with story-style progress bars along the top.
/// - On the front card the photos advance on their own (3.2 s each, 0.9 s crossfade — Figma "Photo cycler").
///   Cycling pauses while the deck is being dragged and stops on cards that aren't in front.
/// - Tap the left quarter → previous photo, right quarter → next photo, anywhere else → open the trail page.
struct DiscoverCardView: View {
    let trek: Trek
    let isFront: Bool
    let isPaused: Bool
    /// Front card: open the trail page. Peeking card: the deck brings it forward.
    let onOpen: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var photoIndex = 0
    @State private var segmentProgress: CGFloat = 0

    private let photoDuration: Double = 3.2
    private let crossfade: Double = 0.9

    private var photos: [String] { trek.photo.imageNames }
    private var isCycling: Bool { isFront && !isPaused }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottomLeading) {
                photoStack
                scrim
                info
                    .padding(20)
            }
            .overlay(alignment: .top) { topBar.padding(.horizontal, 14).padding(.top, 10) }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .onTapGesture(coordinateSpace: .local) { location in
                // Peeking cards: any tap brings them forward (the deck decides via onOpen).
                guard isFront else { onOpen(); return }
                handleTap(at: location.x, width: geo.size.width)
            }
        }
        .background(Color.wyld.photoPlaceholder, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(isFront ? 0.22 : 0.1), radius: isFront ? 24 : 10, y: isFront ? 14 : 6)
        .task(id: TimerKey(active: isCycling, photo: photoIndex)) { await runPhotoTimer() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(trek.name), \(trek.location). \(trek.difficulty), \(trek.distanceLabel), \(trek.durationLabel), rated \(String(format: "%.1f", trek.rating)).")
        .accessibilityHint("Opens the trail page")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onOpen() }
        .accessibilityAction(named: "Next photo") { showPhoto(photoIndex + 1) }
        .accessibilityAction(named: appState.isSaved(trek) ? "Remove from saved" : "Save") { appState.toggleSaved(trek) }
    }

    // MARK: Pieces

    private var photoStack: some View {
        ZStack {
            ForEach(Array(photos.enumerated()), id: \.offset) { i, name in
                if isFront || i == photoIndex {
                    TrekPhotoView(imageName: name)
                        .opacity(i == photoIndex ? 1 : 0)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    private var scrim: some View {
        LinearGradient(
            stops: [
                .init(color: .black.opacity(0.35), location: 0),
                .init(color: .clear, location: 0.22),
                .init(color: .clear, location: 0.48),
                .init(color: .black.opacity(0.72), location: 1),
            ],
            startPoint: .top, endPoint: .bottom
        )
        .allowsHitTesting(false)
    }

    private var topBar: some View {
        VStack(spacing: 10) {
            StoryProgressBar(count: photos.count, index: photoIndex, progress: isFront ? segmentProgress : 0)
            HStack(alignment: .top) {
                PhotoTagPill(text: trek.tag)
                Spacer()
                SaveHeartButton(isSaved: appState.isSaved(trek)) {
                    appState.toggleSaved(trek)
                }
            }
        }
    }

    private var info: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(trek.name)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Color.wyld.textOnPhoto)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(trek.location)
                .font(.system(size: 14))
                .foregroundStyle(Color.wyld.textOnPhotoSecondary)
            HStack(spacing: 6) {
                PhotoStatPill(text: trek.difficulty, fill: Color.wyld.difficulty(trek.difficulty))
                PhotoStatPill(text: trek.distanceLabel)
                PhotoStatPill(text: trek.durationLabel)
                PhotoStatPill(text: trek.ratingLabel)
            }
            .padding(.top, 14)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .allowsHitTesting(false)
    }

    // MARK: Behaviour

    private func handleTap(at x: CGFloat, width: CGFloat) {
        if x < width * 0.25 {
            showPhoto(photoIndex - 1)
        } else if x > width * 0.75 {
            showPhoto(photoIndex + 1)
        } else {
            onOpen()
        }
    }

    private func showPhoto(_ i: Int) {
        let n = photos.count
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) { segmentProgress = 0 }
        withAnimation(.easeInOut(duration: reduceMotion ? 0.2 : 0.35)) {
            photoIndex = (i + n) % n
        }
    }

    /// Fills the active progress segment, then crossfades to the next photo. Restarts whenever the
    /// photo changes (tap or timer) or the card stops/starts being the active front card.
    private func runPhotoTimer() async {
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) { segmentProgress = 0 }
        guard isCycling else { return }
        try? await Task.sleep(for: .milliseconds(30))   // let the reset render before animating
        guard !Task.isCancelled else { return }
        withAnimation(.linear(duration: photoDuration)) { segmentProgress = 1 }
        try? await Task.sleep(for: .seconds(photoDuration))
        guard !Task.isCancelled else { return }
        withAnimation(.easeInOut(duration: crossfade)) {
            photoIndex = (photoIndex + 1) % photos.count
        }
    }

    private struct TimerKey: Hashable {
        let active: Bool
        let photo: Int
    }
}

/// Instagram-story style bar: one segment per photo, past segments full, current segment filling.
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

    private func fill(for i: Int) -> CGFloat {
        if i < index { return 1 }
        if i == index { return progress }
        return 0
    }
}
