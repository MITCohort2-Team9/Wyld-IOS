import SwiftUI
import Photos

// The Adventure Card (RV/05): the earned ticket. Tap to flip; save it to Photos.
struct TrekCardScreen: View {
    let ticket: CompletedTrek
    let onBack: () -> Void
    let onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turned = false
    @State private var savedToast = false
    @State private var toastText = "Saved to Photos"

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: 0x141210).ignoresSafeArea()
            VStack(spacing: 0) {
                ZStack {
                    Text("Adventure Card").font(.system(size: 17, weight: .semibold)).foregroundStyle(JourneyStyle.text)
                    HStack {
                        Button(action: onBack) {
                            Image(systemName: "chevron.left").font(.system(size: 20, weight: .medium))
                                .foregroundStyle(JourneyStyle.text)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Back")
                        Spacer()
                        Button("Done", action: onDone)
                            .font(.system(size: 17, weight: .semibold))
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
                        guard ticket.backImage != nil else { return }
                        withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : .easeInOut(duration: 0.6)) { turned.toggle() }
                    }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint(ticket.backImage == nil ? "" : "Flips the card")
                if ticket.backImage != nil {
                    Text("Tap the card to flip it")
                        .font(.system(size: 12))
                        .foregroundStyle(JourneyStyle.text.opacity(0.55))
                        .padding(.top, 14)
                }
                Spacer(minLength: 8)
                JourneyCapsuleButton(title: "Save card to Photos", systemImage: "arrow.down.to.line", width: 353, height: 52,
                                     fill: JourneyStyle.laterite, font: .system(size: 17, weight: .semibold), action: save)
                    .padding(.bottom, 8)
            }

            if savedToast {
                Text(toastText)
                    .font(.system(size: 13, weight: .semibold))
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
        let name = turned ? (ticket.backImage ?? ticket.ticketImage) : ticket.ticketImage
        guard let image = UIImage(named: name) else { return }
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
}
