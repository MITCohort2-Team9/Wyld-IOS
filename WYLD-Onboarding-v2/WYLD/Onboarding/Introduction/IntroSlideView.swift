import SwiftUI

/// A single full-screen story slide: photograph, readability gradient,
/// optional preview overlay, heading and supporting copy in the lower part.
struct IntroSlideView: View {
    let slide: IntroSlide
    var onGetStarted: () -> Void = {}

    var body: some View {
        ZStack {
            FullBleedImage(name: slide.imageName)
            LinearGradient(stops: [.init(color: .black.opacity(0.40), location: 0),
                                   .init(color: .black.opacity(0.05), location: 0.30),
                                   .init(color: .black.opacity(0.25), location: 0.60),
                                   .init(color: .black.opacity(0.85), location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            if slide.isClosing { closing }
            else if slide.showsLogo { opening }
            else { story }
        }
    }

    // Slides 2–5: preview overlay, then heading + copy at the bottom-left.
    private var story: some View {
        VStack(alignment: .leading, spacing: WYLD.Spacing.s) {
            Spacer(minLength: 120)
            IntroOverlayView(overlay: slide.overlay)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: WYLD.Spacing.l)
            Text(slide.heading)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(slide.body)
                .font(.body)
                .foregroundStyle(.white.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, WYLD.Spacing.margin)
        .padding(.bottom, WYLD.Spacing.xl + WYLD.Spacing.m)
    }

    // Slide 1: logo + heading, centred, with supporting copy.
    private var opening: some View {
        VStack(spacing: WYLD.Spacing.l) {
            Spacer()
            WYLDStackedLogo(color: WYLD.Palette.cream, emblemWidth: 110)
            VStack(spacing: WYLD.Spacing.s) {
                Text(slide.heading)
                    .font(.title.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Text(slide.body)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.85))
            }
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            Spacer()
            Spacer()
        }
        .padding(.horizontal, WYLD.Spacing.margin)
    }

    // Slide 6: prominent logo, heading and Get Started.
    private var closing: some View {
        VStack(spacing: WYLD.Spacing.l) {
            Spacer()
            WYLDStackedLogo(color: WYLD.Palette.cream, emblemWidth: 120)
            Spacer()
            Text(slide.heading)
                .font(.title.weight(.bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Button("Get Started", action: onGetStarted)
                .buttonStyle(WYLDPrimaryButtonStyle(fill: WYLD.Palette.sunset))
        }
        .padding(.horizontal, WYLD.Spacing.margin)
        .padding(.bottom, WYLD.Spacing.m)
    }
}

/// Small floating previews that show what each part of WYLD does.
/// Thumbnails use the assets `intro_preview_devkund` and `intro_preview_find`.
struct IntroOverlayView: View {
    let overlay: IntroSlide.Overlay

    var body: some View {
        switch overlay {
        case .none:
            EmptyView()
        case .destinationPreview:
            HStack(spacing: WYLD.Spacing.s) {
                AssetImage(name: "intro_preview_devkund", fallbackSymbol: "drop.fill")
                    .scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Devkund Waterfall").font(.headline).foregroundStyle(WYLD.Palette.charcoal)
                    Text("Bhira · 6.8 km · Moderate").font(.subheadline).foregroundStyle(WYLD.Palette.mutedGrey)
                    Label("Blue Mormon seen this week", systemImage: "binoculars")
                        .font(.caption.weight(.medium)).foregroundStyle(WYLD.Palette.forest)
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .frame(maxWidth: 300)
            .background(WYLD.Palette.cream.opacity(0.95), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
            .accessibilityElement(children: .combine)

        case .journeyStatus:
            HStack(spacing: WYLD.Spacing.xs) {
                StatusChip(label: "Scheduled", dot: WYLD.Palette.mountainBlue)
                StatusChip(label: "Completed", dot: WYLD.Palette.sage)
                StatusChip(label: "Saved", dot: WYLD.Palette.sunset)
            }

        case .communityFind:
            VStack(alignment: .leading, spacing: WYLD.Spacing.xs) {
                HStack(spacing: 10) {
                    Circle().fill(WYLD.Palette.mountainBlue).frame(width: 32, height: 32)
                        .overlay(Text("A").font(.footnote.weight(.semibold)).foregroundStyle(.white))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Aarav found a Blue Mormon").font(.subheadline.weight(.semibold))
                            .foregroundStyle(WYLD.Palette.charcoal)
                        Text("Kaas Plateau · 2 h ago").font(.caption).foregroundStyle(WYLD.Palette.mutedGrey)
                    }
                }
                AssetImage(name: "intro_preview_find", fallbackSymbol: "leaf.fill")
                    .scaledToFill()
                    .frame(height: 56)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .padding(12)
            .frame(maxWidth: 300)
            .background(WYLD.Palette.cream.opacity(0.95), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
            .accessibilityElement(children: .combine)

        case .conditions:
            // Illustrative values for the story, not live data.
            HStack(spacing: WYLD.Spacing.xs) {
                ConditionTile(value: "28°", label: "Weather", symbol: "cloud.sun")
                ConditionTile(value: "1,120 m", label: "Elevation", symbol: "mountain.2")
                ConditionTile(value: "Monsoon", label: "Season", symbol: "cloud.rain")
                ConditionTile(value: "6:52 pm", label: "Sunset", symbol: "sunset")
            }
        }
    }
}

private struct StatusChip: View {
    let label: String
    let dot: Color
    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(dot).frame(width: 8, height: 8)
            Text(label).font(.footnote.weight(.semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.black.opacity(0.35), in: Capsule())
        .background(.ultraThinMaterial, in: Capsule())
    }
}

private struct ConditionTile: View {
    let value: String
    let label: String
    let symbol: String
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(.footnote)
            Text(value).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
            Text(label).font(.caption2).opacity(0.75)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview { IntroSlideView(slide: IntroSlide.slides[1]) }
