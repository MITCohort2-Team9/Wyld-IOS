import SwiftUI

// The Discover tab: blurred photo background, header with a "1 / 4" counter, the card deck and page dots.
// Tapping the front card zooms it open into the trail page.
struct DiscoverView: View {
    // Treks pushed on top of Discover (the trail page).
    @State private var path: [Trek] = []
    // Which card is in front.
    @State private var model = DiscoverViewModel()
    // The photo each card showed when it was opened, so the trail page starts on it.
    @State private var openedPhoto: [String: Int] = [:]
    @Namespace private var zoom

    var body: some View {
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, TabHeader.leading)
                    .padding(.top, TabHeader.top)

                DiscoverDeck(model: model, zoomNamespace: zoom) { trek, photo in
                    openedPhoto[trek.id] = photo
                    path.append(trek)
                }
                .padding(.top, 18)

                PageDots(count: model.treks.count, index: model.index)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 14)
                    .padding(.bottom, 12)
            }
            .background { DiscoverBackdrop(photoName: model.current.photo.imageNames[0]) }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Trek.self) { trek in
                TrekDetailView(trek: trek, startPhoto: openedPhoto[trek.id] ?? 0)
                    .navigationTransition(.zoom(sourceID: trek.id, in: zoom))
                    .toolbar(.hidden, for: .tabBar)
            }
        }
    }

    // Title, subtitle, "For you" line and the counter.
    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            TabTitle(text: "Discover")
            Text("Treks, forts and waterfalls near Pune")
                .font(NewspaperFont.system(size: 14))
                .foregroundStyle(Color.wyld.textSecondary)
            HStack {
                Text("For you · Hiking, Waterfalls, Viewpoints")
                    .font(NewspaperFont.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.wyld.forestMid)
                Spacer()
                Text(model.counterText)
                    .font(NewspaperFont.system(size: 13, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Color.wyld.textSecondary)
                    .contentTransition(.numericText(value: Double(model.index)))
                    .animation(.snappy, value: model.index)
            }
            .padding(.top, 10)
        }
    }
}

// Full-screen blurred copy of the front card photo under a white frost (Figma "Background · blurred photo" + "Frost").
private struct DiscoverBackdrop: View {
    let photoName: String

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.wyld.background
            // Figma: 620 × 1300 at (−113, −224), larger than the screen on every side, 60 pt blur.
            TrekPhotoView(imageName: photoName)
                .frame(width: 620, height: 1300)
                .blur(radius: 60)
                .offset(x: -113, y: -224)
                .id(photoName)
                .transition(.opacity)
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.78), location: 0),
                    .init(color: .white.opacity(0.45), location: 0.5),
                    .init(color: .white.opacity(0.82), location: 1),
                ],
                startPoint: .top, endPoint: .bottom
            )
        }
        .animation(.easeInOut(duration: 0.6), value: photoName)
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

#Preview {
    DiscoverView().environment(AppState())
}
