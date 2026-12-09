import SwiftUI

// "Coming soon" screen for the Community tab.
struct PlaceholderTabView: View {
    let title: String
    // Profile opened from the avatar.
    @State private var showProfile = false
    @Environment(AppState.self) private var appState
    #if DEBUG
    @AppStorage("wyld.onboardingComplete") private var onboardingComplete = true
    #endif

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    TabTitle(text: title)
                    Spacer(minLength: 8)
                    ProfileAvatarButton { showProfile = true }
                }
                .padding(.leading, TabHeader.leading)
                .padding(.trailing, 16)
                .padding(.top, TabHeader.top)
                VStack(spacing: 8) {
                    Text("\(title) is coming soon")
                        .font(NewspaperFont.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.wyld.textPrimary)
                    Text("This screen isn't in the current build yet.")
                        .font(NewspaperFont.system(size: 14))
                        .foregroundStyle(Color.wyld.textSecondary)
                        .multilineTextAlignment(.center)
                    #if DEBUG
                    // Testing only (Debug builds): onboarding normally shows on first launch only.
                    Button("Show onboarding again") { onboardingComplete = false }
                        .font(NewspaperFont.system(size: 14, weight: .semibold))
                        .padding(.top, 24)
                    #endif
                }
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background { PhotoBackdrop(photoName: appState.backdropPhoto) }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showProfile) { ProfileView() }
        }
    }
}
