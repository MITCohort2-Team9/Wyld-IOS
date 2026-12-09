import SwiftUI

// One trek card in the Discover deck. On the front card the 4 photos change every 3.2 s.
// Tap the left or right edge to change photo, or the middle to open the trail page.
struct DiscoverCardView: View {
    let trek: Trek
    let isFront: Bool
    let isPaused: Bool
    // Front card: open the trail page at the photo showing. Peeking card: the deck brings it forward.
    let onOpen: (_ photoIndex: Int) -> Void

    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // Which photo is showing and how full its progress bar is.
    // Kept in the view because the timer and the animations are tied together.
    @State private var photoIndex = 0
    @State private var segmentProgress: CGFloat = 0

    // Each photo shows for 3.2 s, then crossfades over 0.9 s (Figma "Photo cycler").
    private let photoDuration: Double = 3.2
    private let crossfade: Double = 0.9

    private var photos: [String] { trek.photo.imageNames }
    // Photos only cycle on the front card while the deck isn't being dragged.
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
                guard isFront else { onOpen(photoIndex); return }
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
        .accessibilityAction { onOpen(photoIndex) }
        .accessibilityAction(named: "Next photo") { showPhoto(photoIndex + 1) }
        .accessibilityAction(named: appState.isSaved(trek) ? "Remove from saved" : "Save") { appState.toggleSaved(trek) }
    }

    // All the photos stacked; only the current one is visible.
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

    // Dark gradient so the white text stays readable.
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

    // Progress bars, tag and heart.
    private var topBar: some View {
        VStack(spacing: 10) {
            StoryProgressBar(count: photos.count, index: photoIndex, progress: isFront ? segmentProgress : 0)
            HStack(alignment: .top) {
                PhotoTagPill(text: trek.tag)
                Spacer()
                if isFront {
                    SaveHeartButton(isSaved: appState.isSaved(trek)) {
                        appState.toggleSaved(trek)
                    }
                    .id(trek.id)   // its tap counter belongs to this trek only
                } else {
                    StaticHeartBadge(isSaved: appState.isSaved(trek))
                }
            }
        }
    }

    // Name, location and stat pills.
    private var info: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(trek.name)
                .font(WyldType.display(32, relativeTo: .title))
                .foregroundStyle(Color.wyld.textOnPhoto)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(trek.location)
                .font(NewspaperFont.system(size: 14))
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

    // Left quarter: previous photo. Right quarter: next photo. Middle: open the trail page.
    private func handleTap(at x: CGFloat, width: CGFloat) {
        if x < width * 0.25 {
            showPhoto(photoIndex - 1)
        } else if x > width * 0.75 {
            showPhoto(photoIndex + 1)
        } else {
            onOpen(photoIndex)
        }
    }

    // Jumps to a photo and restarts its progress bar.
    private func showPhoto(_ i: Int) {
        let n = photos.count
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) { segmentProgress = 0 }
        withAnimation(.easeInOut(duration: reduceMotion ? 0.2 : 0.35)) {
            photoIndex = (i + n) % n
        }
    }

    // Fills the progress bar, then crossfades to the next photo.
    // Restarts when the photo changes or the card moves in or out of the front.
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

    // The timer restarts when either of these changes.
    private struct TimerKey: Hashable {
        let active: Bool
        let photo: Int
    }
}
