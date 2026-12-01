import SwiftUI

struct TrekDetailView: View {
    let trek: Trek
    @Environment(\.dismiss) private var dismiss
    @State private var isSaved = false
    @State private var showKnowBeforeYouGo = false

    private let forecast: [(day: String, icon: WYLDIcon, temp: Int)] = [
        ("Sat", .weatherCloud, 26),
        ("Sun", .weatherCloudRain, 27),
        ("Mon", .weatherCloud, 28),
        ("Tue", .weatherCloudRain, 27),
        ("Wed", .weatherSun, 26),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero
                content
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Color.wyld.background)
        .navigationBarHidden(true)
    }

    private var hero: some View {
        ZStack(alignment: .top) {
            TrekPhotoCarousel(photo: trek.photo)

            LinearGradient(
                colors: [.black.opacity(0.55), .clear, .clear, .black.opacity(0.6)],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            VStack {
                HStack {
                    Button { dismiss() } label: {
                        GlassCircleButton(icon: .back)
                    }
                    Spacer()
                    HStack(spacing: 10) {
                        GlassCircleButton(icon: .share)
                        Button { isSaved.toggle() } label: {
                            GlassCircleButton(icon: isSaved ? .heartFill : .heart, tint: isSaved ? .red : .white)
                        }
                    }
                }
                .padding(.top, 54)

                Spacer()

                VStack(alignment: .leading, spacing: 6) {
                    PhotoTagPill(text: trek.tag)
                    Text(trek.name)
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(Color.wyld.textOnPhoto)
                    HStack(spacing: 6) {
                        Text(trek.location)
                            .font(.system(size: 14))
                            .foregroundStyle(Color.wyld.textOnPhotoSecondary)
                        Text("·")
                            .foregroundStyle(Color.wyld.textOnPhotoSecondary)
                        Text(trek.ratingLabel)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.wyld.rating)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
        }
        .frame(height: 460)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Trek information")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.wyld.textSecondary)

            HStack {
                TrekStatBlock(value: trek.distanceLabel, label: "Distance")
                TrekStatBlock(value: trek.durationLabel, label: "Time")
                TrekStatBlock(value: trek.elevationLabel, label: "Elevation")
                TrekStatBlock(value: trek.difficulty, label: "Level", valueColor: Color.wyld.difficulty(trek.difficulty))
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Weather this week")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.wyld.textSecondary)

                HStack {
                    ForEach(forecast, id: \.day) { day in
                        VStack(spacing: 6) {
                            Text(day.day)
                                .font(.system(size: 12))
                                .foregroundStyle(Color.wyld.textSecondary)
                            Image(systemName: day.icon.sfSymbol)
                                .font(.system(size: 16))
                                .foregroundStyle(weatherTint(day.icon))
                            Text("\(day.temp)°")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.wyld.textPrimary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(Color.wyld.surfaceMuted, in: RoundedRectangle(cornerRadius: 14))

            Text("Trail elevation")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.wyld.textSecondary)
            ElevationProfileShape()
                .stroke(Color.wyld.forest, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                .frame(height: 70)

            knowBeforeYouGo

            Button {
                // Schedule trek action
            } label: {
                Text("SCHEDULE TREK")
                    .font(.system(size: 14, weight: .bold))
                    .tracking(0.5)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .background(Color.wyld.forest, in: RoundedRectangle(cornerRadius: 14))
            .padding(.top, 4)
        }
        .padding(16)
        .padding(.bottom, 24)
    }

    private var knowBeforeYouGo: some View {
        VStack(alignment: .leading, spacing: showKnowBeforeYouGo ? 8 : 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showKnowBeforeYouGo.toggle()
                }
            } label: {
                HStack {
                    Text("Know before you go")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.wyld.alertText)
                    Spacer()
                    Image(systemName: WYLDIcon.chevronDown.sfSymbol)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.wyld.alertText)
                        .rotationEffect(.degrees(showKnowBeforeYouGo ? 180 : 0))
                }
            }
            .buttonStyle(.plain)

            if showKnowBeforeYouGo {
                Text("Trail conditions and route data are placeholder for now — swap in real trail notes before release.")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.wyld.textTertiary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.wyld.alertBackground, in: RoundedRectangle(cornerRadius: 14))
    }

    private func weatherTint(_ icon: WYLDIcon) -> Color {
        switch icon {
        case .weatherSun: return Color.wyld.rating
        case .weatherCloudRain: return Color.wyld.weatherRain
        default: return Color.wyld.weatherCloudLight
        }
    }
}

/// Stylized elevation profile line — placeholder until real trail elevation data is wired in.
private struct ElevationProfileShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let points: [CGFloat] = [0.9, 0.7, 0.75, 0.4, 0.5, 0.15, 0.3, 0.05]
        let stepX = rect.width / CGFloat(points.count - 1)
        for (index, value) in points.enumerated() {
            let point = CGPoint(x: stepX * CGFloat(index), y: rect.height * value)
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        return path
    }
}

#Preview {
    NavigationStack {
        TrekDetailView(trek: Trek.all[0])
    }
}
