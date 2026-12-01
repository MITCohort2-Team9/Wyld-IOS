import SwiftUI
import CoreLocation

/// How the trek flow was left. PassDetailView dismisses the cover first, then acts on this.
enum TrekFlowExit {
    case leave          // ‹ on the active trek: tracking keeps running (state stays in AppState)
    case cancel         // ‹ on permission / trail card before starting
    case file           // FILE TO MY JOURNEY
    case planNext       // Plan your next trek →
    case partial        // End as partial
}

/// Routes inside the trek part of the flow (before the review).
enum TrekFlowRoute: Hashable {
    case active
    case allQuests
}

/// The whole trek flow (TREKFLOW_HANDOFF §A): one fullScreenCover, one NavigationStack.
/// From the review on, the stack is replaced by a new root, so Back can never return into
/// a finished trek.
struct TrekFlowView: View {
    let run: TrekRun
    let onExit: (TrekFlowExit) -> Void

    @State private var location = LocationPermission()
    @State private var path: [TrekFlowRoute]

    init(run: TrekRun, onExit: @escaping (TrekFlowExit) -> Void) {
        self.run = run
        self.onExit = onExit
        _path = State(initialValue: run.hasStarted ? [.active] : [])
    }

    var body: some View {
        ZStack {
            switch run.stage {
            case .trek:
                NavigationStack(path: $path) {
                    TrekStartView(run: run, location: location, onClose: { onExit(.cancel) }) {
                        run.hasStarted = true
                        path = [.active]
                    }
                    .navigationDestination(for: TrekFlowRoute.self) { route in
                        switch route {
                        case .active:
                            TrekActiveView(run: run, location: location, path: $path, onExit: onExit)
                        case .allQuests:
                            TrekQuestListView()
                        }
                    }
                }
                .transition(.opacity)
            case .review, .reveal, .card, .wrapped:
                TrekAfterFlow(run: run, onExit: onExit)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: run.stage)
    }
}

/// Wraps the When-In-Use location request (Info.plist: NSLocationWhenInUseUsageDescription)
/// and the last known position for findings.
@Observable
final class LocationPermission: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private(set) var status: CLAuthorizationStatus
    private(set) var lastLocation: CLLocation?
    private var onDecided: (() -> Void)?

    override init() {
        status = manager.authorizationStatus
        super.init()
        manager.delegate = self
    }

    var isAuthorized: Bool { status == .authorizedWhenInUse || status == .authorizedAlways }

    /// Shows the system prompt if needed; `then` runs once the person has answered (or straight away).
    func request(then: @escaping () -> Void) {
        guard status == .notDetermined else { then(); return }
        onDecided = then
        manager.requestWhenInUseAuthorization()
    }

    func refreshLocation() {
        if isAuthorized { manager.requestLocation() }
    }

    /// "18.7299° N, 73.4846° E · ±8 m" — real position when available, otherwise the Figma sample.
    var coordinateText: String {
        guard let loc = lastLocation else { return "18.7299° N, 73.4846° E · ±8 m (sample)" }
        let c = loc.coordinate
        return String(format: "%.4f° %@, %.4f° %@ · ±%.0f m",
                      abs(c.latitude), c.latitude >= 0 ? "N" : "S",
                      abs(c.longitude), c.longitude >= 0 ? "E" : "W", loc.horizontalAccuracy)
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let newStatus = manager.authorizationStatus
        Task { @MainActor in
            self.status = newStatus
            if newStatus != .notDetermined, let done = self.onDecided {
                self.onDecided = nil
                done()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        Task { @MainActor in self.lastLocation = last }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

// MARK: - 01 Permission → 02 Trail card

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

    private var permissionSheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color.black.opacity(0.18)).frame(width: 36, height: 5)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            Image(systemName: "location")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Color(hex: 0x3E6E96))
                .frame(width: 56, height: 56)
                .background(Color(hex: 0xDCE8F2), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .frame(maxWidth: .infinity)
                .padding(.top, 18)
                .accessibilityHidden(true)
            Text("Track this trek with your location")
                .font(.anek(24))
                .foregroundStyle(JourneyStyle.mapText)
                .padding(.top, 18)
            Text("We use GPS to draw your path, unlock checkpoints when you reach them and estimate your return time. Location is used only while a trek is active, and you can stop at any time.")
                .font(.system(size: 17))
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
                                 fill: TrekColor.laterite, font: .system(size: 17, weight: .semibold)) {
                location.request { withAnimation(sheetSpring) { showsPermission = false } }
            }
            .padding(.top, 20)
            Button("Not now") { withAnimation(sheetSpring) { showsPermission = false } }
                .font(.system(size: 17, weight: .semibold))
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

    private func tick(_ text: String) -> some View {
        Label {
            Text(text).font(.system(size: 15)).foregroundStyle(JourneyStyle.mapText)
        } icon: {
            Image(systemName: "checkmark").font(.system(size: 11, weight: .semibold)).foregroundStyle(JourneyStyle.mapBody)
        }
    }

    /// 02 · 361×148 r24 at (16, 670).
    private var trailCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(run.pass.trek.name) Trail")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(JourneyStyle.mapText)
                    HStack(spacing: 6) {
                        Circle().fill(JourneyStyle.mapText).frame(width: 9, height: 9)
                        Text("\(run.pass.trek.difficulty) · \(run.pass.trek.distanceLabel) · \(run.pass.trek.durationLabel)")
                            .font(.system(size: 15))
                            .foregroundStyle(JourneyStyle.mapBody)
                    }
                }
                Spacer()
                Label("Offline ready", systemImage: "checkmark")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(hex: 0x2E7A39))
                    .padding(.horizontal, 10).frame(height: 26)
                    .background(Color(hex: 0xDCEEDB), in: Capsule())
            }
            if showsDetails {
                Text("Route: \(run.pass.route) · Meet: \(run.pass.meetPoint) · Last light 18:04 (sample)")
                    .font(.system(size: 13))
                    .foregroundStyle(JourneyStyle.mapBody)
                    .padding(.top, 8)
                    .transition(.opacity)
            }
            HStack(spacing: 12) {
                JourneyCapsuleButton(title: "Start Trek", systemImage: "figure.walk", width: 198, height: 46,
                                     fill: TrekColor.laterite, font: .system(size: 17, weight: .semibold), action: onStart)
                Spacer()
                Button {
                    withAnimation(.snappy) { showsDetails.toggle() }
                } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 15, weight: .semibold))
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

/// Colours used across the trek flow (TREKFLOW_HANDOFF §B).
enum TrekColor {
    static let laterite = Color(hex: 0xB83220)
    static let forest = Color(hex: 0x244C35)
    static let purple = Color(hex: 0x6A3FA0)
    static let amber = Color(hex: 0xF8E7C8)
    static let gold = Color(hex: 0xF3D98A)
    static let line = Color(hex: 0xE5DED0)
}

/// "All 5 quests" (sample list) — pushed from the quest panel.
struct TrekQuestListView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    JourneyCircleButton(systemImage: "chevron.left", size: 40, fill: .black.opacity(0.06),
                                        tint: JourneyStyle.mapText, label: "Back") { dismiss() }
                    Text("All 5 quests").font(.anek(24)).foregroundStyle(JourneyStyle.mapText)
                }
                .padding(.bottom, 16)
                ForEach(TrekQuestItem.all, id: \.title) { quest in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(quest.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
                        Text(quest.state).font(.martian(11)).foregroundStyle(JourneyStyle.mapBody)
                    }
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(alignment: .bottom) { Rectangle().fill(TrekColor.line).frame(height: 0.5) }
                }
                Text("Sample quests").font(.system(size: 12)).foregroundStyle(JourneyStyle.mapBody).padding(.top, 12)
            }
            .padding(20)
        }
        .background(JourneyStyle.sheet.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}
