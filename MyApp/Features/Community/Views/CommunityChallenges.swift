import SwiftUI

// "Challenges": one trek a week for a month or three, each with a reason behind it.
struct CommunityChallengesSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                EditorialHeader(kicker: "One trek a week", title: "Challenges with a reason", size: 30)
                Text("Pick a month or a season. Every week has a trek and a task, and every challenge gives something back.")
                    .font(NewspaperFont.system(size: 15))
                    .foregroundStyle(CommunityColor.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(CommunitySamples.challenges) { ChallengeCard(challenge: $0) }
        }
    }
}

struct ChallengeCard: View {
    let challenge: TrekChallenge
    @Environment(CommunityStore.self) private var store

    var body: some View {
        let joined = store.joinedChallenges.contains(challenge.id)
        Button { store.path.append(.challenge(challenge.id)) } label: {
            VStack(alignment: .leading, spacing: 0) {
                TrekPhotoView(imageName: challenge.photo)
                    .frame(height: 180)
                    .overlay { LinearGradient(colors: [.black.opacity(0.25), .clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom) }
                    .overlay(alignment: .topLeading) {
                        Text(challenge.durationLabel)
                            .font(NewspaperFont.system(size: 12))
                            .foregroundStyle(CommunityColor.ink)
                            .padding(.horizontal, 10).frame(height: 26)
                            .background(Capsule().fill(Color.wyld.tagOnPhoto))
                            .padding(12)
                    }
                    .overlay(alignment: .topTrailing) {
                        VintageStamp(title: challenge.stampTitle, subtitle: "WYLD challenge", color: .white, angle: 7)
                            .scaleEffect(0.75)
                            .padding(6)
                    }
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(challenge.title).font(WyldType.display(26, relativeTo: .title2))
                            Text(challenge.tagline).font(NewspaperFont.system(size: 13)).opacity(0.9)
                                .multilineTextAlignment(.leading)
                        }
                        .foregroundStyle(.white)
                        .padding(14)
                    }
                    .clipped()
                VStack(alignment: .leading, spacing: 12) {
                    Label(challenge.cause, systemImage: "leaf.fill")
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(CommunityColor.nature)
                    WeekStrip(weeks: challenge.weeks, done: 0)
                    HStack {
                        Text("\(challenge.weeks.count) treks · \(Int(challenge.totalKm.rounded())) km · starts \(CommunityDate.short(challenge.startDate))")
                            .font(NewspaperFont.system(size: 12))
                            .foregroundStyle(CommunityColor.inkSoft)
                        Spacer(minLength: 4)
                        if joined {
                            Label("Joined", systemImage: "checkmark").font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.nature)
                        } else {
                            Text("\(StatTile.compact(challenge.participants)) in").font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.muted)
                        }
                    }
                }
                .padding(14)
            }
            .background(CommunityColor.card)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(CommunityColor.line, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressScaleStyle())
    }
}

// Weeks as a stepped meter: one block per week, done weeks filled (same olive ramp as the meters).
struct WeekStrip: View {
    let weeks: [TrekChallenge.Week]
    let done: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(weeks.indices, id: \.self) { i in
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(i < done ? CommunityColor.meterFill : CommunityColor.meterTrack)
                    .overlay(RoundedRectangle(cornerRadius: 3, style: .continuous).strokeBorder(CommunityColor.meterFill.opacity(0.18), lineWidth: 0.5))
                    .frame(height: 10)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(done) of \(weeks.count) weeks done")
    }
}

// A challenge's page: the motive, the story behind it, the weekly plan, the stamp you earn.
struct ChallengeDetailView: View {
    let challenge: TrekChallenge
    @Environment(CommunityStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let joined = store.joinedChallenges.contains(challenge.id)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                CommunityHero(photo: challenge.photo, kicker: "CHALLENGE · \(challenge.durationLabel.uppercased())",
                              title: challenge.title, subtitle: challenge.tagline)
                VStack(alignment: .leading, spacing: 24) {
                    StatTileRow {
                        StatTile(label: "Treks", value: challenge.weeks.count)
                        StatTile(label: "Kilometres", value: Int(challenge.totalKm.rounded()))
                        StatTile(label: "Trekkers in", value: challenge.participants + (joined ? 1 : 0))
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("WHY THIS CHALLENGE").wyldLabelStyle(CommunityColor.nature, size: 11)
                        Text(challenge.motive)
                            .font(WyldType.display(20, relativeTo: .title3))
                            .foregroundStyle(CommunityColor.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(challenge.inspiration)
                            .font(NewspaperFont.system(size: 14))
                            .italic()
                            .foregroundStyle(CommunityColor.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        CommunitySectionHeader(title: "Week by week").padding(.bottom, 12)
                        ForEach(Array(challenge.weeks.enumerated()), id: \.offset) { i, week in
                            weekRow(i, week, last: i == challenge.weeks.count - 1)
                        }
                    }
                    HStack(spacing: 16) {
                        VintageStamp(title: challenge.stampTitle, subtitle: "Finished \(challenge.durationLabel.components(separatedBy: " · ").first ?? "")",
                                     color: challenge.stampColor, angle: -6)
                        Text("Finish every week to earn the \(challenge.stampTitle) stamp in your passport.")
                            .font(NewspaperFont.system(size: 14))
                            .foregroundStyle(CommunityColor.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .communityCard()
                }
                .padding(20)
                .padding(.bottom, 90)
            }
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(edges: .top)
        .background(ExploreColor.bgBase.ignoresSafeArea())
        .overlay(alignment: .topLeading) { ExploreGlassBackButton { dismiss() }.padding(.leading, 16) }
        .safeAreaInset(edge: .bottom) {
            CommunityBottomBar {
                CommunityPrimaryButton(title: joined ? "You're in · week 1 starts \(CommunityDate.short(challenge.startDate))" : "Join the challenge",
                                       systemImage: joined ? "checkmark" : "flag", style: joined ? .done : .filled) {
                    withAnimation(.spring(duration: 0.3)) {
                        if joined { store.joinedChallenges.remove(challenge.id) } else { store.joinedChallenges.insert(challenge.id) }
                    }
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .swipeBackEnabled()
        .sensoryFeedback(.success, trigger: joined) { _, new in new }
    }

    private func weekRow(_ i: Int, _ week: TrekChallenge.Week, last: Bool) -> some View {
        let date = Calendar.current.date(byAdding: .day, value: i * 7, to: challenge.startDate) ?? challenge.startDate
        return Button { store.path.append(.trail(week.trekID)) } label: {
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 0) {
                    Text("\(i + 1)")
                        .font(WyldType.displayFixed(15))
                        .foregroundStyle(CommunityColor.ink)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(CommunityColor.card))
                        .overlay(Circle().strokeBorder(CommunityColor.ink.opacity(0.6), lineWidth: 1))
                    if !last { Rectangle().fill(CommunityColor.line).frame(width: 1).frame(maxHeight: .infinity) }
                }
                TrekPhotoView(imageName: week.trek.photo.imageNames[0])
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("WEEK \(i + 1) · \(CommunityDate.short(date).uppercased())").wyldLabelStyle(CommunityColor.muted, size: 10)
                    Text(week.trek.name).font(NewspaperFont.system(size: 16)).foregroundStyle(CommunityColor.ink)
                    Text(week.task).font(NewspaperFont.system(size: 13)).foregroundStyle(CommunityColor.inkSoft)
                }
                Spacer(minLength: 0)
            }
            .padding(.bottom, last ? 0 : 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Week \(i + 1), \(week.trek.name), \(week.task)")
    }
}

// MARK: - Trekker profile

// Someone else's profile, laid out like your own (ProfileView): back · "Profile", photo, name,
// role and follower count (count only: no following count, no list of who follows), then
// treks and km, what their treks gave back to nature, groups you can join, and their posts.
struct TrekkerProfileView: View {
    let trekker: Trekker
    @Environment(CommunityStore.self) private var store

    var body: some View {
        let posts = CommunitySamples.stories.filter { $0.authorID == trekker.id }
        let upcoming = store.openTreks(hostedBy: trekker.id)
        let leading = CommunitySamples.expeditions.filter { $0.leadID == trekker.id }
        ScrollView {
            VStack(spacing: 0) {
                VStack(spacing: 12) {
                    ProfileIdentity(name: trekker.name, badgeSymbol: trekker.role.symbol,
                                    badgeText: badgeText, followers: store.followers(of: trekker)) {
                        TrekkerAvatar(trekker: trekker, size: 112)
                    }
                    Label(trekker.homeBase, systemImage: "location")
                        .font(NewspaperFont.system(size: 13))
                        .foregroundStyle(ProfileStyle.muted)
                    Text(trekker.bio)
                        .font(NewspaperFont.system(size: 15))
                        .foregroundStyle(ProfileStyle.text)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 24)
                    FollowButton(trekkerID: trekker.id)
                }
                .padding(.top, 24)

                VStack(alignment: .leading, spacing: 16) {
                    ProfileStatsCard(items: [("Treks", trekker.treksDone.formatted()),
                                             ("Km walked", trekker.kmWalked.formatted())])
                    VStack(alignment: .leading, spacing: 10) {
                        CommunitySectionHeader(title: "For nature", subtitle: "What \(trekker.firstName)'s treks have given back")
                        ProfileStatsCard(items: [("Records logged", trekker.recordsLogged.formatted())]
                                         + (trekker.role.isExpert ? [("IDs confirmed", trekker.idsConfirmed.formatted())] : []))
                    }
                    .padding(.top, 8)

                    if !upcoming.isEmpty || !leading.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            CommunitySectionHeader(title: "Trek with \(trekker.firstName)", subtitle: "Upcoming groups you can join")
                            ForEach(upcoming) { OpenTrekCard(openTrek: $0) }
                            ForEach(leading) { ExpeditionCard(expedition: $0) }
                        }
                        .padding(.top, 8)
                    }
                    if !posts.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            CommunitySectionHeader(title: "Posts")
                            ForEach(posts) { StoryCard(story: $0) }
                        }
                        .padding(.top, 8)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 24)
                .padding(.bottom, 40)
            }
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .top, spacing: 0) { ProfileTopBar() }
        .background { OnboardingArtworkBackground() }
        .toolbar(.hidden, for: .navigationBar)
        .swipeBackEnabled()
    }

    // "Verified herpetologist", "Trail leader" or "Explorer".
    private var badgeText: String {
        guard let label = trekker.role.label else { return "Explorer" }
        return trekker.role.isExpert ? "Verified \(label.lowercased())" : label
    }
}
