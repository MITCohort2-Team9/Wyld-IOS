import SwiftUI
import Photos

// The Adventure Card (RV/05): the earned ticket. Tap to flip; save it to Photos.
struct TrekCardScreen: View {
    let ticket: CompletedTrek
    let onBack: () -> Void
    let onDone: () -> Void
    // Opens this trek's memory (Wrapped).
    let onMemory: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turned = false
    // 0 = front, 180 = back; drives the turn and the face swap together
    @State private var flipAngle: Double = 0
    @State private var savedToast = false
    @State private var toastText = "Saved to Photos"

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: 0x141210).ignoresSafeArea()
            VStack(spacing: 0) {
                ZStack {
                    Text("Adventure Card").font(NewspaperFont.system(size: 17, weight: .semibold)).foregroundStyle(JourneyStyle.text)
                    HStack {
                        Button(action: onBack) {
                            Image(systemName: "chevron.left").font(NewspaperFont.system(size: 20, weight: .medium))
                                .foregroundStyle(JourneyStyle.text)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Back")
                        Spacer()
                        Button("Done", action: onDone)
                            .font(NewspaperFont.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color(hex: 0xE58C54))
                            .frame(minHeight: 44)
                    }
                }
                .padding(.horizontal, 12)

                // The same ticket My Journey files for this trek
                TicketCanvas(scale: Self.cardWidth / CompletedTicketView.size.width) {
                    CompletedTicketView(ticket: ticket.journeyTicket(), flipAngle: flipAngle, rotates: !reduceMotion)
                }
                    .rotation3DEffect(.degrees(reduceMotion ? 0 : flipAngle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                    .rarityGlow(ticket.rarity)
                    .padding(.top, 20)
                    .onTapGesture { flip() }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint("Flips the card")
                    .accessibilityAction(named: "Flip card") { flip() }
                Text("Tap the card to flip it")
                    .font(NewspaperFont.system(size: 12))
                    .foregroundStyle(JourneyStyle.text.opacity(0.55))
                    .padding(.top, 14)
                Spacer(minLength: 8)
                Button(action: onMemory) {
                    Label("Watch your trek memory", systemImage: "play.circle.fill")
                        .font(NewspaperFont.system(size: 16, weight: .semibold))
                        .foregroundStyle(JourneyStyle.text)
                        .frame(width: 353, height: 52)
                        .overlay(Capsule().strokeBorder(JourneyStyle.text.opacity(0.35), lineWidth: 1))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.bottom, 10)
                JourneyCapsuleButton(title: "Save card to Photos", systemImage: "arrow.down.to.line", width: 353, height: 52,
                                     fill: JourneyStyle.laterite, font: NewspaperFont.system(size: 17, weight: .semibold), action: save)
                    .padding(.bottom, 8)
            }

            if savedToast {
                Text(toastText)
                    .font(NewspaperFont.system(size: 13, weight: .semibold))
                    .foregroundStyle(JourneyStyle.ink)
                    .padding(.horizontal, 20)
                    .frame(minWidth: 200, minHeight: 40)
                    .background(JourneyStyle.text, in: Capsule())
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 80)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .sensoryFeedback(.success, trigger: savedToast)
    }

    // Writes the visible face of the ticket to Photos (NSPhotoLibraryAddUsageDescription).
    // Asks for add-only access first, so the toast only says "Saved" when it really was.
    private func save() {
        guard let image = renderedFace() else { return }
        Task {
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            if status == .authorized || status == .limited {
                UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                toastText = "Saved to Photos"
            } else {
                toastText = "Allow Photos access in Settings to save"
            }
            withAnimation(.easeOut(duration: 0.25)) { savedToast = true }
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.easeIn(duration: 0.3)) { savedToast = false }
        }
    }

    private static let cardWidth: CGFloat = 280

    // Turns the card over; a tap mid-flip retargets from where it is
    private func flip() {
        turned.toggle()
        withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : .spring(response: 0.40, dampingFraction: 0.82)) {
            flipAngle = turned ? 180 : 0
        }
    }

    // The visible face as an image, drawn flat (not mirrored) at 3× for a crisp photo.
    private func renderedFace() -> UIImage? {
        let face = TicketCanvas(scale: Self.cardWidth / CompletedTicketView.size.width) {
            CompletedTicketView(ticket: ticket.journeyTicket(), flipAngle: turned ? 180 : 0, rotates: false)
        }
        let renderer = ImageRenderer(content: face)
        renderer.scale = 3
        return renderer.uiImage
    }
}
