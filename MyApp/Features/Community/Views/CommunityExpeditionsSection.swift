import SwiftUI

// "For nature": treks with a purpose. Volunteer expeditions led by experts, long-running group
// surveys, researchers' requests for particular trails, and finds that still need a name.
struct CommunityExpeditionsSection: View {
    @Environment(CommunityStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            VStack(alignment: .leading, spacing: 10) {
                EditorialHeader(kicker: "Trails for a cause", title: "Trek for nature", size: 30)
                Text("Walk the trail, log what lives there. Ecologists and geologists use what you record to see how each trail is changing.")
                    .font(NewspaperFont.system(size: 16))
                    .foregroundStyle(CommunityColor.ink)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                // Figures as a quiet strip, not raised boxes, so the intro above stays the thing you read.
                NatureFigures(items: [("3,226", "records this season"), ("38", "notable sightings"), ("4", "used in studies")])
                    .padding(.top, 4)
            }

            VStack(alignment: .leading, spacing: 12) {
                CommunitySectionHeader(title: "Volunteer expeditions", subtitle: "Group treks to collect data, led by verified experts")
                ForEach(CommunitySamples.expeditions) { ExpeditionCard(expedition: $0) }
            }

            VStack(alignment: .leading, spacing: 12) {
                CommunitySectionHeader(title: "Group surveys", subtitle: "Add records from any trek you do")
                // Meter list: one row per project, each against its own goal.
                VStack(spacing: 0) {
                    ForEach(Array(CommunitySamples.projects.enumerated()), id: \.element.id) { i, p in
                        Button { store.path.append(.project(p.id)) } label: { ProjectRow(project: p) }
                            .buttonStyle(.plain)
                        if i < CommunitySamples.projects.count - 1 { Divider().overlay(CommunityColor.line).padding(.vertical, 4) }
                    }
                }
                .communityCard()
            }

            VStack(alignment: .leading, spacing: 12) {
                CommunitySectionHeader(title: "Wanted on the trails", subtitle: "Researchers asking trekkers to look out for something")
                ForEach(CommunitySamples.requests) { FieldRequestRow(request: $0) }
            }

            VStack(alignment: .leading, spacing: 12) {
                CommunitySectionHeader(title: "Needs ID", subtitle: "Suggest a name. Verified experts confirm.")
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(CommunitySamples.needsID) { find in
                        GeometryReader { geo in NeedsIDTile(find: find, width: geo.size.width) }
                            .aspectRatio(1 / 1.2, contentMode: .fit)
                    }
                }
            }

            FieldCodeCard()
        }
    }
}

// Season figures under the intro: plain numbers between hairlines, no cards.
struct NatureFigures: View {
    let items: [(value: String, label: String)]

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(items.indices, id: \.self) { i in
                if i > 0 {
                    Rectangle().fill(CommunityColor.line).frame(width: 1).padding(.horizontal, 12)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(items[i].value)
                        .font(WyldType.display(22, relativeTo: .title3))
                        .foregroundStyle(CommunityColor.ink)
                        .monospacedDigit()
                    Text(items[i].label)
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(CommunityColor.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(items[i].value) \(items[i].label)")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 10)
        .overlay(alignment: .top) { Rectangle().fill(CommunityColor.line).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(CommunityColor.line).frame(height: 1) }
    }
}

// Expedition card: photo + date, purpose, the lead expert and how many volunteers are still needed.
struct ExpeditionCard: View {
    let expedition: Expedition
    @Environment(CommunityStore.self) private var store

    var body: some View {
        let lead = CommunitySamples.trekker(expedition.leadID)
        let joined = store.volunteered.contains(expedition.id)
        Button { store.path.append(.expedition(expedition.id)) } label: {
            VStack(alignment: .leading, spacing: 0) {
                TrekPhotoView(imageName: expedition.trek.photo.imageNames[min(1, expedition.trek.photo.count - 1)])
                    .frame(height: 150)
                    .overlay { LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .center, endPoint: .bottom) }
                    .overlay(alignment: .topLeading) { DateStamp(date: expedition.date).padding(12) }
                    .overlay(alignment: .topTrailing) {
                        Label("Expedition", systemImage: "leaf.fill")
                            .font(NewspaperFont.system(size: 12))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10).frame(height: 26)
                            .background(Capsule().fill(CommunityColor.nature))
                            .padding(12)
                    }
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(expedition.title).font(WyldType.display(21, relativeTo: .title3))
                            Text("\(expedition.trek.name) · \(expedition.startTime) · \(expedition.skillLevel)")
                                .font(NewspaperFont.system(size: 12)).opacity(0.9)
                        }
                        .foregroundStyle(.white)
                        .padding(14)
                    }
                    .clipped()
                VStack(alignment: .leading, spacing: 10) {
                    Text(expedition.purpose)
                        .font(NewspaperFont.system(size: 14))
                        .foregroundStyle(CommunityColor.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8) {
                        TrekkerAvatar(trekker: lead, size: 28)
                        Text("Led by \(lead.shortName)").font(NewspaperFont.system(size: 13)).foregroundStyle(CommunityColor.ink)
                        RoleBadge(role: lead.role)
                        Spacer(minLength: 0)
                        if joined {
                            Label("Volunteering", systemImage: "checkmark").font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.nature)
                        }
                    }
                    LabeledMeter(label: "Volunteers", value: expedition.volunteersSignedUp + (joined ? 1 : 0),
                                 total: expedition.volunteersNeeded, unit: "signed up")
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

// One row of the group-survey meter list.
struct ProjectRow: View {
    let project: SurveyProject
    @Environment(CommunityStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: project.kind.symbol)
                    .font(.system(size: 14))
                    .foregroundStyle(CommunityColor.nature)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(CommunityColor.nature.opacity(0.12)))
                VStack(alignment: .leading, spacing: 1) {
                    Text(project.title).font(NewspaperFont.system(size: 16)).foregroundStyle(CommunityColor.ink)
                    Text("\(project.season) · \(project.contributors) trekkers").font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.inkSoft)
                }
                Spacer(minLength: 0)
                if store.joinedProjects.contains(project.id) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(CommunityColor.nature).accessibilityLabel("Joined")
                }
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(CommunityColor.muted)
            }
            LabeledMeter(label: "Records", value: project.records, total: project.goal, unit: "")
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

// "Wanted on this trail": what a researcher is asking for, and a toggle to add it to your next trek.
struct FieldRequestRow: View {
    let request: FieldRequest
    @Environment(CommunityStore.self) private var store

    var body: some View {
        let requester = CommunitySamples.trekker(request.requesterID)
        let pinned = store.pinnedRequests.contains(request.id)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: request.kind.symbol)
                    .font(.system(size: 15))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(request.kind == .rock || request.kind == .water ? Color(hex: 0x6B4A2A) : CommunityColor.nature))
                VStack(alignment: .leading, spacing: 3) {
                    Text(request.what)
                        .font(NewspaperFont.system(size: 16))
                        .foregroundStyle(CommunityColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(request.trek.name) · \(request.window)")
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(CommunityColor.inkSoft)
                    Text(request.why)
                        .font(NewspaperFont.system(size: 13))
                        .foregroundStyle(CommunityColor.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: 8) {
                Button { store.path.append(.trekker(requester.id)) } label: {
                    HStack(spacing: 6) {
                        TrekkerAvatar(trekker: requester, size: 22, showsBadge: false)
                        Text(requester.shortName).font(NewspaperFont.system(size: 12)).foregroundStyle(CommunityColor.ink)
                        RoleBadge(role: requester.role)
                    }
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
                Button { withAnimation(.spring(duration: 0.3)) { store.togglePin(request.id) } } label: {
                    Label(pinned ? "On your next trek" : "Add to next trek", systemImage: pinned ? "checkmark" : "plus")
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(pinned ? CommunityColor.nature : CommunityColor.action)
                        .padding(.horizontal, 10).frame(height: 30)
                        .background(Capsule().strokeBorder(pinned ? CommunityColor.nature : CommunityColor.action, lineWidth: 1))
                        .frame(minHeight: 44)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.selection, trigger: pinned)
            }
            if request.reports > 0 {
                Text("\(request.reports) reports so far")
                    .font(NewspaperFont.system(size: 11))
                    .foregroundStyle(CommunityColor.muted)
            }
        }
        .communityCard()
    }
}

// The field code: how to record nature without harming it.
struct FieldCodeCard: View {
    private let rules = [
        ("hand.raised.slash", "No chasing, baiting or touching. Photograph from where you stand."),
        ("lock.shield", "Exact spots of sensitive species (orchids, pangolins, rare frogs) stay hidden on public maps."),
        ("arrow.uturn.backward", "Stay on the trail. A find is never worth a new path through the plants."),
        ("star.slash", "No extra points for getting closer. Records count the same from any distance."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("THE FIELD CODE").wyldLabelStyle(CommunityColor.ink, size: 12)
                Spacer()
                VintageStamp(title: "Leave no trace", color: CommunityColor.nature, angle: -4).scaleEffect(0.65).frame(height: 30)
            }
            ForEach(rules, id: \.0) { symbol, text in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: symbol).font(.system(size: 14)).foregroundStyle(CommunityColor.nature).frame(width: 22)
                    Text(text)
                        .font(NewspaperFont.system(size: 14))
                        .foregroundStyle(CommunityColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PaperBackground(base: WyldPalette.parchment).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous)))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(CommunityColor.ink.opacity(0.3), lineWidth: 1))
    }
}
