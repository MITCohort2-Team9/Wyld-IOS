import SwiftUI

// The Community tab (Figma CO/8.1, extended): group treks to join, expeditions that collect nature
// data for researchers, and multi-week challenges. There is no stories feed: WYLD isn't a social
// app. A trekker's posts live on their profile.
struct CommunityView: View {
    @Environment(AppState.self) private var appState
    @Environment(CommunityStore.self) private var store
    @State private var showProfile = false

    var body: some View {
        @Bindable var store = store
        NavigationStack(path: $store.path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    CommunitySegmentedControl(selection: $store.section)
                    Group {
                        switch store.section {
                        case .treks: CommunityTreksSection()
                        case .expeditions: CommunityExpeditionsSection()
                        case .challenges: CommunityChallengesSection()
                        }
                    }
                    .transition(.opacity)
                    CommunitySampleNote()
                }
                .padding(.horizontal, TabHeader.leading)
                .padding(.top, TabHeader.top)
                .padding(.bottom, 32)
                .animation(.easeInOut(duration: 0.2), value: store.section)
            }
            .scrollIndicators(.hidden)
            .background { PhotoBackdrop(photoName: backdrop) }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showProfile) { ProfileView() }
            .navigationDestination(for: CommunityRoute.self) { route in
                switch route {
                case .trekker(let id): TrekkerProfileView(trekker: CommunitySamples.trekker(id))
                case .openTrek(let id): OpenTrekDetailView(openTrek: CommunitySamples.openTreks.first { $0.id == id }!)
                case .expedition(let id): ExpeditionDetailView(expedition: CommunitySamples.expeditions.first { $0.id == id }!)
                case .project(let id): ProjectDetailView(project: CommunitySamples.projects.first { $0.id == id }!)
                case .needsID(let id): NeedsIDDetailView(find: CommunitySamples.needsID.first { $0.id == id }!)
                case .challenge(let id): ChallengeDetailView(challenge: CommunitySamples.challenges.first { $0.id == id }!)
                case .trail(let id): TrekDetailView(trek: .byID(id))
                }
            }
        }
    }

    // The blurred photo behind the tab follows the section.
    private var backdrop: String {
        switch store.section {
        case .treks: "Photos/rajmachi-fort-1"
        case .expeditions: "Photos/andharban-2"
        case .challenges: "Photos/rajgad-fort-2"
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                TabTitle(text: "Community")
                Spacer(minLength: 8)
                ProfileAvatarButton { showProfile = true }
            }
            Text("Trekkers, field notes and expeditions near Pune")
                .font(NewspaperFont.system(size: 14))
                .foregroundStyle(CommunityColor.inkSoft)
        }
    }
}

// Pill segmented control (Figma CO/8.1 "Stories & finds | Expeditions", now four sections).
struct CommunitySegmentedControl: View {
    @Binding var selection: CommunitySection
    @Namespace private var thumb

    var body: some View {
        HStack(spacing: 2) {
            ForEach(CommunitySection.allCases) { section in
                let on = section == selection
                Button {
                    withAnimation(.spring(duration: 0.3, bounce: 0.15)) { selection = section }
                } label: {
                    Text(section.rawValue)
                        .font(NewspaperFont.system(size: 14))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(on ? CommunityColor.ink : CommunityColor.inkSoft)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background {
                            if on {
                                Capsule().fill(CommunityColor.card)
                                    .shadow(color: .black.opacity(0.1), radius: 3, y: 1)
                                    .matchedGeometryEffect(id: "thumb", in: thumb)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(3)
        .background(Capsule().fill(CommunityColor.segmentFill))
        .sensoryFeedback(.selection, trigger: selection)
    }
}

// MARK: - Posts

// A trek post, shown on the trekker's profile (Figma CO/8.1 card): author over the photo, title and stats at the bottom of it,
// then the caption, the finds logged and the actions.
struct StoryCard: View {
    let story: TrekStory
    @Environment(CommunityStore.self) private var store

    var body: some View {
        let author = CommunitySamples.trekker(story.authorID)
        let cheered = store.cheered.contains(story.id)
        VStack(alignment: .leading, spacing: 0) {
            Button { store.path.append(.trail(story.trekID)) } label: {
                TrekPhotoView(imageName: story.photo)
                    .frame(height: 250)
                    .overlay {
                        LinearGradient(stops: [.init(color: .black.opacity(0.45), location: 0),
                                               .init(color: .clear, location: 0.3),
                                               .init(color: .clear, location: 0.5),
                                               .init(color: .black.opacity(0.7), location: 1)],
                                       startPoint: .top, endPoint: .bottom)
                    }
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(story.title)
                                .font(WyldType.display(22, relativeTo: .title2))
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("\(story.distance) · \(story.duration) · \(story.climb)")
                                .font(NewspaperFont.system(size: 13))
                                .opacity(0.9)
                        }
                        .foregroundStyle(.white)
                        .padding(16)
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(story.title). Open the trail")
            .overlay(alignment: .topLeading) {
                Button { store.path.append(.trekker(author.id)) } label: {
                    HStack(spacing: 8) {
                        TrekkerAvatar(trekker: author, size: 34)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(author.shortName).font(NewspaperFont.system(size: 15))
                            Text("\(story.postedAgo)\(author.role.label.map { " · \($0)" } ?? "")")
                                .font(NewspaperFont.system(size: 12)).opacity(0.85)
                        }
                        .foregroundStyle(.white)
                    }
                    .padding(14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(author.name), \(story.postedAgo)")
            }

            VStack(alignment: .leading, spacing: 12) {
                Text(story.caption)
                    .font(NewspaperFont.system(size: 15))
                    .foregroundStyle(CommunityColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                ExploreFlowLayout(spacing: 6) {
                    ForEach(story.finds, id: \.self) { FindChip(find: $0) }
                }
                if story.finds.contains(where: \.sensitive) {
                    SensitiveNote(text: "\(story.finds.filter(\.sensitive).count) sighting hidden on public maps to protect sensitive species")
                }
                if let next = store.openTreks(hostedBy: author.id).first {
                    Button { store.path.append(.openTrek(next.id)) } label: {
                        HStack(spacing: 10) {
                            DateStamp(date: next.date).scaleEffect(0.8).frame(width: 40, height: 50)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Trek with \(author.firstName)")
                                    .font(NewspaperFont.system(size: 15))
                                    .foregroundStyle(CommunityColor.ink)
                                Text("\(next.trek.name) · \(next.spotsLeft) spots left")
                                    .font(NewspaperFont.system(size: 12))
                                    .foregroundStyle(CommunityColor.inkSoft)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(CommunityColor.action)
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ExploreColor.detailPanel))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Divider().overlay(CommunityColor.line)
                HStack(spacing: 18) {
                    Button { withAnimation(.spring(duration: 0.3, bounce: 0.4)) { store.toggleCheer(story.id) } } label: {
                        Label("\(story.cheers + (cheered ? 1 : 0))", systemImage: cheered ? "hands.clap.fill" : "hands.clap")
                            .foregroundStyle(cheered ? CommunityColor.action : CommunityColor.inkSoft)
                            .contentTransition(.numericText())
                            .frame(minHeight: 32)
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.impact(weight: .light), trigger: cheered)
                    .accessibilityLabel(cheered ? "Cheered, \(story.cheers + 1)" : "Cheer, \(story.cheers)")
                    Label("\(story.comments)", systemImage: "bubble.left")
                        .foregroundStyle(CommunityColor.inkSoft)
                        .accessibilityLabel("\(story.comments) comments")
                    Spacer()
                    if !store.isFollowing(author.id) {
                        FollowButton(trekkerID: author.id, compact: true)
                    }
                }
                .font(NewspaperFont.system(size: 14))
            }
            .padding(14)
        }
        .background(CommunityColor.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(CommunityColor.line, lineWidth: 1))
    }
}

// Photo tile for a find that needs an ID.
struct NeedsIDTile: View {
    let find: UnidentifiedFind
    var width: CGFloat = 150
    @Environment(CommunityStore.self) private var store

    var body: some View {
        Button { store.path.append(.needsID(find.id)) } label: {
            TrekPhotoView(imageName: find.photo)
                .frame(width: width, height: width * 1.2)
                .overlay {
                    LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
                }
                .overlay(alignment: .topLeading) {
                    HStack(spacing: 4) {
                        Image(systemName: find.confirmed == nil ? "questionmark" : "checkmark.seal.fill")
                        Text(find.confirmed == nil ? "Needs ID" : "Confirmed")
                    }
                    .font(NewspaperFont.system(size: 11))
                    .foregroundStyle(find.confirmed == nil ? CommunityColor.ink : .white)
                    .padding(.horizontal, 8).frame(height: 22)
                    .background(Capsule().fill(find.confirmed == nil ? Color(hex: 0xF4E4C4) : CommunityColor.nature))
                    .padding(8)
                }
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(find.kind.title).font(NewspaperFont.system(size: 14))
                        Text("\(find.trek.name) · \(find.suggestions.count) suggestions")
                            .font(NewspaperFont.system(size: 11)).opacity(0.85).lineLimit(1)
                    }
                    .foregroundStyle(.white)
                    .padding(10)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel("\(find.kind.title) on \(find.trek.name), \(find.confirmed == nil ? "needs ID" : "confirmed")")
    }
}
