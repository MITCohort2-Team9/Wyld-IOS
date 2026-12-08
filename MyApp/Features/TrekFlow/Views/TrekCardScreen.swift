import SwiftUI
import Photos

// The Adventure Card (RV/05): the earned ticket. Tap to flip; save it to Photos.
struct TrekCardScreen: View {
    let ticket: CompletedTrek
    let onBack: () -> Void
    let onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AppEnvironment.self) private var env
    @State private var turned = false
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

                FlipTicket(ticket: ticket, turned: turned, reduceMotion: reduceMotion)
                    .frame(width: 280, height: turned ? 622 : 560)
                    .rarityGlow(ticket.rarity)
                    .padding(.top, 20)
                    .onTapGesture {
                        guard ticket.hasBack else { return }
                        withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : .easeInOut(duration: 0.6)) { turned.toggle() }
                    }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint(ticket.hasBack ? "Flips the card" : "")
                if ticket.hasBack {
                    Text("Tap the card to flip it")
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(JourneyStyle.text.opacity(0.55))
                        .padding(.top, 14)
                }
                Spacer(minLength: 8)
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

    // The visible face as an image: the artwork for sample tickets, or the drawn
    // card / back for recorded ones (rendered at 3× for a crisp photo).
    private func renderedFace() -> UIImage? {
        let face: AnyView
        if let record = ticket.record {
            face = turned
                ? AnyView(RecordTicketBack(record: record).environment(env).frame(width: 280, height: 622))
                : AnyView(RecordTicketFront(record: record).frame(width: 280, height: 562))
        } else {
            face = turned && ticket.backImage != nil
                ? AnyView(SampleTicketBack(ticket: ticket).frame(width: 280, height: 622))
                : AnyView(SampleTicketFront(ticket: ticket).frame(width: 280, height: 562))
        }
        let renderer = ImageRenderer(content: face)
        renderer.scale = 3
        return renderer.uiImage
    }
}
