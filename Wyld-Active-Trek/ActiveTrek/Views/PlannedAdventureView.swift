import SwiftUI
import MapKit

/// SC/10.7 · Planned adventure (before the trek).
struct PlannedAdventureView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    let trekID: UUID
    @Binding var path: [ActiveTrekRoute]

    @State private var showDirections = false
    @State private var showReschedule = false
    @State private var confirmCancel = false
    @State private var isDownloading = false

    var body: some View {
        if let trek = env.store.scheduledTrek(id: trekID), let trail = env.trails.trail(id: trek.trailID) {
            content(trek: trek, trail: trail)
        } else {
            Color.clear.onAppear { dismiss() }
        }
    }

    private func content(trek: ScheduledTrek, trail: Trail) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                hero(trek: trek, trail: trail)

                VStack(spacing: 14) {
                    downloadCard(trail: trail)
                    actionList(trek: trek, trail: trail)
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 24)
        }
        .ignoresSafeArea(edges: .top)
        .background(WyldColor.bgBase.ignoresSafeArea())
        .overlay(alignment: .topLeading) {
            GlassCircleButton(systemImage: "chevron.left", accessibilityLabel: "Back") { dismiss() }
                .padding(.leading, 16)
                .padding(.top, 4)
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showDirections) {
            DirectionsSheet(trail: trail)
                .presentationDetents([.medium, .large])
                .presentationCornerRadius(28)
                .presentationBackground(WyldColor.bgSurface)
        }
        .sheet(isPresented: $showReschedule) {
            RescheduleSheet(trek: trek) { env.store.reschedule(id: trek.id, to: $0) }
                .presentationDetents([.large])
                .presentationBackground(WyldColor.bgSurface)
        }
        .confirmationDialog("Cancel this trek?", isPresented: $confirmCancel, titleVisibility: .visible) {
            Button("Cancel trek", role: .destructive) {
                env.store.removeScheduled(id: trek.id)
                dismiss()
            }
            Button("Keep it", role: .cancel) {}
        }
    }

    private func hero(trek: ScheduledTrek, trail: Trail) -> some View {
        ZStack(alignment: .bottomLeading) {
            Image(trail.heroImageName ?? "discovery_cloud_line")
                .resizable().scaledToFill()
                .frame(height: 260)
                .frame(maxWidth: .infinity)
                .clipped()
            LinearGradient(colors: [.black.opacity(0.25), .clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                Text(countdown(trek)).stampStyle(WyldColor.accentYellow)
                Text(trail.name).font(WyldFont.displayL).foregroundStyle(.white)
            }
            .padding(16)
        }
        .frame(height: 260)
    }

    private func downloadCard(trail: Trail) -> some View {
        let downloaded = env.store.isDownloaded(trail.id)
        return HStack(spacing: 10) {
            Image(systemName: downloaded ? "checkmark.circle.fill" : "arrow.down.to.line")
                .foregroundStyle(downloaded ? WyldColor.statusSuccess : WyldColor.statusWarning)
            VStack(alignment: .leading, spacing: 2) {
                Text(downloaded ? "Offline ready" : "Not downloaded yet").font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
                Text(downloaded
                     ? "Route, checkpoints, quests and places are saved on this phone."
                     : "Route, checkpoints and quests · best before you go")
                    .font(NewspaperFont.font(.caption)).foregroundStyle(WyldColor.textSecondary)
            }
            Spacer()
            if !downloaded {
                Button {
                    download(trail)
                } label: {
                    Group {
                        if isDownloading { ProgressView().tint(.white) } else { Text("Download") }
                    }
                    .font(NewspaperFont.font(.subheadline).weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16).frame(height: 36)
                    .background(WyldColor.lineInk, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(isDownloading)
            }
        }
        .padding(14)
        .background(downloaded ? WyldColor.statusSuccessSoft : WyldColor.statusWarningSoft, in: RoundedRectangle(cornerRadius: 16))
    }

    private func actionList(trek: ScheduledTrek, trail: Trail) -> some View {
        VStack(spacing: 0) {
            row("map", "Open trail map") { path.append(.trailMap(trailID: trail.id, scheduledID: trek.id)) }
            row("arrow.triangle.turn.up.right.diamond", "Directions to the trailhead") { showDirections = true }
            row("pencil", "Edit plan") { showReschedule = true }
            row("xmark", "Cancel trek", color: WyldColor.actionPrimaryText, isLast: true) { confirmCancel = true }
        }
        .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 16))
    }

    private func row(_ icon: String, _ title: String, color: Color = WyldColor.textPrimary, isLast: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(NewspaperFont.system(size: 14)).frame(width: 20)
                Text(title).font(NewspaperFont.font(.body))
                Spacer()
            }
            .foregroundStyle(color)
            .padding(.horizontal, 14)
            .frame(height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            if !isLast { Rectangle().fill(WyldColor.lineSeparator).frame(height: 1).padding(.leading, 14) }
        }
    }

    private func countdown(_ trek: ScheduledTrek) -> String {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: calendar.startOfDay(for: trek.date)).day ?? 0
        let when = trek.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        let time = trek.date.formatted(date: .omitted, time: .shortened)
        let prefix = days > 1 ? "In \(days) days" : days == 1 ? "Tomorrow" : days == 0 ? "Today" : "Overdue"
        return "\(prefix) · \(when) · \(time)"
    }

    /// Saves the trail package for offline use. Trail content is bundled sample
    /// data, so this writes it to disk; a real build downloads it from the API.
    private func download(_ trail: Trail) {
        isDownloading = true
        Task {
            env.store.files.save(trail, to: "trail-\(trail.id).json")
            try? await Task.sleep(for: .milliseconds(400))
            env.store.markDownloaded(trail.id)
            isDownloading = false
        }
    }
}

/// DI/5.1 · Directions to the trailhead, DI/5.2 · choose maps app.
struct DirectionsSheet: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.openURL) private var openURL
    let trail: Trail

    @State private var eta: TimeInterval?
    @State private var distance: CLLocationDistance?
    @State private var etaError: String?
    @State private var chooseApp = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Getting to the trailhead").font(NewspaperFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
                    .padding(.top, 20)
                VStack(spacing: 0) {
                    endpoint(icon: "location", caption: "From · current location",
                             value: env.location.lastLocation.map {
                                 WyldFormat.coordinate(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude)
                             } ?? (env.location.isAuthorized ? "Locating…" : "Location off — Maps will ask"))
                    Rectangle().fill(WyldColor.lineSeparator).frame(height: 1)
                    endpoint(icon: "mappin.and.ellipse", caption: "To · trailhead", value: trail.startingPoint)
                }
                .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(WyldColor.lineSeparator, lineWidth: 1))

                Group {
                    if let eta, let distance {
                        Text("About \(WyldFormat.spokenDuration(eta)) by car · \(WyldFormat.distance(distance)) (estimate)")
                    } else if let etaError {
                        Text(etaError)
                    } else {
                        Text("Estimating drive time…")
                    }
                }
                .font(NewspaperFont.font(.headline))
                .foregroundStyle(WyldColor.textPrimary)

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle").font(NewspaperFont.system(size: 12, weight: .semibold))
                    Text("\(trail.access). Rules can change — confirm locally before you go.").font(NewspaperFont.font(.footnote))
                }
                .foregroundStyle(WyldColor.statusWarning)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(WyldColor.statusWarningSoft, in: RoundedRectangle(cornerRadius: 12))

                PrimaryLedgeButton(title: "Open directions", systemImage: "arrow.triangle.turn.up.right.diamond") {
                    chooseApp = true
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .task { await estimate() }
        .confirmationDialog("Open directions in", isPresented: $chooseApp, titleVisibility: .visible) {
            Button("Apple Maps") { openAppleMaps() }
            Button("Google Maps") { openGoogleMaps() }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func endpoint(icon: String, caption: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(NewspaperFont.system(size: 13)).foregroundStyle(WyldColor.textSecondary).frame(width: 16)
            VStack(alignment: .leading, spacing: 1) {
                Text(caption).font(NewspaperFont.font(.caption2)).foregroundStyle(WyldColor.textTertiary)
                Text(value).font(NewspaperFont.font(.body)).foregroundStyle(WyldColor.textPrimary)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
    }

    private var destination: MKMapItem {
        let item = MKMapItem(location: trail.trailhead.location, address: nil)
        item.name = trail.startingPoint
        return item
    }

    /// Real drive-time estimate from MapKit.
    private func estimate() async {
        let request = MKDirections.Request()
        request.source = .forCurrentLocation()
        request.destination = destination
        request.transportType = .automobile
        do {
            let response = try await MKDirections(request: request).calculateETA()
            eta = response.expectedTravelTime
            distance = response.distance
        } catch {
            etaError = "Drive time unavailable right now."
        }
    }

    private func openAppleMaps() {
        destination.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }

    private func openGoogleMaps() {
        let c = trail.trailhead
        if let url = URL(string: "https://www.google.com/maps/dir/?api=1&destination=\(c.latitude),\(c.longitude)&travelmode=driving") {
            openURL(url)
        }
    }
}
