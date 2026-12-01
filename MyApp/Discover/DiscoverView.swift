import SwiftUI

/// Discover: blurred-photo background, header with "1 / 4" counter, peek deck, page dots.
/// Tapping the front card zooms it into the trail page (native zoom navigation transition).
struct DiscoverView: View {
    @State private var path: [Trek] = []
    @State private var index = 0
    @Namespace private var zoom

    private let treks = Trek.all

    var body: some View {
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                DiscoverDeck(treks: treks, index: $index, zoomNamespace: zoom) { trek in
                    path.append(trek)
                }
                .padding(.top, 18)

                PageDots(count: treks.count, index: index)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 14)
                    .padding(.bottom, 12)
            }
            .background { DiscoverBackdrop(photoName: treks[index].photo.imageNames[0]) }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Trek.self) { trek in
                TrekDetailView(trek: trek)
                    .navigationTransition(.zoom(sourceID: trek.id, in: zoom))
                    .toolbar(.hidden, for: .tabBar)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Discover")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(Color.wyld.textPrimary)
            Text("Treks, forts and waterfalls near Pune")
                .font(.system(size: 14))
                .foregroundStyle(Color.wyld.textSecondary)
            HStack {
                Text("For you · Hiking, Waterfalls, Viewpoints")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.wyld.forestMid)
                Spacer()
                Text("\(index + 1) / \(treks.count)")
                    .font(.system(size: 13, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Color.wyld.textSecondary)
                    .contentTransition(.numericText(value: Double(index)))
                    .animation(.snappy, value: index)
            }
            .padding(.top, 10)
        }
    }
}

/// Full-screen blurred copy of the current card photo under a white frost (Figma: "Background · blurred photo" + "Frost").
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

/// Page indicator under the deck: the active dot stretches into a capsule.
struct PageDots: View {
    let count: Int
    let index: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(Color.wyld.textPrimary.opacity(i == index ? 0.85 : 0.22))
                    .frame(width: i == index ? 18 : 6, height: 6)
            }
        }
        .animation(.spring(duration: 0.35, bounce: 0.2), value: index)
        .accessibilityHidden(true)
    }
}

#Preview {
    DiscoverView().environment(AppState())
}
