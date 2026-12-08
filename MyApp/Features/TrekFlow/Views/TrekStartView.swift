import SwiftUI
import CoreLocation

// The trail card before starting (A/01), with the location permission sheet first.
struct TrekStartView: View {
    let run: TrekRun
    let location: LocationPermission
    let onClose: () -> Void
    let onStart: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsPermission = true
    @State private var showsDetails = false

    private var sheetSpring: Animation { reduceMotion ? .easeOut(duration: 0.25) : .spring(duration: 0.4, bounce: 0.1) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            JourneyMapBackground(image: "Journey/map-directions-visapur")

            JourneyCircleButton(systemImage: "chevron.left", size: 44, fill: .white.opacity(0.72),
                                tint: JourneyStyle.mapText, label: "Close", action: onClose)
                .padding(.leading, 16)
                .padding(.top, JourneyStyle.y(58))
            MapControlsColumn()
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 16)
                .padding(.top, JourneyStyle.y(120))

            if showsPermission {
                // Dims the map but lets ‹ through (it closes the flow from the permission sheet too).
                Color.black.opacity(0.22).ignoresSafeArea().allowsHitTesting(false).transition(.opacity)
                VStack { Spacer(); permissionSheet }
                    .transition(.move(edge: .bottom))
            } else {
                VStack { Spacer(); trailCard }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { if location.status != .notDetermined { showsPermission = false } }
    }

    // Explains why location is needed, then asks.
    private var permissionSheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color.black.opacity(0.18)).frame(width: 36, height: 5)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            Image(systemName: "location")
                .font(NewspaperFont.system(size: 22, weight: .medium))
                .foregroundStyle(Color(hex: 0x3E6E96))
                .frame(width: 56, height: 56)
                .background(Color(hex: 0xDCE8F2), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .frame(maxWidth: .infinity)
                .padding(.top, 18)
                .accessibilityHidden(true)
            Text("Track this trek with your location")
                .font(WyldType.display(26, relativeTo: .title2))
                .foregroundStyle(JourneyStyle.mapText)
                .padding(.top, 18)
            Text("We use GPS to draw your path, unlock checkpoints when you reach them and estimate your return time. Location is used only while a trek is active, and you can stop at any time.")
                .font(NewspaperFont.system(size: 17))
                .foregroundStyle(JourneyStyle.mapBody)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            VStack(alignment: .leading, spacing: 10) {
                tick("Works offline with the downloaded map")
                tick("Group members see you only if you share")
                tick("Location stops when the trek ends")
            }
            .padding(.top, 16)
            JourneyCapsuleButton(title: "Continue", systemImage: "figure.walk", height: 56,
                                 fill: TrekColor.laterite, font: NewspaperFont.system(size: 17, weight: .semibold)) {
                location.request { withAnimation(sheetSpring) { showsPermission = false } }
            }
            .padding(.top, 20)
            Button("Not now") { withAnimation(sheetSpring) { showsPermission = false } }
                .font(NewspaperFont.system(size: 17, weight: .semibold))
                .foregroundStyle(TrekColor.laterite)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.top, 8)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 4)
        .background(
            JourneyStyle.sheet
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    // A line with a tick.
    private func tick(_ text: String) -> some View {
        Label {
            Text(text).font(NewspaperFont.system(size: 15)).foregroundStyle(JourneyStyle.mapText)
        } icon: {
            Image(systemName: "checkmark").font(NewspaperFont.system(size: 11, weight: .semibold)).foregroundStyle(JourneyStyle.mapBody)
        }
    }

    // 02 · 361×148 r24 at (16, 670).
    private var trailCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(run.pass.trek.name) Trail")
                        .font(NewspaperFont.system(size: 20, weight: .bold))
                        .foregroundStyle(JourneyStyle.mapText)
                    HStack(spacing: 6) {
                        Circle().fill(JourneyStyle.mapText).frame(width: 9, height: 9)
                        Text("\(run.pass.trek.difficulty) · \(run.pass.trek.distanceLabel) · \(run.pass.trek.durationLabel)")
                            .font(NewspaperFont.system(size: 15))
                            .foregroundStyle(JourneyStyle.mapBody)
                    }
                }
                Spacer()
                Label("Offline ready", systemImage: "checkmark")
                    .font(NewspaperFont.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(hex: 0x2E7A39))
                    .padding(.horizontal, 10).frame(height: 26)
                    .background(Color(hex: 0xDCEEDB), in: Capsule())
            }
            if showsDetails {
                Text("Route: \(run.pass.route) · Meet: \(run.pass.meetPoint) · Last light 18:04 (sample)")
                    .font(NewspaperFont.system(size: 13))
                    .foregroundStyle(JourneyStyle.mapBody)
                    .padding(.top, 8)
                    .transition(.opacity)
            }
            HStack(spacing: 12) {
                JourneyCapsuleButton(title: "Start Trek", systemImage: "figure.walk", width: 198, height: 46,
                                     fill: TrekColor.laterite, font: NewspaperFont.system(size: 17, weight: .semibold), action: onStart)
                Spacer()
                Button {
                    withAnimation(.snappy) { showsDetails.toggle() }
                } label: {
                    Image(systemName: "chevron.up")
                        .font(NewspaperFont.system(size: 15, weight: .semibold))
                        .foregroundStyle(JourneyStyle.mapText)
                        .rotationEffect(.degrees(showsDetails ? 180 : 0))
                        .frame(width: 46, height: 46)
                        .background(Color.black.opacity(0.06), in: Circle())
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel(showsDetails ? "Hide trail details" : "Show trail details")
            }
            .padding(.top, 14)
        }
        .padding(18)
        .frame(width: 361)
        .frame(minHeight: 148)
        .background(JourneyStyle.sheet, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .frame(maxWidth: .infinity)
        .padding(.bottom, 4)
    }
}
