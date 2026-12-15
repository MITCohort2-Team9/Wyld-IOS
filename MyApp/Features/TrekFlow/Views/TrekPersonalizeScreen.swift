import SwiftUI

// Make it yours (between the review and the reveal): pick the photo printed on the Adventure
// Card and add a line of your own for its back. Both are optional; the ticket itself stays
// sealed until the stub is torn, so nothing here shows its rarity.
struct TrekPersonalizeScreen: View {
    let run: TrekRun
    let onBack: () -> Void
    let onContinue: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var env
    @FocusState private var captionFocused: Bool
    @State private var selectedID: String?
    @State private var caption = ""
    @State private var didLoad = false
    // Loaded once on appear (finds are read from disk).
    @State private var ownPhotos: [PhotoOption] = []
    @State private var trailPhotos: [PhotoOption] = []

    static let captionLimit = 40

    // One photo the explorer can put on the card.
    struct PhotoOption: Identifiable {
        let id: String
        let image: UIImage
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: 0x141210).ignoresSafeArea()
                .onTapGesture { captionFocused = false }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Make it yours")
                        .font(WyldType.display(28, relativeTo: .title))
                        .foregroundStyle(JourneyStyle.text)
                        .accessibilityAddTraits(.isHeader)
                    Text("Pick the photo printed on your Adventure Card and add a line of your own. Both are optional.")
                        .font(NewspaperFont.system(size: 14))
                        .foregroundStyle(JourneyStyle.text.opacity(0.65))
                        .padding(.top, 6)

                    if !ownPhotos.isEmpty {
                        sectionLabel("Your photos").padding(.top, 28)
                        photoGrid(ownPhotos)
                    }
                    sectionLabel(ownPhotos.isEmpty ? "Card photo" : "Trail photos").padding(.top, 24)
                    photoGrid(trailPhotos)

                    sectionLabel("Your line").padding(.top, 28)
                    captionField
                    Text("Printed on the back of your card.")
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(JourneyStyle.text.opacity(0.5))
                        .padding(.top, 6)
                }
                .padding(.horizontal, 20)
                .padding(.top, 64)
                .padding(.bottom, 120)
            }
            .scrollDismissesKeyboard(.interactively)

            topBar
        }
        .safeAreaInset(edge: .bottom) {
            JourneyCapsuleButton(title: "Reveal my card", width: 353, height: 54, fill: JourneyStyle.laterite,
                                 font: NewspaperFont.system(size: 17, weight: .semibold), action: save)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity)
                .background(Color(hex: 0x141210).opacity(0.95).ignoresSafeArea())
        }
        .onAppear(perform: load)
        .sensoryFeedback(.selection, trigger: selectedID)
    }

    // Back and Skip.
    private var topBar: some View {
        HStack {
            JourneyCircleButton(systemImage: "chevron.left", size: 40, fill: .white.opacity(0.16), label: "Back to review", action: onBack)
            Spacer()
            Button("Skip", action: onContinue)
                .font(NewspaperFont.system(size: 17))
                .foregroundStyle(JourneyStyle.text)
                .frame(minWidth: 44, minHeight: 44)
        }
        .padding(.horizontal, 16)
        .background(Color(hex: 0x141210).opacity(0.95).ignoresSafeArea(edges: .top))
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .bold))
            .tracking(1)
            .foregroundStyle(TrekColor.gold)
            .padding(.bottom, 10)
            .accessibilityAddTraits(.isHeader)
    }

    // Square thumbnails, three a row; the selected one gets a gold ring and a tick.
    private func photoGrid(_ options: [PhotoOption]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(options) { option in
                let selected = option.id == selectedID
                Button {
                    withAnimation(.spring(duration: 0.25, bounce: 0.2)) { selectedID = option.id }
                } label: {
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay { Image(uiImage: option.image).resizable().scaledToFill() }
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(TrekColor.gold, lineWidth: selected ? 3 : 0)
                        }
                        .overlay(alignment: .topTrailing) {
                            if selected {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 20, weight: .bold))
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(Color(hex: 0x141210), TrekColor.gold)
                                    .padding(6)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .scaleEffect(selected ? 0.96 : 1)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.id.hasPrefix("own-") ? "Your photo" : "Trail photo")
                .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
            }
        }
    }

    // One line of text, with a character count.
    private var captionField: some View {
        HStack(spacing: 8) {
            TextField("", text: $caption, prompt: Text("e.g. First monsoon trek with the crew").foregroundStyle(JourneyStyle.text.opacity(0.35)))
                .font(NewspaperFont.system(size: 16))
                .foregroundStyle(JourneyStyle.text)
                .focused($captionFocused)
                .submitLabel(.done)
                .onChange(of: caption) { _, new in
                    if new.count > Self.captionLimit { caption = String(new.prefix(Self.captionLimit)) }
                }
            Text("\(caption.count)/\(Self.captionLimit)")
                .font(NewspaperFont.system(size: 12).monospacedDigit())
                .foregroundStyle(JourneyStyle.text.opacity(0.45))
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 50)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Your line, \(caption.count) of \(Self.captionLimit) characters")
    }

    // MARK: Photos

    // Photos taken on this trek: the recorded finds, or the finds from the sample flow.
    private func loadOwnPhotos() -> [PhotoOption] {
        let images: [UIImage]
        if let record = run.record {
            images = record.findings.compactMap { env.store.photo(named: $0.photoFileName) }
        } else {
            images = appState.findings(of: run).map(\.image)
        }
        return images.enumerated().map { PhotoOption(id: "own-\($0.offset)", image: $0.element) }
    }

    // The trail's own photos; the first is the card's default.
    private func loadTrailPhotos() -> [PhotoOption] {
        run.pass.trek.photo.imageNames.compactMap { name in
            UIImage(named: name).map { PhotoOption(id: name, image: $0) }
        }
    }

    // Restores an earlier choice (after ‹ from the reveal), or selects the default photo.
    private func load() {
        guard !didLoad else { return }
        didLoad = true
        ownPhotos = loadOwnPhotos()
        trailPhotos = loadTrailPhotos()
        caption = run.earnedTicket?.caption ?? ""
        let all = ownPhotos + trailPhotos
        selectedID = run.coverChoiceID.flatMap { id in all.first { $0.id == id }?.id } ?? trailPhotos.first?.id
    }

    // Writes the choice onto the earned ticket (the default trail photo needs no override).
    private func save() {
        captionFocused = false
        let options = ownPhotos + trailPhotos
        let chosen = options.first { $0.id == selectedID }
        run.coverChoiceID = chosen?.id
        run.earnedTicket?.coverPhoto = chosen?.id == trailPhotos.first?.id ? nil : chosen?.image
        let line = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        run.earnedTicket?.caption = line.isEmpty ? nil : line
        onContinue()
    }
}
