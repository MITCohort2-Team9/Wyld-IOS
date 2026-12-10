import SwiftUI

// The Discover tab: blurred photo background, header and the card deck.
// Tapping the front card zooms it open into the trail page.
struct DiscoverView: View {
    // Treks pushed on top of Discover (the trail page).
    @State private var path: [Trek] = []
    // Which card is in front.
    @State private var model = DiscoverViewModel()
    // The photo each card showed when it was opened, so the trail page starts on it.
    @State private var openedPhoto: [String: Int] = [:]
    // Profile opened from the avatar.
    @State private var showProfile = false
    @Namespace private var zoom
    @Environment(AppState.self) private var appState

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
                .padding(.bottom, 16)
            }
            .background { PhotoBackdrop(photoName: model.current.photo.imageNames[0]) }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Trek.self) { trek in
                TrekDetailView(trek: trek, startPhoto: openedPhoto[trek.id] ?? 0)
                    .navigationTransition(.zoom(sourceID: trek.id, in: zoom))
                    .toolbar(.hidden, for: .tabBar)
            }
            .navigationDestination(isPresented: $showProfile) { ProfileView() }
        }
        // Community follows the trek last shown here.
        .onChange(of: model.index, initial: true) { appState.backdropPhoto = model.current.photo.imageNames[0] }
        #if DEBUG
        .onAppear {
            if DebugLaunch.is("profile") || DebugLaunch.is("world") || DebugLaunch.is("achievements") { showProfile = true }
            if ["trek", "trekSafety", "schedule", "ticket", "trailMap", "trekMap", "trekEnd"].contains(DebugLaunch.screen ?? "") { path = [Trek.all[2]] }
        }
        #endif
    }

    // Title, subtitle and the "For you" line, with the profile avatar top-right (Figma DW/00).
    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .center) {
                TabTitle(text: "Discover")
                Spacer(minLength: 8)
                ProfileAvatarButton { showProfile = true }
            }
            Text("Treks, forts and waterfalls near Pune")
                .font(AppFont.system(size: 14))
                .foregroundStyle(Color.wyld.textSecondary)
            Text("For you · Hiking, Waterfalls, Viewpoints")
                .font(AppFont.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.wyld.forestMid)
                .padding(.top, 10)
        }
    }
}

#Preview {
    DiscoverView().environment(AppState()).environment(UserProfile())
}
