import SwiftUI
import CoreLocation
import UIKit

/// Start trek → Active trek, presented full screen from Pass detail with its own NavigationStack.
/// ‹ on the start screen dismisses the whole flow; ‹ on Active trek pops back to the start screen.
struct TrekFlowView: View {
    let pass: ScheduledTrek
    @State private var location = LocationPermission()
    @State private var showsActive = false

    var body: some View {
        NavigationStack {
            StartTrekView(pass: pass, location: location) { showsActive = true }
                .navigationDestination(isPresented: $showsActive) {
                    ActiveTrekView(pass: pass, location: location)
                }
        }
    }
}

/// Wraps the When-In-Use location request (Info.plist: NSLocationWhenInUseUsageDescription).
@Observable
final class LocationPermission: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private(set) var status: CLAuthorizationStatus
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
}

// MARK: - Start trek (A/01 → A/01b → trail card)

struct StartTrekView: View {
    let pass: ScheduledTrek
    let location: LocationPermission
    let onStart: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showsPermission = true
    @State private var showsDetails = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            JourneyMapBackground(image: "Journey/map-directions-visapur")
            mapChrome

            if showsPermission {
                Color.black.opacity(0.22).ignoresSafeArea().transition(.opacity)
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

    private var mapChrome: some View {
        ZStack(alignment: .topLeading) {
            JourneyCircleButton(systemImage: "chevron.left", size: 44, fill: .white.opacity(0.72),
                                tint: JourneyStyle.mapText, label: "Close") { dismiss() }
                .padding(.leading, 16)
                .padding(.top, JourneyStyle.y(58))
            MapControlsColumn()
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 16)
                .padding(.top, JourneyStyle.y(120))
        }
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
                                 font: .system(size: 17, weight: .semibold)) {
                location.request { withAnimation(.snappy) { showsPermission = false } }
            }
            .padding(.top, 20)
            Button("Not now") { withAnimation(.snappy) { showsPermission = false } }
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(JourneyStyle.laterite)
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

    private var trailCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(pass.trek.name) Trail")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(JourneyStyle.mapText)
                    HStack(spacing: 6) {
                        Circle().fill(JourneyStyle.mapText).frame(width: 9, height: 9)
                        Text("\(pass.trek.difficulty) · \(pass.trek.distanceLabel) · \(pass.trek.durationLabel)")
                            .font(.system(size: 15))
                            .foregroundStyle(JourneyStyle.mapBody)
                    }
                }
                Spacer()
                Label("Offline ready", systemImage: "checkmark")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(hex: 0x2E7A39))
                    .padding(.horizontal, 10).frame(height: 26)
                    .background(Color(hex: 0x2E7A39).opacity(0.12), in: Capsule())
            }
            if showsDetails {
                Text("Route: \(pass.route) · Meet: \(pass.meetPoint) · Last light 18:04 (sample)")
                    .font(.system(size: 13))
                    .foregroundStyle(JourneyStyle.mapBody)
                    .transition(.opacity)
            }
            HStack(spacing: 12) {
                JourneyCapsuleButton(title: "Start Trek", systemImage: "figure.walk", height: 52,
                                     font: .system(size: 17, weight: .semibold), action: onStart)
                Button {
                    withAnimation(.snappy) { showsDetails.toggle() }
                } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(JourneyStyle.mapText)
                        .rotationEffect(.degrees(showsDetails ? 180 : 0))
                        .frame(width: 52, height: 52)
                        .background(Color.black.opacity(0.06), in: Circle())
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel(showsDetails ? "Hide trail details" : "Show trail details")
            }
        }
        .padding(18)
        .frame(width: 361)
        .background(JourneyStyle.sheet, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
        .frame(maxWidth: .infinity)
        .padding(.bottom, 4)
    }
}

// MARK: - Active trek (A/02)

struct ActiveTrekView: View {
    let pass: ScheduledTrek
    let location: LocationPermission

    @Environment(\.dismiss) private var dismiss
    @State private var mode = 0
    @State private var startedAt = Date.now.addingTimeInterval(-84 * 60)   // sample: 1 h 24 m in
    @State private var pausedAt: Date?
    @State private var showsCamera = false
    @State private var questsOpen = false

    private let quests: [(String, String)] = [
        ("Climb the rock-cut steps", "done"), ("Find Karvi in bloom", "done"),
        ("Spot a Blue Mormon", "awaiting review"), ("Reach the top gate", "open"), ("Summit before 9 AM", "open"),
    ]

    var body: some View {
        ZStack(alignment: .topLeading) {
            JourneyMapBackground(image: "Journey/map-active-visapur")

            JourneyCircleButton(systemImage: "chevron.left", size: 44, fill: .white.opacity(0.72),
                                tint: JourneyStyle.mapText, label: "Back") { dismiss() }
                .padding(.leading, 16)
                .padding(.top, JourneyStyle.y(58))
            MapControlsColumn()
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 16)
                .padding(.top, JourneyStyle.y(120))
            statusPill
                .padding(.leading, 16)
                .padding(.top, JourneyStyle.y(112))

            VStack(alignment: .leading, spacing: 10) {
                Spacer()
                modeSwitch
                if mode == 0 { statsCard } else { groupCard }
                questsPanel
                    .padding(.top, 2)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .swipeBackEnabled()
        .sheet(isPresented: $showsCamera) {
            CameraPicker().ignoresSafeArea()
        }
    }

    private var statusPill: some View {
        HStack(spacing: 6) {
            Circle().fill(pausedAt == nil ? Color(hex: 0x2E7A39) : Color.orange).frame(width: 8, height: 8)
            Text(pausedAt != nil ? "Paused · GPS on hold"
                 : location.isAuthorized ? "Tracking · GPS ±8 m · updated now" : "Location off · sample position")
                .font(.system(size: 12))
                .foregroundStyle(JourneyStyle.mapText)
        }
        .padding(.horizontal, 10)
        .frame(height: 28)
        .background(.white, in: Capsule())
        .shadow(color: .black.opacity(0.1), radius: 6, y: 2)
    }

    private var modeSwitch: some View {
        HStack(spacing: 0) {
            ForEach(Array(["Trek", "Group · 4"].enumerated()), id: \.offset) { i, title in
                Button { withAnimation(.snappy) { mode = i } } label: {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(mode == i ? .white : JourneyStyle.mapText)
                        .frame(width: 96, height: 34)
                        .background(mode == i ? JourneyStyle.forest : .clear, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(mode == i ? .isSelected : [])
            }
        }
        .padding(2)
        .frame(width: 196, height: 38)
        .background(.white, in: Capsule())
        .padding(.leading, 16)
    }

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                HStack(alignment: .top) {
                    stat("COMPLETE", "42%")
                    Spacer()
                    stat("ELAPSED", elapsed(at: context.date))
                    Spacer()
                    stat("RETURN TO START", "~1h 10m")
                }
            }
            GeometryReader { geo in
                Capsule().fill(Color.black.opacity(0.08))
                    .overlay(alignment: .leading) { Capsule().fill(JourneyStyle.forest).frame(width: geo.size.width * 0.42) }
            }
            .frame(height: 5)
            Text("Return time is an estimate from your pace and the mapped route.")
                .font(.system(size: 12))
                .foregroundStyle(JourneyStyle.mapBody)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                lightButton(pausedAt == nil ? "Pause" : "Resume", pausedAt == nil ? "pause" : "play.fill") { togglePause() }
                lightButton("Camera", "camera") { showsCamera = true }
            }
        }
        .padding(16)
        .frame(width: 361, height: 188)
        .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 14, y: 4)
        .frame(maxWidth: .infinity)
    }

    private var groupCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("GROUP · SAMPLE").font(.martian(11, semibold: true)).foregroundStyle(JourneyStyle.mapBody)
            ForEach([("You", "On the trail · sharing"), ("Aarav", "120 m ahead"), ("Neha", "With you"), ("Rohan", "Not sharing")], id: \.0) { name, status in
                HStack {
                    Text(name).font(.system(size: 15, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
                    Spacer()
                    Text(status).font(.system(size: 13)).foregroundStyle(JourneyStyle.mapBody)
                }
            }
        }
        .padding(16)
        .frame(width: 361, height: 188, alignment: .top)
        .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 14, y: 4)
        .frame(maxWidth: .infinity)
    }

    private var questsPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Capsule().fill(Color.black.opacity(0.18)).frame(width: 36, height: 5)
            HStack(spacing: 10) {
                Image(systemName: "flag")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x5B3FD0))
                    .frame(width: 28, height: 28)
                    .background(Color(hex: 0x5B3FD0).opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                Text("Quests").font(.system(size: 20, weight: .bold)).foregroundStyle(JourneyStyle.mapText)
                Spacer()
                Text("40% complete").font(.martian(13)).foregroundStyle(Color(hex: 0x5B3FD0))
                Button { withAnimation(.snappy) { questsOpen.toggle() } } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(JourneyStyle.mapText)
                        .rotationEffect(.degrees(questsOpen ? 180 : 0))
                        .frame(width: 30, height: 30)
                        .background(Color.black.opacity(0.06), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(questsOpen ? "Collapse quests" : "Expand quests")
            }
            GeometryReader { geo in
                Capsule().fill(Color.black.opacity(0.08))
                    .overlay(alignment: .leading) { Capsule().fill(Color(hex: 0x5B3FD0)).frame(width: geo.size.width * 0.4) }
            }
            .frame(height: 5)
            Text("2 of 5 completed · 1 awaiting review")
                .font(.system(size: 14))
                .foregroundStyle(JourneyStyle.mapBody)
            if questsOpen {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(quests, id: \.0) { title, state in
                        HStack {
                            Image(systemName: state == "done" ? "checkmark.circle.fill" : state == "open" ? "circle" : "clock")
                                .foregroundStyle(state == "done" ? Color(hex: 0x2E7A39) : JourneyStyle.mapBody)
                            Text(title).font(.system(size: 15)).foregroundStyle(JourneyStyle.mapText)
                            Spacer()
                            if state == "awaiting review" {
                                Text("Awaiting review").font(.system(size: 12)).foregroundStyle(JourneyStyle.mapBody)
                            }
                        }
                    }
                }
                .padding(.top, 4)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            JourneyStyle.sheet
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.martian(11, semibold: true)).foregroundStyle(JourneyStyle.mapBody)
            Text(value).font(.system(size: 24, weight: .bold)).foregroundStyle(JourneyStyle.mapText).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    private func lightButton(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(JourneyStyle.mapText)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(Color.black.opacity(0.05), in: Capsule())
        }
        .buttonStyle(PressScaleStyle())
    }

    private func elapsed(at now: Date) -> String {
        let seconds = Int((pausedAt ?? now).timeIntervalSince(startedAt))
        return "\(seconds / 3600)h \(String(format: "%02d", (seconds % 3600) / 60))m"
    }

    private func togglePause() {
        if let pausedAt {
            startedAt = startedAt.addingTimeInterval(Date.now.timeIntervalSince(pausedAt))
            self.pausedAt = nil
        } else {
            pausedAt = .now
        }
    }
}

/// System camera (photo library on the simulator, which has no camera).
struct CameraPicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(dismiss: dismiss) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let dismiss: DismissAction
        init(dismiss: DismissAction) { self.dismiss = dismiss }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) { dismiss() }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { dismiss() }
    }
}
