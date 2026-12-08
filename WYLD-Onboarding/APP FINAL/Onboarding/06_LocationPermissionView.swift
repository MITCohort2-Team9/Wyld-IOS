import SwiftUI

/// OB/05: explains location use before the system prompt (OB/05P) appears.
struct LocationPermissionView: View {
    @Environment(OnboardingModel.self) private var model
    @State private var requester = LocationPermissionRequester()
    @State private var isRequesting = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Concentric "radar" rings around the location arrow.
            ZStack {
                Circle().fill(WyldTheme.mint.opacity(0.5)).frame(width: 130, height: 130)
                Circle().fill(WyldTheme.mint).frame(width: 92, height: 92)
                Circle().fill(Color(red: 0.74, green: 0.84, blue: 0.77)).frame(width: 58, height: 58)
                Image(systemName: "location.fill")
                    .font(NewspaperFont.font(.title2))
                    .foregroundStyle(WyldTheme.forest)
            }
            .accessibilityHidden(true)
            .padding(.bottom, 28)

            Text("Allow your location")
                .font(WyldType.display(26, relativeTo: .title3))
            Text("Let us use your location to track your adventures and discover nearby places on the map.")
                .font(NewspaperFont.font(.footnote))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 8)
                .padding(.bottom, 24)

            Button("Continue") {
                isRequesting = true
                Task {
                    await requester.requestWhenInUse()
                    model.stage = .finished
                }
            }
            .buttonStyle(.wyld(.primary))
            .disabled(isRequesting)

            Button {
                model.stage = .finished
            } label: {
                Text("Not now")
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(.rect)
            }
            .font(NewspaperFont.font(.caption).weight(.bold))
            .tracking(1.2)
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
            .buttonStyle(.plain)
            .padding(.top, 4)

            Spacer()
        }
        .padding(.horizontal, WyldTheme.horizontalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topLeading) {
            WyldBackButton {
                model.stage = .interests
            }
            .padding(.leading, 8)
        }
        .background(alignment: .bottom) {
            MountainIllustration()
                .frame(height: 200)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

/// Layered mint mountains with a small flag on the front peak.
private struct MountainIllustration: View {
    private let frontPeaks: [CGPoint] = [
        .init(x: 0, y: 0.75), .init(x: 0.2, y: 0.45), .init(x: 0.35, y: 0.6),
        .init(x: 0.55, y: 0.1), .init(x: 0.75, y: 0.55), .init(x: 0.9, y: 0.4), .init(x: 1, y: 0.55),
    ]

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                MountainRange(peaks: [
                    .init(x: 0, y: 0.4), .init(x: 0.15, y: 0.2), .init(x: 0.4, y: 0.45),
                    .init(x: 0.7, y: 0.15), .init(x: 1, y: 0.35),
                ])
                .fill(WyldTheme.mint)

                MountainRange(peaks: frontPeaks)
                    .fill(Color(red: 0.70, green: 0.82, blue: 0.74))

                // Flag on the tallest front peak.
                Image(systemName: "flag.fill")
                    .font(NewspaperFont.font(.caption))
                    .foregroundStyle(WyldTheme.forest)
                    .position(
                        x: proxy.size.width * 0.55 + 6,
                        y: proxy.size.height * 0.1 - 8
                    )
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    OnboardingFlow(model: OnboardingModel(stage: .location))
}
