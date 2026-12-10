import SwiftUI
import MapKit

// MARK: - A/01 · Start Trek — location permission explained

struct LocationPermissionSheet: View {
    let isDenied: Bool
    let onContinue: () -> Void
    let onNotNow: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: isDenied ? "location.slash" : "location")
                    .font(AppFont.system(size: 22, weight: .medium))
                    .foregroundStyle(WyldColor.statusInfo)
                    .frame(width: 56, height: 56)
                    .background(WyldColor.statusInfoSoft, in: RoundedRectangle(cornerRadius: 18))
                    .padding(.top, 20)

                VStack(alignment: .leading, spacing: 14) {
                    Text(isDenied ? "Location is turned off for WYLD" : "Track this trek with your location")
                        .font(WyldFont.title)
                        .foregroundStyle(WyldColor.textPrimary)
                    Text(isDenied
                         ? "To start a trek, allow location “While Using the App” in Settings. WYLD uses it only while a trek is active."
                         : "We use GPS to draw your path, unlock checkpoints when you reach them and estimate your return time. Location is used only while a trek is active, and you can stop at any time.")
                        .font(AppFont.font(.body))
                        .foregroundStyle(WyldColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 8) {
                        point("Works offline with the downloaded map")
                        point("Location stays on this phone unless you share it")
                        point("Location stops when the trek ends")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                PrimaryLedgeButton(title: isDenied ? "Open Settings" : "Continue",
                                   systemImage: isDenied ? "gear" : "figure.hiking",
                                   action: onContinue)
                TertiaryButton(title: "Not now", action: onNotNow)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    private func point(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark").font(AppFont.system(size: 11, weight: .bold)).foregroundStyle(WyldColor.statusSuccess)
            Text(text).font(AppFont.font(.subheadline)).foregroundStyle(WyldColor.textPrimary)
        }
    }
}

// MARK: - TM/05 · Map style sheet

struct MapStyleSheet: View {
    @Binding var preferences: MapPreferences
    let center: CLLocationCoordinate2D
    var trailID: String? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Map style").font(AppFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(AppFont.system(size: 11, weight: .bold))
                        .foregroundStyle(WyldColor.textSecondary)
                        .frame(width: 30, height: 30)
                        .background(WyldColor.fillSegmented, in: Circle())
                }
                .accessibilityLabel("Close")
            }
            HStack(spacing: 10) {
                ForEach(MapPreferences.Style.allCases) { style in
                    Button { preferences.style = style } label: {
                        VStack(spacing: 4) {
                            thumbnail(style)
                                .frame(height: 76)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .strokeBorder(preferences.style == style ? WyldColor.lineInk : .clear, lineWidth: 2.5)
                                        .padding(-3)
                                )
                                .padding(3)
                            Text(style.title).font(AppFont.font(.subheadline).weight(.semibold)).foregroundStyle(WyldColor.textPrimary)
                            Text(style.subtitle).font(AppFont.font(.caption2)).foregroundStyle(WyldColor.textTertiary)
                        }
                        // The preview map ignores touches, so make the whole card the tap target.
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(preferences.style == style ? .isSelected : [])
                }
            }
            Toggle(isOn: $preferences.realisticElevation) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Realistic elevation")
                        .font(AppFont.font(.subheadline)).foregroundStyle(WyldColor.textPrimary)
                    Text("3D terrain where Apple Maps supports it")
                        .font(AppFont.font(.caption2)).foregroundStyle(WyldColor.textTertiary)
                }
            }
            .tint(WyldColor.statusSuccess)
            .padding(12)
            .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 14))
            Text("Your trail, checkpoints and position stay where they are when you switch.")
                .font(AppFont.font(.caption)).foregroundStyle(WyldColor.textTertiary)
        }
        .padding(20)
        .animation(.snappy, value: preferences)
    }

    private func thumbnail(_ style: MapPreferences.Style) -> some View {
        Map(initialPosition: .region(MKCoordinateRegion(center: center, latitudinalMeters: 1600, longitudinalMeters: 1600)),
            interactionModes: [])
            .mapStyle(thumbnailStyle(style))
            .allowsHitTesting(false)
    }

    private func thumbnailStyle(_ style: MapPreferences.Style) -> MapStyle {
        switch style {
        case .standard: .standard(pointsOfInterest: .excludingAll)
        case .satellite: .imagery
        case .hybrid: .hybrid
        }
    }
}

// MARK: - TM/09 · Map layers

struct MapLayersSheet: View {
    @Binding var preferences: MapPreferences
    let isGroupTrek: Bool
    @Bindable var connectivity: ConnectivityMonitor
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Show on map").font(AppFont.font(.headline)).foregroundStyle(WyldColor.textPrimary)
                    Spacer()
                    Button("Done") { dismiss() }
                        .font(AppFont.font(.headline)).foregroundStyle(WyldColor.actionPrimaryText)
                }
                .padding(.bottom, 6)
                row("Checkpoints", "Unlock when you reach them", $preferences.showCheckpoints)
                row("Special places", "Viewpoints, landmarks, hidden spots", $preferences.showSpecialPlaces)
                row("Other trails", "Grey dashed alternatives · none mapped here yet", $preferences.showOtherTrails)
                row("Group members", "Only during a group trek", $preferences.showGroupMembers)
                    .disabled(!isGroupTrek)
                    .opacity(isGroupTrek ? 1 : 0.55)
                row("Restricted areas", "Shown only from reliable sources", $preferences.showRestrictedAreas)
                Text("Map style (standard, satellite, hybrid) lives under the map button.")
                    .font(AppFont.font(.caption)).foregroundStyle(WyldColor.textTertiary)
                    .padding(.top, 4)
                #if DEBUG
                row("Simulate offline (debug)", "Exercise offline buffering and sync", $connectivity.simulateOffline)
                    .padding(.top, 12)
                #endif
            }
            .padding(20)
        }
    }

    private func row(_ title: String, _ subtitle: String, _ isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(AppFont.font(.body)).foregroundStyle(WyldColor.textPrimary)
                Text(subtitle).font(AppFont.font(.caption)).foregroundStyle(WyldColor.textTertiary)
            }
        }
        .tint(WyldColor.statusSuccess)
        .padding(12)
        .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - A/06 · Detour — review & submit

struct DetourReviewSheet: View {
    let detour: Detour
    let onSubmit: (String, String) -> Void
    let onDiscard: () -> Void

    @State private var name = ""
    @State private var pathType = "Footpath"
    private let pathTypes = ["Footpath", "Shortcut", "Bypass", "Unclear"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Review your detour").font(WyldFont.titleS).foregroundStyle(WyldColor.textPrimary)
                    .padding(.top, 20)
                HStack(alignment: .top) {
                    stat("Distance", WyldFormat.distance(detour.distanceMeters))
                    Spacer()
                    stat("Time", WyldFormat.duration(detour.activeSeconds))
                    Spacer()
                    stat("Climb", "+\(Int(detour.climbMeters.rounded())) m")
                }
                .padding(14)
                .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 16))

                if detour.points.count > 1 {
                    Map(initialPosition: .automatic, interactionModes: []) {
                        MapPolyline(coordinates: detour.points.map(\.coordinate.clCoordinate))
                            .stroke(WyldColor.mapRecorded, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [1, 7]))
                    }
                    .mapStyle(.standard(pointsOfInterest: .excludingAll))
                    .allowsHitTesting(false)
                    .frame(height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Name").font(AppFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary)
                    WyldTextField(placeholder: "e.g. Ridge path to the north bastion", text: $name)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("How would you describe it?").font(AppFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary)
                    Picker("Path type", selection: $pathType) {
                        ForEach(pathTypes, id: \.self) { Text($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Text("Detours are reviewed before they appear for others. Your planned trail stays unchanged.")
                    .font(AppFont.font(.footnote)).foregroundStyle(WyldColor.textTertiary)

                PrimaryLedgeButton(title: "Submit Detour", isEnabled: detour.points.count > 1) {
                    onSubmit(name.isEmpty ? "Unnamed detour" : name, pathType)
                }
                TertiaryButton(title: "Discard", action: onDiscard)
                    .frame(maxWidth: .infinity)
                if detour.points.count <= 1 {
                    Text("Not enough GPS points were recorded to submit this detour.")
                        .font(AppFont.font(.caption)).foregroundStyle(WyldColor.statusWarning)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).stampStyle()
            Text(value).font(WyldFont.stat).foregroundStyle(WyldColor.textPrimary)
        }
    }
}
