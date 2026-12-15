import SwiftUI

// Pieces shared by your own Profile and someone else's (TrekkerProfileView), so both pages
// read the same way: back · "Profile" · action, then photo, name, badge, followers, then stats.

// Back, title and an optional trailing button.
struct ProfileTopBar: View {
    var trailing: (systemImage: String, label: String, run: () -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack {
            PhotoGlassButton(systemImage: WYLDIcon.back.sfSymbol, tint: ProfileStyle.symbol) { dismiss() }
                .accessibilityLabel("Back")
            Spacer()
            Text("Profile")
                .font(WyldType.display(22, relativeTo: .title3))
                .foregroundStyle(ProfileStyle.text)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let trailing {
                PhotoGlassButton(systemImage: trailing.systemImage, tint: ProfileStyle.symbol, action: trailing.run)
                    .accessibilityLabel(trailing.label)
            } else {
                // Keeps the title centred.
                PhotoGlassButton(systemImage: WYLDIcon.back.sfSymbol, tint: ProfileStyle.symbol) {}
                    .hidden()
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }
}

// Photo, name, a badge capsule (your level, or their role) and the follower count, centred.
struct ProfileIdentity<Avatar: View>: View {
    let name: String
    let badgeSymbol: String
    let badgeText: String
    let followers: Int
    @ViewBuilder let avatar: Avatar

    var body: some View {
        VStack(spacing: 10) {
            avatar
                .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
            Text(name)
                .font(WyldType.display(30, relativeTo: .title))
                .foregroundStyle(ProfileStyle.text)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 6) {
                SymbolChip(systemName: badgeSymbol, size: 20)
                Text(badgeText)
                    .font(NewspaperFont.system(size: 14, weight: .semibold))
                    .foregroundStyle(ProfileStyle.text)
            }
            .padding(.leading, 6)
            .padding(.trailing, 14)
            .frame(height: 32)
            .background(ProfileStyle.card, in: Capsule())
            .accessibilityElement(children: .combine)
            FollowerCount(count: followers)
        }
    }
}

// "12,400 followers". Only the count: there is no following count and no list of who follows,
// because WYLD isn't a social feed. The number just shows how trusted someone is on the trails.
struct FollowerCount: View {
    let count: Int

    var body: some View {
        (Text(count.formatted()).font(NewspaperFont.system(size: 16, weight: .semibold))
            + Text(count == 1 ? " follower" : " followers").font(NewspaperFont.system(size: 15)))
            .foregroundStyle(ProfileStyle.text)
            .monospacedDigit()
            .accessibilityLabel("\(count) \(count == 1 ? "follower" : "followers")")
    }
}

// One card of figures in a row, divided by hairlines (Treks · Km walked · Records).
struct ProfileStatsCard: View {
    let items: [(label: String, value: String)]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { i in
                if i > 0 {
                    Rectangle().fill(.black.opacity(0.12)).frame(width: 1, height: 36)
                }
                VStack(spacing: 2) {
                    Text(items[i].value)
                        .font(WyldType.display(24, relativeTo: .title2))
                        .foregroundStyle(ProfileStyle.text)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(items[i].label)
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(ProfileStyle.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(items[i].label): \(items[i].value)")
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 8)
        .background(ProfileStyle.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
