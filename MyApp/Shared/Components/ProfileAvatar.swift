import SwiftUI

// The person's round profile picture: their photo, or their initials on forest green.
struct ProfileAvatar: View {
    @Environment(UserProfile.self) private var profile
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            if let photo = profile.photo {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
            } else {
                LinearGradient(colors: [Color(hex: 0x5E7A45), Color(hex: 0x2C3F22)], startPoint: .topLeading, endPoint: .bottomTrailing)
                Text(profile.initials)
                    .font(NewspaperFont.system(size: size * 0.38, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xF4ECDA))
                    .minimumScaleFactor(0.5)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

// Avatar in the top-right of Discover, My Journey, Community and Explore. Opens the Profile.
struct ProfileAvatarButton: View {
    var size: CGFloat = 40
    // Thin ring so the avatar stays visible on dark (My Journey) and light screens.
    var ring: Color = .white.opacity(0.9)
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ProfileAvatar(size: size)
                .overlay(Circle().strokeBorder(ring, lineWidth: 1.5))
                .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
                .frame(width: max(44, size), height: max(44, size))   // 44 pt touch target
                .contentShape(Circle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel("Profile")
        .accessibilityHint("Opens your profile")
    }
}
