import SwiftUI

// Colours for the Profile screens: the "Welcome to WYLD" paper with dark ink text and black symbols.
enum ProfileStyle {
    static let background = JourneyStyle.background
    static let text = WyldPalette.ink
    static let muted = WyldPalette.inkSoft
    static let card = Color.white.opacity(0.55)
    static let cardStroke = Color.white.opacity(0.14)
    static let accent = WyldPalette.goldLight
    static let green = Color(hex: 0xA9C47F)
    static let track = Color.white.opacity(0.12)
    static let base = Color(hex: 0x1E1812)
    static let symbol = Color.black
}

// The "Welcome to WYLD" background (onboarding's aged paper), reused on the Profile.
struct OnboardingArtworkBackground: View {
    var body: some View {
        PaperBackground().ignoresSafeArea()
    }
}

// A black SF Symbol on a small white disc, so it reads on any background.
struct SymbolChip: View {
    let systemName: String
    var size: CGFloat = 22

    var body: some View {
        Image(systemName: systemName)
            .font(NewspaperFont.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(ProfileStyle.symbol)
            .frame(width: size, height: size)
            .background(.white, in: Circle())
            .accessibilityHidden(true)
    }
}

// The Profile (opened from the avatar on every main tab): photo, name, level, interests,
// Achievements, then "Your World, Discovered" — nothing else.
struct ProfileView: View {
    @Environment(AppState.self) private var appState
    @Environment(UserProfile.self) private var profile
    @Environment(\.dismiss) private var dismiss

    @State private var showWorld = false
    @State private var showAchievements = false
    @State private var showSettings = false

    private var summary: ExplorationSummary { ExplorationSummary(completed: appState.completed) }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                identity
                    .padding(.top, 24)
                interests
                    .padding(.top, 20)
                VStack(spacing: 16) {
                    achievements
                    worldCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 24)
                .padding(.bottom, 40)
            }
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .top, spacing: 0) { topBar }
        .background { OnboardingArtworkBackground() }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .swipeBackEnabled()
        .navigationDestination(isPresented: $showWorld) { YourWorldView() }
        .navigationDestination(isPresented: $showAchievements) { AchievementsView(achievements: summary.achievements) }
        .sheet(isPresented: $showSettings) { ProfileSettingsSheet() }
        #if DEBUG
        .task {
            try? await Task.sleep(for: .seconds(0.8))
            if DebugLaunch.is("world") { showWorld = true }
            if DebugLaunch.is("achievements") { showAchievements = true }
        }
        #endif
    }

    // Back, title and settings.
    private var topBar: some View {
        HStack {
            PhotoGlassButton(systemImage: WYLDIcon.back.sfSymbol, tint: ProfileStyle.symbol) { dismiss() }
                .accessibilityLabel("Back")
            Spacer()
            Text("Profile")
                .font(WyldType.display(22, relativeTo: .title3))
                .foregroundStyle(ProfileStyle.text)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            PhotoGlassButton(systemImage: "gearshape", tint: ProfileStyle.symbol) { showSettings = true }
                .accessibilityLabel("Settings")
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    // Photo, name and level, centred.
    private var identity: some View {
        VStack(spacing: 10) {
            ProfileAvatar(size: 112)
                .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
            Text(profile.name)
                .font(WyldType.display(30, relativeTo: .title))
                .foregroundStyle(ProfileStyle.text)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            HStack(spacing: 6) {
                SymbolChip(systemName: "mountain.2.fill", size: 20)
                Text("\(summary.levelTitle) · Lv \(summary.level)")
                    .font(NewspaperFont.system(size: 14, weight: .semibold))
                    .foregroundStyle(ProfileStyle.text)
            }
            .padding(.leading, 6)
            .padding(.trailing, 14)
            .frame(height: 32)
            .background(ProfileStyle.card, in: Capsule())
            .accessibilityElement(children: .combine)
        }
    }

    // Interests from onboarding, as capsules (scrolls sideways when they don't fit).
    @ViewBuilder private var interests: some View {
        if profile.interests.isEmpty {
            Text("Pick interests in Settings to personalise Discover.")
                .font(NewspaperFont.system(size: 13))
                .foregroundStyle(ProfileStyle.muted)
        } else {
            // Centred when they all fit, otherwise they scroll sideways.
            ViewThatFits(in: .horizontal) {
                capsuleRow.padding(.horizontal, 16)
                ScrollView(.horizontal) { capsuleRow.padding(.horizontal, 16) }
                    .scrollIndicators(.hidden)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Interests: \(profile.interests.map(\.shortTitle).joined(separator: ", "))")
        }
    }

    private var capsuleRow: some View {
        HStack(spacing: 8) {
            ForEach(profile.interests) { interest in
                HStack(spacing: 6) {
                    SymbolChip(systemName: interest.symbol, size: 22)
                    Text(interest.shortTitle)
                        .font(NewspaperFont.system(size: 13, weight: .medium))
                        .foregroundStyle(ProfileStyle.text)
                }
                .padding(.leading, 6)
                .padding(.trailing, 12)
                .frame(height: 34)
                .background(ProfileStyle.card, in: Capsule())
            }
        }
        .fixedSize()
    }

    // Achievements: header and five evenly spaced badges that always fit the box.
    private var achievements: some View {
        let list = summary.achievements
        let earnedFirst = list.filter(\.isEarned) + list.filter { !$0.isEarned }
        let shown = Array(earnedFirst.prefix(4))
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                SymbolChip(systemName: "trophy.fill", size: 26)
                Text("Achievements")
                    .font(WyldType.display(21, relativeTo: .title3))
                    .foregroundStyle(ProfileStyle.text)
                Spacer()
                Button { showAchievements = true } label: {
                    HStack(spacing: 4) {
                        Text("View All")
                        Image(systemName: "chevron.right")
                            .font(NewspaperFont.system(size: 11, weight: .semibold))
                    }
                    .font(NewspaperFont.system(size: 14, weight: .semibold))
                    .foregroundStyle(ProfileStyle.text)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            HStack(alignment: .top, spacing: 6) {
                ForEach(shown) { badge in
                    AchievementBadgeCell(achievement: badge)
                        .frame(maxWidth: .infinity)
                }
                Button { showAchievements = true } label: {
                    VStack(spacing: 8) {
                        Circle()
                            .fill(.black)
                            .overlay(Image(systemName: "lock.fill")
                                .font(NewspaperFont.system(size: 18))
                                .foregroundStyle(.white.opacity(0.8)))
                            .frame(width: AchievementBadge.size, height: AchievementBadge.size)
                        Text("More to Unlock")
                            .font(NewspaperFont.system(size: 11))
                            .foregroundStyle(ProfileStyle.muted)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("More to unlock")
            }
        }
        .padding(16)
        .background(ProfileStyle.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    // "Your World, Discovered": plain white card. The whole card opens the full-screen map.
    private var worldCard: some View {
        Button { showWorld = true } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "safari")
                        .font(NewspaperFont.system(size: 20, weight: .medium))
                        .foregroundStyle(.black)
                    Text("Your World, Discovered")
                        .font(WyldType.display(21, relativeTo: .title3))
                        .foregroundStyle(.black)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(NewspaperFont.system(size: 14, weight: .semibold))
                        .foregroundStyle(.black)
                }

                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(summary.placesDiscovered)")
                            .font(WyldType.display(56, relativeTo: .largeTitle))
                            .foregroundStyle(.black)
                            .contentTransition(.numericText())
                        Text("Places Discovered")
                            .font(NewspaperFont.system(size: 13, weight: .semibold))
                            .foregroundStyle(.black.opacity(0.7))
                    }
                    Spacer(minLength: 0)
                    TerritorySketch(summary: summary)
                        .frame(width: 160, height: 100)
                }
                .padding(.top, 10)

                Rectangle().fill(.black.opacity(0.1)).frame(height: 1).padding(.vertical, 14)

                HStack(spacing: 12) {
                    Text("Exploration Progress")
                        .font(NewspaperFont.system(size: 13))
                        .foregroundStyle(.black.opacity(0.75))
                    ProgressBar(value: summary.progress)
                        .frame(height: 8)
                    Text("\(summary.progressPercent)%")
                        .font(NewspaperFont.system(size: 15, weight: .semibold))
                        .foregroundStyle(.black)
                }
            }
            .padding(18)
            .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your World, Discovered. \(summary.placesDiscovered) places discovered, exploration progress \(summary.progressPercent) percent.")
        .accessibilityHint("Opens your exploration map")
        .accessibilityAddTraits(.isButton)
    }
}

// Plain progress bar for the white card: black fill on a light grey track.
struct ProgressBar: View {
    let value: Double
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.black.opacity(0.1))
                Capsule().fill(.black)
                    .frame(width: max(8, geo.size.width * min(max(value, 0), 1)))
            }
        }
        .accessibilityElement()
        .accessibilityValue("\(Int(value * 100)) percent")
    }
}

// Small drawing of the region: every place as a dot; discovered ones larger and solid.
struct TerritorySketch: View {
    let summary: ExplorationSummary

    var body: some View {
        Canvas { ctx, size in
            let places = summary.places
            guard !places.isEmpty else { return }
            let lats = places.map(\.latitude), lons = places.map(\.longitude)
            let minLat = lats.min()!, maxLat = lats.max()!, minLon = lons.min()!, maxLon = lons.max()!
            let inset: CGFloat = 10
            func point(_ p: WorldPlace) -> CGPoint {
                let x = inset + (p.longitude - minLon) / max(maxLon - minLon, 0.001) * (size.width - inset * 2)
                let y = inset + (maxLat - p.latitude) / max(maxLat - minLat, 0.001) * (size.height - inset * 2)
                return CGPoint(x: x, y: y)
            }
            let found = summary.discoveredIDs
            // Trail between discovered places, in visiting order.
            let route = summary.completed.compactMap { t in places.first { $0.id == t.id } }.map(point)
            if route.count > 1 {
                var path = Path()
                path.addLines(route)
                ctx.stroke(path, with: .color(.black.opacity(0.45)), style: StrokeStyle(lineWidth: 1.2, dash: [3, 3]))
            }
            for p in places {
                let c = point(p)
                let isFound = found.contains(p.id)
                let r: CGFloat = isFound ? 4 : 2.2
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                         with: .color(isFound ? .black : .black.opacity(0.22)))
            }
        }
        .accessibilityHidden(true)
    }
}

// One badge with its name under it.
struct AchievementBadgeCell: View {
    let achievement: Achievement

    var body: some View {
        VStack(spacing: 8) {
            AchievementBadge(achievement: achievement)
            Text(achievement.title)
                .font(NewspaperFont.system(size: 11))
                .foregroundStyle(achievement.isEarned ? ProfileStyle.text : ProfileStyle.muted)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(achievement.title), \(achievement.isEarned ? "earned" : "locked")")
    }
}

// Plain black circle with the achievement's symbol. Locked ones are dimmed with a small lock.
struct AchievementBadge: View {
    static let size: CGFloat = 52
    let achievement: Achievement
    var size: CGFloat = AchievementBadge.size

    var body: some View {
        Circle()
            .fill(.black)
            .overlay {
                Image(systemName: achievement.symbol)
                    .font(NewspaperFont.system(size: size * 0.38, weight: .semibold))
                    .foregroundStyle(.white.opacity(achievement.isEarned ? 1 : 0.4))
            }
            .frame(width: size, height: size)
            .overlay(alignment: .bottomTrailing) {
                if !achievement.isEarned {
                    Image(systemName: "lock.fill")
                        .font(NewspaperFont.system(size: size * 0.16, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: size * 0.34, height: size * 0.34)
                        .background(.white, in: Circle())
                }
            }
    }
}

#Preview {
    NavigationStack { ProfileView() }
        .environment(AppState())
        .environment(UserProfile())
}
