import SwiftUI

// "Treks": upcoming group treks led by people in the community. Open treks can be joined straight
// away; others need the leader's OK ("Request to join").
struct CommunityTreksSection: View {
    enum Filter: String, CaseIterable { case all = "All", weekend = "This weekend", beginner = "Beginner-friendly", cause = "For a cause" }
    @State private var filter: Filter = .all
    @Environment(CommunityStore.self) private var store

    private var treks: [OpenTrek] {
        CommunitySamples.openTreks.filter {
            switch filter {
            case .all: true
            case .weekend: $0.daysAhead <= daysToSaturday(sunday: true)
            case .beginner: $0.trek.difficulty.lowercased() == "easy" || !$0.needsRequest && $0.pace.lowercased().contains("easy")
            case .cause: $0.forCause != nil
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Filter.allCases, id: \.self) { f in
                        Button { withAnimation(.easeInOut(duration: 0.2)) { filter = f } } label: {
                            CommunityFilterChip(label: f.rawValue, selected: filter == f).frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(filter == f ? .isSelected : [])
                    }
                }
                .padding(.horizontal, TabHeader.leading)
            }
            .scrollIndicators(.hidden)
            .padding(.horizontal, -TabHeader.leading)

            if treks.isEmpty {
                Text("No group treks match yet. Try another filter.")
                    .font(NewspaperFont.system(size: 15))
                    .foregroundStyle(CommunityColor.inkSoft)
                    .communityCard()
            }
            ForEach(treks) { OpenTrekCard(openTrek: $0) }

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "location.slash").foregroundStyle(Color(hex: 0x3D5A73))
                Text("Joining doesn't share your location. You'll be asked when the group trek starts.")
                    .font(NewspaperFont.system(size: 13))
                    .foregroundStyle(Color(hex: 0x3D5A73))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(hex: 0xDCE6EE)))
        }
    }
}

// Card for a group trek: photo with the date stamp, then the leader, spots and how to join.
struct OpenTrekCard: View {
    let openTrek: OpenTrek
    @Environment(CommunityStore.self) private var store

    var body: some View {
        let host = CommunitySamples.trekker(openTrek.hostID)
        Button { store.path.append(.openTrek(openTrek.id)) } label: {
            VStack(alignment: .leading, spacing: 0) {
                TrekPhotoView(imageName: openTrek.trek.photo.imageNames[0])
                    .frame(height: 170)
                    .overlay { LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .center, endPoint: .bottom) }
                    .overlay(alignment: .topLeading) { DateStamp(date: openTrek.date).padding(12) }
                    .overlay(alignment: .topTrailing) { accessPill.padding(12) }
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(openTrek.title)
                                .font(WyldType.display(21, relativeTo: .title3))
                                .multilineTextAlignment(.leading)
                            Text("\(openTrek.trek.distanceLabel) · \(openTrek.trek.durationLabel) · \(openTrek.trek.difficulty) · \(openTrek.startTime)")
                                .font(NewspaperFont.system(size: 12)).opacity(0.9)
                        }
                        .foregroundStyle(.white)
                        .padding(14)
                    }
                    .clipped()
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        TrekkerAvatar(trekker: host, size: 34)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Led by \(host.shortName)").font(NewspaperFont.system(size: 15)).foregroundStyle(CommunityColor.ink)
                            Text("\(CommunityDate.relative(openTrek.date)) · \(openTrek.pace)")
                                .font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.inkSoft)
                        }
                        Spacer()
                        statusLabel
                    }
                    if let cause = openTrek.forCause {
                        Label(cause, systemImage: "leaf.fill")
                            .font(NewspaperFont.system(size: 12))
                            .foregroundStyle(CommunityColor.nature)
                    }
                    LabeledMeter(label: "Spots", value: openTrek.spotsTaken + (store.joinedTreks.contains(openTrek.id) ? 1 : 0),
                                 total: openTrek.spotsTotal, unit: "taken")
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

    private var accessPill: some View {
        Text(openTrek.needsRequest ? "On request" : "Open to join")
            .font(NewspaperFont.system(size: 12))
            .foregroundStyle(CommunityColor.ink)
            .padding(.horizontal, 10).frame(height: 26)
            .background(Capsule().fill(Color.wyld.tagOnPhoto))
    }

    @ViewBuilder private var statusLabel: some View {
        if store.joinedTreks.contains(openTrek.id) {
            Label("Going", systemImage: "checkmark").font(NewspaperFont.system(size: 13)).foregroundStyle(CommunityColor.nature)
        } else if store.requestedTreks.contains(openTrek.id) {
            Label("Requested", systemImage: "clock").font(NewspaperFont.system(size: 13)).foregroundStyle(Color(hex: 0x8A6A2E))
        }
    }
}

// The group trek's page: the trail, the leader, the plan and who's going; Join or Request to join.
struct OpenTrekDetailView: View {
    let openTrek: OpenTrek
    @Environment(CommunityStore.self) private var store
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var showJoin = false

    var body: some View {
        let host = CommunitySamples.trekker(openTrek.hostID)
        let joined = store.joinedTreks.contains(openTrek.id)
        let requested = store.requestedTreks.contains(openTrek.id)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                CommunityHero(photo: openTrek.trek.photo.imageNames[0], kicker: openTrek.trek.name.uppercased(),
                              title: openTrek.title, subtitle: "\(CommunityDate.short(openTrek.date)) · \(openTrek.startTime)")
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 0) {
                        stat(openTrek.trek.distanceLabel, "Distance")
                        stat(openTrek.trek.durationLabel, "Time")
                        stat(openTrek.trek.climbValue, openTrek.trek.climbLabel)
                        stat(openTrek.trek.difficulty, "Level")
                    }
                    Button { store.path.append(.trekker(host.id)) } label: {
                        HStack(spacing: 12) {
                            TrekkerAvatar(trekker: host, size: 48)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(host.name).font(NewspaperFont.system(size: 17)).foregroundStyle(CommunityColor.ink)
                                RoleBadge(role: host.role)
                                Text("\(host.treksDone) treks · \(StatTile.compact(store.followers(of: host))) followers")
                                    .font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.inkSoft)
                            }
                            Spacer()
                            FollowButton(trekkerID: host.id, compact: true)
                        }
                        .communityCard()
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 10) {
                        CommunitySectionHeader(title: "The plan")
                        planRow("calendar", "When", "\(CommunityDate.short(openTrek.date)), meet at \(openTrek.startTime)")
                        planRow("mappin.and.ellipse", "Meet point", openTrek.meetPoint)
                        planRow("figure.hiking", "Pace", openTrek.pace)
                        if case .onRequest(let why) = openTrek.access {
                            planRow("hand.raised", "To join", "\(host.firstName) approves each request · \(why)")
                        }
                        if let cause = openTrek.forCause { planRow("leaf", "For a cause", cause) }
                        Text("“\(openTrek.note)”")
                            .font(NewspaperFont.system(size: 15))
                            .foregroundStyle(CommunityColor.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 4)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        CommunitySectionHeader(title: "Who's going")
                        MemberStack(ids: [host.id] + openTrek.goingIDs,
                                    label: "\(openTrek.spotsTaken + (joined ? 1 : 0)) going · \(max(openTrek.spotsLeft - (joined ? 1 : 0), 0)) spots left")
                        LabeledMeter(label: "Spots", value: openTrek.spotsTaken + (joined ? 1 : 0), total: openTrek.spotsTotal, unit: "taken")
                    }

                    Button { store.path.append(.trail(openTrek.trekID)) } label: {
                        HStack {
                            Text("See the trail page").font(NewspaperFont.system(size: 15))
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(CommunityColor.ink)
                        .communityCard(radius: 14, padding: 14)
                    }
                    .buttonStyle(.plain)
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
                if joined {
                    CommunityPrimaryButton(title: "You're going · pass in My Journey", systemImage: "checkmark", style: .done) {
                        appState.journeySegment = .scheduled
                        appState.tab = .myJourney
                    }
                } else if requested {
                    CommunityPrimaryButton(title: "Requested · \(host.firstName) will reply", systemImage: "clock", style: .outline) {}
                        .disabled(true)
                } else {
                    CommunityPrimaryButton(title: openTrek.needsRequest ? "Request to join" : "Join trek") { showJoin = true }
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .swipeBackEnabled()
        #if DEBUG
        .task {
            guard DebugLaunch.is("communityJoinSheet") || DebugLaunch.is("communityRequestSheet") else { return }
            try? await Task.sleep(for: .seconds(1)); showJoin = true
        }
        #endif
        .sheet(isPresented: $showJoin) {
            JoinTrekSheet(openTrek: openTrek)
                // The request sheet has a note field, so it opens tall.
                .presentationDetents(openTrek.needsRequest ? [.large] : [.medium, .large])
                .presentationBackground(ExploreColor.sheetBackground)
                .presentationCornerRadius(28)
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(NewspaperFont.system(size: 18)).foregroundStyle(CommunityColor.ink).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func planRow(_ symbol: String, _ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).font(.system(size: 15)).foregroundStyle(CommunityColor.action).frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.inkSoft)
                Text(value).font(NewspaperFont.system(size: 15)).foregroundStyle(CommunityColor.ink).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// Join / request sheet (Figma G/06 "Join group — preview before joining" and G/07 "Joined").
struct JoinTrekSheet: View {
    let openTrek: OpenTrek
    @Environment(CommunityStore.self) private var store
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var message = ""
    @State private var done = false

    var body: some View {
        let host = CommunitySamples.trekker(openTrek.hostID)
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(done ? (openTrek.needsRequest ? "Request sent" : "You're in") : (openTrek.needsRequest ? "Request to join" : "Join this trek"))
                    .font(WyldType.display(26, relativeTo: .title))
                    .foregroundStyle(CommunityColor.ink)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 13, weight: .semibold)).foregroundStyle(CommunityColor.inkSoft)
                        .frame(width: 32, height: 32).background(Circle().fill(CommunityColor.segmentFill))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }
            HStack(spacing: 12) {
                Image(systemName: "point.topleft.down.to.point.bottomright.curvepath").foregroundStyle(CommunityColor.nature)
                VStack(alignment: .leading, spacing: 2) {
                    Text(openTrek.trek.name).font(NewspaperFont.system(size: 17)).foregroundStyle(CommunityColor.ink)
                    Text("\(CommunityDate.short(openTrek.date)), \(openTrek.startTime) · led by \(host.shortName)")
                        .font(NewspaperFont.system(size: 13)).foregroundStyle(CommunityColor.inkSoft)
                }
            }
            .communityCard(radius: 14)

            if done {
                if openTrek.needsRequest {
                    Text("\(host.firstName) usually replies within a day. If they say yes, the trek appears in My Journey.")
                        .font(NewspaperFont.system(size: 15)).foregroundStyle(CommunityColor.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Label("Boarding pass added to My Journey › Scheduled", systemImage: "ticket")
                        .font(NewspaperFont.system(size: 15)).foregroundStyle(CommunityColor.nature)
                }
                CommunityPrimaryButton(title: "Done") { dismiss() }
                if !openTrek.needsRequest {
                    Button("See it in My Journey") {
                        dismiss()
                        appState.journeySegment = .scheduled
                        appState.tab = .myJourney
                    }
                    .font(NewspaperFont.system(size: 16))
                    .foregroundStyle(CommunityColor.action)
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
            } else {
                MemberStack(ids: [host.id] + openTrek.goingIDs, label: "\(openTrek.spotsTaken) members · \(openTrek.spotsLeft) spots left")
                if openTrek.needsRequest {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("A note for \(host.firstName)").font(NewspaperFont.system(size: 13)).foregroundStyle(CommunityColor.inkSoft)
                        TextField("e.g. I did Rajgad and Torna last month", text: $message, axis: .vertical)
                            .font(NewspaperFont.system(size: 15))
                            .lineLimit(2...4)
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(CommunityColor.card))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(CommunityColor.line))
                    }
                }
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "location.slash").font(.system(size: 13))
                    Text("Joining doesn't share your location. You'll be asked when the group trek starts.")
                        .font(NewspaperFont.system(size: 13))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(Color(hex: 0x3D5A73))
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(hex: 0xDCE6EE)))
                CommunityPrimaryButton(title: openTrek.needsRequest ? "Send request" : "Join group") {
                    withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
                        if openTrek.needsRequest { store.request(openTrek) } else { store.join(openTrek, appState: appState) }
                        done = true
                    }
                }
                Button("Not now") { dismiss() }
                    .font(NewspaperFont.system(size: 16))
                    .foregroundStyle(CommunityColor.action)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .padding(.top, 8)
        .sensoryFeedback(.success, trigger: done)
    }
}

// Photo hero for pushed Community pages, as the trail page's hero.
struct CommunityHero: View {
    let photo: String
    let kicker: String
    let title: String
    let subtitle: String
    var height: CGFloat = 360

    var body: some View {
        TrekPhotoView(imageName: photo)
            .frame(height: height)
            .overlay {
                LinearGradient(stops: [.init(color: .black.opacity(0.4), location: 0), .init(color: .clear, location: 0.3),
                                       .init(color: .clear, location: 0.45), .init(color: .black.opacity(0.7), location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(kicker).wyldLabelStyle(WyldPalette.goldLight, size: 11)
                    Text(title)
                        .font(WyldType.display(32, relativeTo: .largeTitle))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(subtitle).font(NewspaperFont.system(size: 15)).opacity(0.9)
                }
                .foregroundStyle(.white)
                .padding(20)
                .padding(.bottom, 4)
            }
            .clipped()
    }
}
