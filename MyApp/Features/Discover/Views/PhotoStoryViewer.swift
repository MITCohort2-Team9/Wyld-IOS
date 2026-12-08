import SwiftUI

// One full-screen page in the story viewer: a trail photo, or a community find with its text.
struct StoryItem: Identifiable, Hashable {
    let id: Int
    let imageName: String
    var symbol: String = "photo"
    // Set for community finds: shown in the card at the bottom with the map.
    var findIndex: Int? = nil
}

// What the story viewer opens with.
struct StoryLaunch: Identifiable {
    let id = UUID()
    let items: [StoryItem]
    let start: Int
}

extension Trek {
    // The trail photos as story pages.
    var photoStories: [StoryItem] {
        photo.imageNames.enumerated().map { StoryItem(id: $0.offset, imageName: $0.element) }
    }

    // The "What to expect now" finds as story pages.
    var findStories: [StoryItem] {
        finds.indices.map { StoryItem(id: $0, imageName: findImageName($0), symbol: finds[$0].symbol, findIndex: $0) }
    }
}

// Full-screen photos like Instagram stories: bars at the very top, tap the left third to go back
// and the rest to go forward, swipe down or tap × to close. Each page fills its bar, then moves on.
struct PhotoStoryViewer: View {
    let trek: Trek
    let items: [StoryItem]

    @State private var index: Int
    @State private var progress: CGFloat = 0
    @State private var dragY: CGFloat = 0
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(trek: Trek, items: [StoryItem], start: Int) {
        self.trek = trek
        self.items = items
        _index = State(initialValue: min(max(0, start), max(0, items.count - 1)))
    }

    private var item: StoryItem { items[index] }
    private var find: CommunityFind? { item.findIndex.map { trek.finds[$0] } }
    // Finds have text to read, so they stay up longer.
    private var duration: Double { find == nil ? 5 : 8 }

    var body: some View {
        GeometryReader { geo in
            let full = CGSize(width: geo.size.width,
                              height: geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom)
            ZStack {
                // Blurred copy of the photo fills the whole screen behind everything.
                backdrop
                    .frame(width: full.width, height: full.height)
                    .clipped()
                VStack(spacing: 12) {
                    topBar
                        .padding(.horizontal, 12)
                        .padding(.top, geo.safeAreaInsets.top + 6)
                    // The photo fills the space between the bars and the find's panel; nothing overlaps it.
                    photo
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                        .onTapGesture(coordinateSpace: .local) { location in
                            if location.x < geo.size.width / 3 { go(-1) } else { go(1) }
                        }
                    if let find, let i = item.findIndex {
                        findCard(find, index: i)
                            .padding(.horizontal, 12)
                    }
                }
                .padding(.bottom, geo.safeAreaInsets.bottom + 8)
                .frame(width: full.width, height: full.height)
            }
            .frame(width: full.width, height: full.height)
            .background(Color.black)
            .ignoresSafeArea()
        }
        .offset(y: max(0, dragY))
        .scaleEffect(1 - min(0.12, max(0, dragY) / 2000))
        .gesture(
            DragGesture(minimumDistance: 20)
                .onChanged { dragY = $0.translation.height }
                .onEnded { value in
                    if value.translation.height > 120 || value.predictedEndTranslation.height > 300 {
                        dismiss()
                    } else {
                        withAnimation(.spring(duration: 0.3)) { dragY = 0 }
                    }
                }
        )
        .statusBarHidden()
        .task(id: index) { await runTimer() }
        .presentationBackground(.clear)
        .accessibilityAction(named: "Next") { go(1) }
        .accessibilityAction(named: "Previous") { go(-1) }
        .accessibilityAction(.escape) { dismiss() }
    }

    // Blurred, darkened copy of the photo (or a tint for finds without one).
    @ViewBuilder private var backdrop: some View {
        if trekImageExists(item.imageName), find == nil {
            // Trail photos fill the screen edge to edge, like Instagram stories.
            TrekPhotoView(imageName: item.imageName)
                .overlay(alignment: .top) {
                    LinearGradient(colors: [.black.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: 200)
                }
                .id("bg-\(item.id)")
                .transition(.opacity)
                .accessibilityLabel("\(trek.name) photo \(index + 1) of \(items.count)")
        } else if trekImageExists(item.imageName) {
            TrekPhotoView(imageName: item.imageName)
                .blur(radius: 40)
                .overlay(Color.black.opacity(0.35))
                .id("bg-\(item.id)")
                .transition(.opacity)
        } else {
            LinearGradient(colors: [Color.wyld.forestMid, Color.wyld.photoPlaceholder], startPoint: .topTrailing, endPoint: .bottomLeading)
        }
    }

    // The whole photo, fitted so nothing is cropped.
    @ViewBuilder private var photo: some View {
        if find == nil, trekImageExists(item.imageName) {
            // Already drawn full screen by the backdrop; this just takes the taps.
            Color.clear
        } else if trekImageExists(item.imageName) {
            Image(item.imageName)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: find == nil ? 0 : 16, style: .continuous))
                .padding(.horizontal, find == nil ? 0 : 12)
                .id(item.id)
                .transition(.opacity)
                .accessibilityLabel(find?.name ?? "\(trek.name) photo \(index + 1) of \(items.count)")
        } else {
            Image(systemName: item.symbol)
                .font(NewspaperFont.system(size: 90))
                .foregroundStyle(.white.opacity(0.25))
                .id(item.id)
                .accessibilityLabel(find?.name ?? "\(trek.name) photo")
        }
    }

    // Progress bars, then the trek name and the close button.
    private var topBar: some View {
        VStack(spacing: 10) {
            StoryProgressBar(count: items.count, index: index, progress: progress)
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(trek.name)
                        .font(NewspaperFont.system(size: 15))
                        .foregroundStyle(.white)
                    Text(find == nil ? "Photo \(index + 1) of \(items.count)" : "What to expect now · \(index + 1) of \(items.count)")
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(.white.opacity(0.75))
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(NewspaperFont.system(size: 16))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Close")
            }
            .shadow(color: .black.opacity(0.5), radius: 6)
        }
    }

    // Name, report and where on the trail it was seen.
    private func findCard(_ find: CommunityFind, index i: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(find.when)
                .font(NewspaperFont.system(size: 11))
                .foregroundStyle(Color.wyld.textPrimary)
                .padding(.horizontal, 8).frame(height: 24)
                .background(Color.wyld.tagOnPhoto, in: Capsule())
            Text(find.name)
                .font(WyldType.display(26, relativeTo: .title2))
                .foregroundStyle(.white)
            Text(find.quote)
                .font(NewspaperFont.system(size: 15))
                .foregroundStyle(.white.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)
            Text("Where it was seen")
                .font(NewspaperFont.system(size: 12))
                .foregroundStyle(.white.opacity(0.75))
                .padding(.top, 4)
            TrailMapView(trek: trek, selectedRoute: trek.findSpot(i).route, highlightedFind: i, pinSize: 26)
                .frame(height: 130)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .allowsHitTesting(false)
            Text("Sample position on an illustrated map")
                .font(NewspaperFont.system(size: 11))
                .foregroundStyle(.white.opacity(0.6))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .background(.ultraThinMaterial.opacity(0.6), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 12, y: 4)
        .environment(\.colorScheme, .dark)
        .id(item.id)
        .transition(.opacity)
    }

    // Moves forward or back; past the last page it closes, before the first it restarts.
    private func go(_ delta: Int) {
        let next = index + delta
        if next >= items.count { dismiss(); return }
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) { progress = 0 }
        withAnimation(.easeInOut(duration: reduceMotion ? 0.15 : 0.25)) { index = max(0, next) }
    }

    // Fills the current bar, then moves on.
    private func runTimer() async {
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) { progress = 0 }
        try? await Task.sleep(for: .milliseconds(30))
        guard !Task.isCancelled else { return }
        withAnimation(.linear(duration: duration)) { progress = 1 }
        try? await Task.sleep(for: .seconds(duration))
        guard !Task.isCancelled else { return }
        go(1)
    }
}
