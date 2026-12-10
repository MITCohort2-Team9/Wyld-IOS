import SwiftUI

// MARK: - Expedition

// A volunteer expedition: why it matters, what volunteers do, what to look for, who leads it.
struct ExpeditionDetailView: View {
    let expedition: Expedition
    @Environment(CommunityStore.self) private var store
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var confirm = false

    var body: some View {
        let lead = CommunitySamples.trekker(expedition.leadID)
        let joined = store.volunteered.contains(expedition.id)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                CommunityHero(photo: expedition.trek.photo.imageNames[min(1, expedition.trek.photo.count - 1)],
                              kicker: "VOLUNTEER EXPEDITION · \(expedition.trek.name.uppercased())",
                              title: expedition.title,
                              subtitle: "\(CommunityDate.short(expedition.date)) · \(expedition.startTime) · \(expedition.skillLevel)")
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("WHY IT MATTERS").wyldLabelStyle(CommunityColor.nature, size: 11)
                        Text(expedition.purpose)
                            .font(WyldType.display(20, relativeTo: .title3))
                            .foregroundStyle(CommunityColor.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    LabeledMeter(label: "Volunteers", value: expedition.volunteersSignedUp + (joined ? 1 : 0),
                                 total: expedition.volunteersNeeded, unit: "signed up")

                    VStack(alignment: .leading, spacing: 10) {
                        CommunitySectionHeader(title: "What you'll do")
                        ForEach(Array(expedition.whatYouDo.enumerated()), id: \.offset) { i, step in
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(i + 1)")
                                    .font(WyldType.displayFixed(16))
                                    .foregroundStyle(CommunityColor.nature)
                                    .frame(width: 26, height: 26)
                                    .overlay(Circle().strokeBorder(CommunityColor.nature, lineWidth: 1))
                                Text(step)
                                    .font(NewspaperFont.system(size: 15))
                                    .foregroundStyle(CommunityColor.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        CommunitySectionHeader(title: "Look out for")
                        ExploreFlowLayout(spacing: 6) {
                            ForEach(expedition.lookFor, id: \.self) { FindChip(find: $0) }
                        }
                    }

                    Button { store.path.append(.trekker(lead.id)) } label: {
                        HStack(spacing: 12) {
                            TrekkerAvatar(trekker: lead, size: 48)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Led by \(lead.name)").font(NewspaperFont.system(size: 16)).foregroundStyle(CommunityColor.ink)
                                RoleBadge(role: lead.role)
                                Text(lead.bio).font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.inkSoft).lineLimit(2)
                            }
                            Spacer(minLength: 0)
                        }
                        .communityCard()
                    }
                    .buttonStyle(.plain)

                    FieldCodeCard()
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
                    CommunityPrimaryButton(title: "You're volunteering · pass in My Journey", systemImage: "checkmark", style: .done) {
                        appState.journeySegment = .scheduled
                        appState.tab = .myJourney
                    }
                } else {
                    CommunityPrimaryButton(title: "Volunteer · \(expedition.spotsLeft) spots left", systemImage: "leaf") { confirm = true }
                        .disabled(expedition.spotsLeft == 0)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .swipeBackEnabled()
        .confirmationDialog("Volunteer for \(expedition.title)?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Volunteer and add to My Journey") {
                withAnimation(.spring(duration: 0.4)) { store.volunteer(expedition, appState: appState) }
            }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("\(CommunityDate.short(expedition.date)) at \(expedition.startTime). You agree to the field code: no chasing, baiting or touching.")
        }
        .sensoryFeedback(.success, trigger: joined)
    }
}

// MARK: - Survey project

// A long-running group survey: goal, how records are coming in, which trails count.
struct ProjectDetailView: View {
    let project: SurveyProject
    @Environment(CommunityStore.self) private var store
    @Environment(\.dismiss) private var dismiss


    var body: some View {
        let lead = CommunitySamples.trekker(project.leadID)
        let joined = store.joinedProjects.contains(project.id)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                CommunityHero(photo: project.photo, kicker: "GROUP SURVEY · \(project.kind.title.uppercased())",
                              title: project.title, subtitle: project.season)
                VStack(alignment: .leading, spacing: 22) {
                    Text(project.summary)
                        .font(NewspaperFont.system(size: 16))
                        .foregroundStyle(CommunityColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    StatTileRow {
                        StatTile(label: "Records", value: project.records)
                        StatTile(label: "Trekkers", value: project.contributors + (joined ? 1 : 0))
                        StatTile(label: "Trails", value: project.trails.count)
                    }
                    LabeledMeter(label: "Toward the goal", value: project.records, total: project.goal, unit: "records")
                    VStack(alignment: .leading, spacing: 12) {
                        CommunitySectionHeader(title: "Records by month", subtitle: "This season · tap a bar to read it")
                        MonthlyBars(months: project.monthly)
                    }
                    .communityCard()
                    VStack(alignment: .leading, spacing: 10) {
                        CommunitySectionHeader(title: "Trails in this survey")
                        ForEach(project.trails, id: \.self) { id in
                            let trek = Trek.byID(id)
                            Button { store.path.append(.trail(id)) } label: {
                                HStack(spacing: 12) {
                                    TrekPhotoView(imageName: trek.photo.imageNames[0])
                                        .frame(width: 52, height: 52)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(trek.name).font(NewspaperFont.system(size: 16)).foregroundStyle(CommunityColor.ink)
                                        Text("\(trek.distanceLabel) · \(trek.difficulty)").font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.inkSoft)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(CommunityColor.muted)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Button { store.path.append(.trekker(lead.id)) } label: {
                        HStack(spacing: 12) {
                            TrekkerAvatar(trekker: lead, size: 44)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Run by \(lead.name)").font(NewspaperFont.system(size: 16)).foregroundStyle(CommunityColor.ink)
                                RoleBadge(role: lead.role)
                            }
                            Spacer()
                        }
                        .communityCard()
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
                CommunityPrimaryButton(title: joined ? "You're in · your finds on these trails count" : "Join the survey",
                                       systemImage: joined ? "checkmark" : "plus", style: joined ? .done : .filled) {
                    withAnimation(.spring(duration: 0.3)) {
                        if joined { store.joinedProjects.remove(project.id) } else { store.joinedProjects.insert(project.id) }
                    }
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .swipeBackEnabled()
        .sensoryFeedback(.success, trigger: joined) { _, new in new }
    }
}

// MARK: - Needs ID

// A find that needs a name: the photo, the logger's note, suggestions with votes, the expert's
// confirmation or question, and a field to suggest a name.
struct NeedsIDDetailView: View {
    let find: UnidentifiedFind
    @Environment(CommunityStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""
    @FocusState private var typing: Bool

    var body: some View {
        let logger = CommunitySamples.trekker(find.loggedByID)
        let mine = store.suggestions[find.id]
        let totalVotes = max(find.suggestions.map(\.votes).reduce(0, +) + (mine == nil ? 0 : 1), 1)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                TrekPhotoView(imageName: find.photo)
                    .frame(height: 380)
                    .overlay(alignment: .bottomLeading) {
                        Label(find.confirmed == nil ? "Needs ID" : "Confirmed by an expert", systemImage: find.confirmed == nil ? "questionmark.circle" : "checkmark.seal.fill")
                            .font(NewspaperFont.system(size: 13))
                            .foregroundStyle(find.confirmed == nil ? CommunityColor.ink : .white)
                            .padding(.horizontal, 12).frame(height: 30)
                            .background(Capsule().fill(find.confirmed == nil ? Color(hex: 0xF4E4C4) : CommunityColor.nature))
                            .padding(16)
                    }
                    .clipped()
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(find.kind.title.uppercased()).wyldLabelStyle(CommunityColor.nature, size: 11)
                        Text(find.confirmed?.name ?? "What is this?")
                            .font(WyldType.display(28, relativeTo: .title))
                            .foregroundStyle(CommunityColor.ink)
                        Text("\(find.trek.name) · logged \(find.loggedAgo)")
                            .font(NewspaperFont.system(size: 13))
                            .foregroundStyle(CommunityColor.inkSoft)
                    }
                    HStack(alignment: .top, spacing: 10) {
                        TrekkerAvatar(trekker: logger, size: 34)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(logger.shortName).font(NewspaperFont.system(size: 14)).foregroundStyle(CommunityColor.ink)
                            Text("“\(find.note)”").font(NewspaperFont.system(size: 15)).foregroundStyle(CommunityColor.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    if find.sensitive { SensitiveNote() }
                    if let q = find.expertQuestion {
                        let expert = CommunitySamples.trekker(q.expertID)
                        HStack(alignment: .top, spacing: 10) {
                            TrekkerAvatar(trekker: expert, size: 34)
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text(expert.shortName).font(NewspaperFont.system(size: 14)).foregroundStyle(CommunityColor.ink)
                                    RoleBadge(role: expert.role)
                                }
                                Text(q.text).font(NewspaperFont.system(size: 14)).foregroundStyle(CommunityColor.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text("Asked \(logger.firstName) for more detail").font(NewspaperFont.system(size: 11)).foregroundStyle(CommunityColor.muted)
                            }
                        }
                        .communityCard()
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        CommunitySectionHeader(title: "Suggestions")
                        if find.suggestions.isEmpty && mine == nil {
                            Text("No suggestions yet. Be the first.")
                                .font(NewspaperFont.system(size: 14)).foregroundStyle(CommunityColor.inkSoft)
                        }
                        // Meter list: each suggestion's share of the votes.
                        ForEach(find.suggestions, id: \.self) { s in
                            suggestionRow(s.name, votes: s.votes + (mine == s.name ? 1 : 0), total: totalVotes,
                                          confirmedBy: s.confirmedByID.map { CommunitySamples.trekker($0) })
                        }
                        if let mine, !find.suggestions.contains(where: { $0.name == mine }) {
                            suggestionRow(mine, votes: 1, total: totalVotes, confirmedBy: nil, yours: true)
                        }
                    }
                    .communityCard()

                    if find.confirmed == nil {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(mine == nil ? "Suggest a name" : "You suggested \(mine!)")
                                .font(NewspaperFont.system(size: 14)).foregroundStyle(CommunityColor.inkSoft)
                            HStack(spacing: 8) {
                                TextField("Common or scientific name", text: $draft)
                                    .font(NewspaperFont.system(size: 16))
                                    .focused($typing)
                                    .submitLabel(.send)
                                    .onSubmit(send)
                                    .padding(.horizontal, 14).frame(height: 48)
                                    .background(Capsule().fill(CommunityColor.card))
                                    .overlay(Capsule().strokeBorder(CommunityColor.line))
                                Button(action: send) {
                                    Image(systemName: "arrow.up").font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                                        .frame(width: 48, height: 48).background(Circle().fill(CommunityColor.action))
                                }
                                .buttonStyle(PressScaleStyle())
                                .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                                .accessibilityLabel("Send suggestion")
                            }
                            ExploreFlowLayout(spacing: 6) {
                                ForEach(find.suggestions, id: \.self) { s in
                                    Button { store.suggestions[find.id] = s.name } label: {
                                        Text("Agree: \(s.name)").font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.ink)
                                            .padding(.horizontal, 10).frame(height: 30)
                                            .background(Capsule().strokeBorder(CommunityColor.ink.opacity(0.5)))
                                            .frame(minHeight: 44)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 40)
            }
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .ignoresSafeArea(edges: .top)
        .background(ExploreColor.bgBase.ignoresSafeArea())
        .overlay(alignment: .topLeading) { ExploreGlassBackButton { dismiss() }.padding(.leading, 16) }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .swipeBackEnabled()
    }

    private func send() {
        let name = draft.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        store.suggestions[find.id] = name
        draft = ""
        typing = false
    }

    private func suggestionRow(_ name: String, votes: Int, total: Int, confirmedBy: Trekker?, yours: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(name).font(NewspaperFont.system(size: 16)).foregroundStyle(CommunityColor.ink)
                if yours { Text("· yours").font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.muted) }
                Spacer()
                Text("\(votes) vote\(votes == 1 ? "" : "s")").font(NewspaperFont.system(size: 13)).foregroundStyle(CommunityColor.inkSoft).monospacedDigit()
            }
            CommunityMeter(value: Double(votes), total: Double(total), height: 6)
            if let confirmedBy {
                Label("Confirmed by \(confirmedBy.name)", systemImage: "checkmark.seal.fill")
                    .font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.nature)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
