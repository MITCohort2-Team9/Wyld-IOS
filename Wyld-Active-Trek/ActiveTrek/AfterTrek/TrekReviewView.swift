import SwiftUI

/// Dark after-trek palette shared by TN/01 and RV/01–04.
enum AfterTrekPalette {
    static let review = LinearGradient(
        stops: [.init(color: Color(hex: 0x2A221C), location: 0),
                .init(color: Color(hex: 0x1B1916), location: 0.6),
                .init(color: Color(hex: 0x141210), location: 1)],
        startPoint: .top, endPoint: .bottom)
    static let reveal = LinearGradient(colors: [Color(hex: 0x1E1915), Color(hex: 0x0C0A09)],
                                       startPoint: .top, endPoint: .bottom)
    static let accent = Color(hex: 0xA24A2E)
    static let gold = Color(hex: 0xD6A548)
    static let text = Color(hex: 0xF4EFE4)
    static let secondary = Color(hex: 0xF4EFE4, opacity: 0.62)
    static let field = Color.white.opacity(0.08)
}

/// Round 40-pt back/close control used on the dark after-trek screens.
struct AfterTrekCircleButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(NewspaperFont.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(.white.opacity(0.14), in: Circle())
        }
        .accessibilityLabel(label)
    }
}

/// TN/01 · "How was Visapur?" — rate the trek, confirm what you saw and leave
/// a note for the next explorer. Everything is optional.
struct TrekReviewView: View {
    let trail: Trail
    let session: TrekSession
    let onBack: (() -> Void)?
    let onContinue: (TrekReview?) -> Void

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var review: TrekReview
    @State private var addingOther = false
    @State private var otherText = ""
    @FocusState private var noteFocused: Bool

    init(trail: Trail, session: TrekSession, existing: TrekReview?, onBack: (() -> Void)?,
         onContinue: @escaping (TrekReview?) -> Void) {
        self.trail = trail
        self.session = session
        self.onBack = onBack
        self.onContinue = onContinue
        _review = State(initialValue: existing ?? TrekReview(
            sessionID: session.id, trailID: trail.id, rating: nil,
            // Finds from the explorer's own log start selected.
            confirmedFindingIDs: session.findingIDs, seenDiscoveryIDs: [], otherSightings: [],
            note: "", createdAt: .now))
    }

    private var ownFindings: [Finding] { session.findingIDs.compactMap(env.store.finding(id:)) }
    private var discoveries: [TrailDiscovery] { env.trails.discoveries(forTrail: trail.id) }

    var body: some View {
        ZStack(alignment: .bottom) {
            AfterTrekPalette.review.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    ratingChips.padding(.top, 20)
                    Text("What did you actually see?")
                        .font(NewspaperFont.system(size: 17, weight: .semibold))
                        .foregroundStyle(AfterTrekPalette.text)
                        .padding(.top, 30)
                    sightingsGrid.padding(.top, 12)
                    Text(preselectNote)
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(AfterTrekPalette.text.opacity(0.5))
                        .padding(.top, 14)
                    noteField.padding(.top, 8)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 120)
            }
            .scrollDismissesKeyboard(.interactively)

            Button {
                noteFocused = false
                var final = review
                final.note = final.note.trimmingCharacters(in: .whitespacesAndNewlines)
                final.createdAt = .now
                onContinue(final.isEmpty ? nil : final)
            } label: {
                Text("Continue")
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(AfterTrekPalette.accent, in: Capsule())
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
            .background(alignment: .bottom) {
                LinearGradient(colors: [Color(hex: 0x141210, opacity: 0), Color(hex: 0x141210)],
                               startPoint: .top, endPoint: .center)
                    .frame(height: 110)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
        }
        .preferredColorScheme(.dark)
        .alert("Something else", isPresented: $addingOther) {
            TextField("e.g. Malabar giant squirrel", text: $otherText)
            Button("Add") {
                let text = otherText.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty, !review.otherSightings.contains(text) { review.otherSightings.append(text) }
                otherText = ""
            }
            Button("Cancel", role: .cancel) { otherText = "" }
        } message: {
            Text("What else did you see on the trail?")
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                if let onBack {
                    AfterTrekCircleButton(systemImage: "chevron.left", label: "Back", action: onBack)
                }
                Text("How was \(trail.shortDestination)?")
                    .font(WyldFont.headline(30, relativeTo: .title))
                    .foregroundStyle(AfterTrekPalette.text)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Button("Skip") { onContinue(nil) }
                    .font(NewspaperFont.system(size: 16, weight: .medium))
                    .foregroundStyle(AfterTrekPalette.secondary)
            }
            .padding(.top, 8)
            Text("Takes 20 seconds. Helps the next person decide.")
                .font(NewspaperFont.system(size: 14))
                .foregroundStyle(AfterTrekPalette.secondary)
        }
    }

    // MARK: Rating

    private var ratingChips: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { chips }
            ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 6) { chips } }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Rating")
    }

    private var chips: some View {
        ForEach(TrekReview.Rating.allCases) { rating in
            let selected = review.rating == rating
            Button {
                withAnimation(.snappy(duration: 0.2)) { review.rating = selected ? nil : rating }
            } label: {
                Text(rating.title)
                    .font(NewspaperFont.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .frame(minWidth: 66, minHeight: 44)
                    .background(selected ? AfterTrekPalette.accent : AfterTrekPalette.field, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .sensoryFeedback(.selection, trigger: selected)
        }
    }

    // MARK: Sightings

    private var preselectNote: String {
        let count = ownFindings.count
        guard count > 0 else { return "Tap anything you saw. Unverified finds stay “Reported”." }
        return "\(count) \(count == 1 ? "find" : "finds") from your log \(count == 1 ? "is" : "are") pre-selected. Unverified finds stay “Reported”."
    }

    private var sightingsGrid: some View {
        let columns = typeSize.isAccessibilitySize
            ? [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
            : Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)
        return LazyVGrid(columns: columns, spacing: 10) {
            ForEach(ownFindings) { finding in
                SightingTile(title: finding.type ?? (finding.note.isEmpty ? "Your find" : finding.note),
                             image: env.store.photo(named: finding.photoFileName).map(Image.init(uiImage:)),
                             isSelected: review.confirmedFindingIDs.contains(finding.id)) {
                    toggle(&review.confirmedFindingIDs, finding.id)
                }
            }
            ForEach(discoveries) { discovery in
                SightingTile(title: discovery.title, image: Image(discovery.imageName),
                             isSelected: review.seenDiscoveryIDs.contains(discovery.id)) {
                    toggle(&review.seenDiscoveryIDs, discovery.id)
                }
            }
            ForEach(review.otherSightings, id: \.self) { text in
                SightingTile(title: text, image: nil, isSelected: true) {
                    review.otherSightings.removeAll { $0 == text }
                }
            }
            Button { addingOther = true } label: {
                RoundedRectangle(cornerRadius: 14)
                    .fill(AfterTrekPalette.field)
                    .frame(height: 120)
                    .overlay(alignment: .bottomLeading) {
                        Text("+ Something else")
                            .font(NewspaperFont.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(10)
                    }
            }
            .buttonStyle(.plain)
        }
    }

    private func toggle<T: Equatable>(_ list: inout [T], _ value: T) {
        withAnimation(.snappy(duration: 0.2)) {
            if let i = list.firstIndex(of: value) { list.remove(at: i) } else { list.append(value) }
        }
    }

    // MARK: Note

    private var noteField: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Tell the next explorer (optional)")
                .font(NewspaperFont.system(size: 12))
                .foregroundStyle(AfterTrekPalette.text.opacity(0.5))
            TextField("", text: $review.note,
                      prompt: Text("Steps by the gate are slippery after rain…")
                        .foregroundStyle(AfterTrekPalette.text.opacity(0.3)),
                      axis: .vertical)
                .lineLimit(2...5)
                .font(NewspaperFont.system(size: 15))
                .foregroundStyle(AfterTrekPalette.text)
                .focused($noteFocused)
                .accessibilityLabel("Tell the next explorer")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AfterTrekPalette.field, in: RoundedRectangle(cornerRadius: 14))
        .onTapGesture { noteFocused = true }
    }
}

private struct SightingTile: View {
    let title: String
    let image: Image?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            RoundedRectangle(cornerRadius: 14)
                .fill(AfterTrekPalette.field)
                .frame(height: 120)
                .overlay {
                    if let image {
                        image.resizable().scaledToFill()
                    } else {
                        Image(systemName: "binoculars.fill")
                            .font(NewspaperFont.system(size: 22))
                            .foregroundStyle(.white.opacity(0.35))
                    }
                }
                .overlay(alignment: .bottomLeading) {
                    LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .center, endPoint: .bottom)
                        .overlay(alignment: .bottomLeading) {
                            Text(title)
                                .font(NewspaperFont.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                                .padding(10)
                        }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(isSelected ? AfterTrekPalette.gold : .clear, lineWidth: 3)
                }
                .overlay(alignment: .topTrailing) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(NewspaperFont.system(size: 18))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(Color(hex: 0x1B1916), AfterTrekPalette.gold)
                            .padding(7)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
