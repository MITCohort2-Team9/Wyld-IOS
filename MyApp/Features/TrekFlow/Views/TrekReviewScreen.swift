import SwiftUI
import Photos

// Review after a trek (TN/01): rating, finds to keep and a note.
struct TrekReviewScreen: View {
    let run: TrekRun
    let onContinue: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var env
    @State private var askSkip = false
    @State private var camera: TrekCameraRequest?
    // Recorded trek: "+ Something else" opens the Active Trek camera on the ended session.
    @State private var capturingFind = false
    @State private var location = LocationPermission()

    private let ratings = ["Rough", "Okay", "Good", "Great", "Wow"]
    private let finds: [(image: String, label: String)] = [
        ("review-find-karvi", "Karvi"),
        ("review-find-whistling-thrush", "Whistling thrush"),
        ("review-find-blue-mormon", "Blue Mormon"),
        ("review-find-seasonal-falls", "Seasonal falls"),
    ]
    private let columns = Array(repeating: GridItem(.fixed(111), spacing: 10), count: 3)

    var body: some View {
        @Bindable var run = run
        ZStack(alignment: .top) {
            JourneyStyle.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .top, spacing: 12) {
                        JourneyCircleButton(systemImage: "chevron.left", size: 40, fill: .white.opacity(0.16),
                                            label: "Back") { askSkip = true }
                        Text("How was \(run.pass.trek.name.components(separatedBy: " ").first ?? run.pass.trek.name)?")
                            .font(WyldType.display(30, relativeTo: .title))
                            .foregroundStyle(JourneyStyle.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .padding(.top, 4)
                    }
                    .padding(.leading, 16)
                    Text("Takes 20 seconds. Helps the next person decide.")
                        .font(NewspaperFont.system(size: 14))
                        .foregroundStyle(JourneyStyle.text.opacity(0.65))
                        .padding(.leading, 20)
                        .padding(.top, 4)

                    HStack(spacing: 6) {
                        ForEach(ratings, id: \.self) { rating in
                            Button { withAnimation(.easeOut(duration: 0.2)) { run.rating = rating } } label: {
                                Text(rating)
                                    .font(NewspaperFont.system(size: 14, weight: .medium))
                                    .foregroundStyle(JourneyStyle.text)
                                    .frame(width: 66, height: 40)
                                    .background(run.rating == rating ? JourneyStyle.laterite : .white.opacity(0.08), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(run.rating == rating ? .isSelected : [])
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)

                    Text("What did you actually see?")
                        .font(NewspaperFont.system(size: 17, weight: .semibold))
                        .foregroundStyle(JourneyStyle.text)
                        .padding(.leading, 20)
                        .padding(.top, 28)

                    LazyVGrid(columns: columns, spacing: 10) {
                        if let record = run.record {
                            // The explorer's own finds from this trek.
                            ForEach(record.findings) { finding in
                                tile(id: finding.id.uuidString, label: TrekRecord.label(of: finding)) {
                                    if let photo = env.store.photo(named: finding.photoFileName) {
                                        Image(uiImage: photo).resizable().scaledToFill()
                                    } else {
                                        WyldPalette.forestBrown
                                    }
                                }
                            }
                        } else {
                            ForEach(finds, id: \.image) { find in
                                tile(id: find.image, label: find.label) {
                                    Image("Journey/\(find.image)").resizable().scaledToFill()
                                }
                            }
                        }
                        ForEach(appState.findings(of: run)) { finding in
                            tile(id: finding.id.uuidString, label: finding.kind) {
                                Image(uiImage: finding.image).resizable().scaledToFill()
                            }
                        }
                        Button {
                            if run.record != nil { capturingFind = true } else { camera = TrekCameraRequest(quest: nil) }
                        } label: {
                            Text("+ Something else")
                                .font(NewspaperFont.system(size: 11, weight: .semibold))
                                .foregroundStyle(JourneyStyle.text)
                                .frame(width: 111, height: 120, alignment: .bottomLeading)
                                .padding(.leading, 8).padding(.bottom, 8)
                                .frame(width: 111, height: 120)
                                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 14)

                    Text(run.record?.findings.isEmpty == true
                         ? "You didn’t log any finds on this trek. Add one you remember with “+ Something else”."
                         : "\(run.selectedFinds.count) finds from your log are pre-selected. Unverified finds stay “Reported”.")
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(JourneyStyle.text.opacity(0.6))
                        .padding(.horizontal, 20)
                        .padding(.top, 14)

                    TextField("", text: $run.reviewNote,
                              prompt: Text("Tell the next explorer (optional)").foregroundStyle(JourneyStyle.text.opacity(0.5)),
                              axis: .vertical)
                        .lineLimit(2...3)
                        .font(NewspaperFont.system(size: 15))
                        .foregroundStyle(JourneyStyle.text)
                        .padding(14)
                        .frame(width: 353, alignment: .topLeading)
                        .frame(minHeight: 72, alignment: .topLeading)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 10)
                }
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                JourneyCapsuleButton(title: "Continue", width: 353, height: 54, fill: JourneyStyle.laterite,
                                     font: NewspaperFont.system(size: 17, weight: .semibold)) {
                    saveReview()
                    onContinue()
                }
                    .padding(.vertical, 8)
            }
        }
        .alert("Skip the review?", isPresented: $askSkip) {
            Button("Skip") { onContinue() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your trek stays saved.")
        }
        .fullScreenCover(item: $camera) { request in
            TrekCaptureView(request: request, run: run, location: location) { finding in
                appState.findings.append(finding)
                run.findingIDs.append(finding.id)
                run.selectedFinds.insert(finding.id.uuidString)
                camera = nil
            }
        }
        .fullScreenCover(isPresented: $capturingFind, onDismiss: refreshRecord) {
            if let record = run.record {
                FindingCaptureFlow(vm: env.controller(for: record.trail), quest: nil)
            }
        }
        .onAppear {
            if let record = run.record {
                // Real finds replace the sample selection; all pre-selected.
                if !run.reviewSeeded {
                    run.selectedFinds = Set(record.findings.map(\.id.uuidString))
                    run.reviewSeeded = true
                }
            }
            for finding in appState.findings(of: run) { run.selectedFinds.insert(finding.id.uuidString) }
        }
    }

    // A find tile that can be selected.
    private func tile<Content: View>(id: String, label: String, @ViewBuilder image: () -> Content) -> some View {
        let selected = run.selectedFinds.contains(id)
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                if selected { run.selectedFinds.remove(id) } else { run.selectedFinds.insert(id) }
            }
        } label: {
            Color.clear
                .frame(width: 111, height: 120)
                .overlay { image() }
                .overlay(alignment: .bottomLeading) {
                    LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .center, endPoint: .bottom)
                        .overlay(alignment: .bottomLeading) {
                            Text(label).font(NewspaperFont.system(size: 11, weight: .semibold)).foregroundStyle(.white).padding(8)
                        }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color(hex: 0xE3B45A), lineWidth: 2).opacity(selected ? 1 : 0))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // A find added from the review joins the session: rebuild the record and ticket.
    private func refreshRecord() {
        guard let record = run.record else { return }
        let before = Set(record.findings.map(\.id))
        let updated = TrekRecord.make(session: record.session, trail: record.trail, env: env, crew: record.crew)
        for finding in updated.findings where !before.contains(finding.id) {
            run.selectedFinds.insert(finding.id.uuidString)
        }
        run.record = updated
        run.earnedTicket = run.makeTicket(findings: [])
    }

    // Saves "Tell the next explorer" with the trek and queues it for upload.
    private func saveReview() {
        guard let record = run.record else { return }
        let review = TrekReview(
            sessionID: record.session.id, trailID: record.trail.id,
            rating: TrekReview.Rating(rawValue: run.rating.lowercased()),
            confirmedFindingIDs: record.findings.map(\.id).filter { run.selectedFinds.contains($0.uuidString) },
            seenDiscoveryIDs: [], otherSightings: [],
            note: run.reviewNote, createdAt: .now)
        guard !review.isEmpty else { return }
        env.store.save(review)
        env.sync.enqueue(.review(session: record.session.id))
    }
}
