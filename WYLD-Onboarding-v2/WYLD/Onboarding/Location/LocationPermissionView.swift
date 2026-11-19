import SwiftUI
import CoreLocation
import UIKit

/// Share your location (setup step 2 of 2). Uses the native Core Location
/// prompt; Not Now never blocks finishing onboarding.
struct LocationPermissionView: View {
    let onBack: () -> Void
    let onFinish: () -> Void

    @State private var location = LocationManager()
    @State private var requested = false
    @Environment(UserPreferences.self) private var preferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            OnboardingHeader(step: 2, totalSteps: 2, onBack: onBack)
                .padding(.top, WYLD.Spacing.xs)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Share your location?")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(WYLD.Palette.forest)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    HeadingAccent(color: WYLD.Palette.forest)
                        .padding(.top, WYLD.Spacing.s)
                    Text("We use your location to find nearby trails, destinations and adventures tailored to where you are.")
                        .font(.body)
                        .foregroundStyle(WYLD.Palette.mutedGrey)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, WYLD.Spacing.s)

                    LocationMapIllustration(appeared: appeared, reduceMotion: reduceMotion)
                        .frame(maxWidth: .infinity)
                        .frame(height: 200)
                        .padding(.vertical, WYLD.Spacing.l)

                    VStack(alignment: .leading, spacing: WYLD.Spacing.m) {
                        LocationBenefitRow(symbol: "location.north.line",
                                           title: "Discover nearby places",
                                           detail: "Trails, viewpoints, waterfalls and more.")
                        LocationBenefitRow(symbol: "point.topleft.down.to.point.bottomright.curvepath",
                                           title: "Get better recommendations",
                                           detail: "Relevant adventures based on your location.")
                        LocationBenefitRow(symbol: "map",
                                           title: "Navigate with ease",
                                           detail: "Find, plan and explore with real-time location.")
                    }
                    .opacity(appeared ? 1 : 0)

                    statusMessage
                        .padding(.top, WYLD.Spacing.m)
                }
                .padding(.horizontal, WYLD.Spacing.margin)
                .padding(.top, WYLD.Spacing.l)
                .padding(.bottom, WYLD.Spacing.m)
            }
            .scrollIndicators(.hidden)
        }
        .background(alignment: .bottom) {
            ZStack(alignment: .bottom) {
                WYLD.Palette.cream
                MountainSilhouettes().frame(height: 120).opacity(0.5)
            }
            .ignoresSafeArea()
        }
        .safeAreaInset(edge: .bottom) { actions }
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .easeOut(duration: 0.6)) { appeared = true }
        }
        .onChange(of: location.status) { _, newStatus in
            // Continue automatically only after a real system decision that granted access.
            if requested, newStatus == .authorizedWhenInUse || newStatus == .authorizedAlways {
                finish(.whenInUse)
            }
        }
    }

    // MARK: Actions

    @ViewBuilder private var actions: some View {
        VStack(spacing: WYLD.Spacing.xs) {
            switch location.status {
            case .denied:
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .buttonStyle(WYLDPrimaryButtonStyle())
                Button("Continue without location") { finish(.denied) }
                    .font(.body.weight(.medium))
                    .foregroundStyle(WYLD.Palette.mutedGrey)
                    .frame(minHeight: 44)
            case .restricted:
                Button("Continue") { finish(.restricted) }
                    .buttonStyle(WYLDPrimaryButtonStyle())
            case .authorizedWhenInUse, .authorizedAlways:
                Button("Continue") { finish(.whenInUse) }
                    .buttonStyle(WYLDPrimaryButtonStyle())
            default: // .notDetermined
                Button("Allow Location") { requested = true; location.requestWhenInUse() }
                    .buttonStyle(WYLDPrimaryButtonStyle())
                Button("Not Now") { finish(.skipped) }
                    .font(.body.weight(.medium))
                    .foregroundStyle(WYLD.Palette.mutedGrey)
                    .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, WYLD.Spacing.margin)
        .padding(.top, WYLD.Spacing.s)
    }

    /// Saves the outcome, then completes onboarding.
    private func finish(_ access: LocationAccess) {
        preferences.locationAccess = access
        onFinish()
    }

    @ViewBuilder private var statusMessage: some View {
        switch location.status {
        case .denied:
            Label("Location is off for WYLD. To turn it on later, open Settings › WYLD › Location and choose While Using the App. You can keep exploring without it.",
                  systemImage: "location.slash")
                .font(.footnote)
                .foregroundStyle(WYLD.Palette.charcoal)
        case .restricted:
            Label("Location isn’t available on this device right now. You can still explore and pick places manually.",
                  systemImage: "exclamationmark.triangle")
                .font(.footnote)
                .foregroundStyle(WYLD.Palette.charcoal)
        default:
            EmptyView()
        }
    }
}

// MARK: - Components

struct LocationBenefitRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: WYLD.Spacing.m) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(WYLD.Palette.forest)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(WYLD.Palette.sage.opacity(0.25)))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(WYLD.Palette.charcoal)
                Text(detail).font(.subheadline).foregroundStyle(WYLD.Palette.mutedGrey)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Tilted sage terrain tile with contour lines, a white winding route and a
/// forest-green WYLD marker. Built natively so it can be swapped or animated.
struct LocationMapIllustration: View {
    let appeared: Bool
    let reduceMotion: Bool

    var body: some View {
        ZStack {
            // terrain tile
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0xC9D4AE), WYLD.Palette.sage],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                ForEach(0..<6, id: \.self) { i in
                    Ellipse()
                        .stroke(WYLD.Palette.forest.opacity(0.12), lineWidth: 1)
                        .frame(width: 60 + CGFloat(i) * 40, height: 36 + CGFloat(i) * 24)
                        .offset(x: -40, y: 10)
                }
                DrawnTrail(progress: 1)
                    .stroke(.white.opacity(0.9), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .padding(28)
            }
            .frame(width: 260, height: 150)
            .rotation3DEffect(.degrees(48), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            .shadow(color: WYLD.Palette.forest.opacity(0.18), radius: 16, y: 14)
            .offset(y: 24)

            // marker
            VStack(spacing: 0) {
                ZStack {
                    MapPinShape().fill(WYLD.Palette.forest)
                        .frame(width: 54, height: 66)
                    WYLDEmblem(ridgeColor: WYLD.Palette.cream, trailColor: WYLD.Palette.sage, lineWidth: 2)
                        .frame(width: 30)
                        .offset(y: -8)
                }
                Ellipse()
                    .stroke(WYLD.Palette.forest.opacity(0.5), lineWidth: 2)
                    .frame(width: 34, height: 12)
                    .offset(y: -4)
            }
            .offset(y: -18)
            .scaleEffect(appeared || reduceMotion ? 1 : 0.85)   // one-time scale-in, no pulsing
            .opacity(appeared ? 1 : 0)
            .animation(.spring(response: 0.5, dampingFraction: 1), value: appeared)
        }
        .accessibilityHidden(true)
    }
}

/// Classic map-pin teardrop.
struct MapPinShape: Shape {
    func path(in rect: CGRect) -> Path {
        let r = rect.width / 2
        let center = CGPoint(x: rect.midX, y: rect.minY + r)
        var p = Path()
        p.addArc(center: center, radius: r, startAngle: .degrees(150), endAngle: .degrees(30), clockwise: false)
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                       control: CGPoint(x: rect.midX + r * 0.45, y: rect.minY + r * 1.75))
        p.addQuadCurve(to: CGPoint(x: center.x + r * cos(.pi * 150 / 180), y: center.y + r * sin(.pi * 150 / 180)),
                       control: CGPoint(x: rect.midX - r * 0.45, y: rect.minY + r * 1.75))
        p.closeSubpath()
        return p
    }
}

/// Faint layered ridges and pines along the bottom edge.
struct MountainSilhouettes: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack(alignment: .bottom) {
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h))
                    p.addLine(to: CGPoint(x: 0, y: h * 0.55))
                    p.addLine(to: CGPoint(x: w * 0.25, y: h * 0.25))
                    p.addLine(to: CGPoint(x: w * 0.45, y: h * 0.5))
                    p.addLine(to: CGPoint(x: w * 0.7, y: h * 0.2))
                    p.addLine(to: CGPoint(x: w, y: h * 0.5))
                    p.addLine(to: CGPoint(x: w, y: h))
                    p.closeSubpath()
                }
                .fill(WYLD.Palette.sage.opacity(0.35))
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h))
                    for i in 0..<9 {
                        let x = CGFloat(i) * w / 8
                        p.addLine(to: CGPoint(x: x, y: h * 0.75))
                        p.addLine(to: CGPoint(x: x + w / 32, y: h * (i % 2 == 0 ? 0.5 : 0.6)))
                        p.addLine(to: CGPoint(x: x + w / 16, y: h * 0.75))
                    }
                    p.addLine(to: CGPoint(x: w, y: h))
                    p.closeSubpath()
                }
                .fill(WYLD.Palette.forest.opacity(0.25))
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

#Preview { LocationPermissionView(onBack: {}, onFinish: {}).environment(UserPreferences()) }

/// Gentle S-curve route used by the map illustration.
struct DrawnTrail: Shape {
    var progress: CGFloat
    var animatableData: CGFloat { get { progress } set { progress = newValue } }

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + 10, y: rect.maxY - 20))
        p.addCurve(to: CGPoint(x: rect.maxX - 20, y: rect.minY + 30),
                   control1: CGPoint(x: rect.midX - 40, y: rect.maxY - 10),
                   control2: CGPoint(x: rect.midX + 20, y: rect.minY))
        return p.trimmedPath(from: 0, to: progress)
    }
}
