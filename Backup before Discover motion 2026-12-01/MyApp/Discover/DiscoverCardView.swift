import SwiftUI

struct DiscoverCardView: View {
    let trek: Trek
    var onSchedule: () -> Void = {}
    @State private var isSaved = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                TrekPhotoCarousel(photo: trek.photo)

                LinearGradient(
                    colors: [.black.opacity(0.55), .clear, .clear, .black.opacity(0.5)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .allowsHitTesting(false)

                VStack {
                    HStack {
                        PhotoTagPill(text: trek.tag)
                        Spacer()
                        Button {
                            isSaved.toggle()
                        } label: {
                            GlassCircleButton(icon: isSaved ? .heartFill : .heart, tint: isSaved ? .red : .white)
                        }
                    }
                    Spacer()
                    VStack(alignment: .leading, spacing: 4) {
                        Text(trek.name)
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(Color.wyld.textOnPhoto)
                        Text(trek.location)
                            .font(.system(size: 14))
                            .foregroundStyle(Color.wyld.textOnPhotoSecondary)
                        HStack(spacing: 6) {
                            PhotoStatPill(text: trek.difficulty, tint: Color.wyld.difficulty(trek.difficulty))
                            PhotoStatPill(text: trek.distanceLabel)
                            PhotoStatPill(text: trek.durationLabel)
                            PhotoStatPill(text: trek.ratingLabel)
                        }
                        .padding(.top, 2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(16)
            }
            .frame(height: 380)
            .clipShape(RoundedRectangle(cornerRadius: 20))

            Button(action: onSchedule) {
                Text("SCHEDULE TREK")
                    .font(.system(size: 14, weight: .bold))
                    .tracking(0.5)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .background(Color.wyld.forest, in: RoundedRectangle(cornerRadius: 14))
            .padding(.top, 12)
        }
    }
}
