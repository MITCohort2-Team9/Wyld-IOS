import SwiftUI
import MapKit

// "Your World, Discovered" (from the Profile card): a full-screen MapKit map of Maharashtra,
// centred on Pune, with every place marked. Adventures and total distance float over the top
// of the map and stay put while it moves. The system back button returns to the Profile.
struct YourWorldView: View {
    @Environment(AppState.self) private var appState

    @State private var position: MapCameraPosition = .region(YourWorldView.puneRegion)
    @State private var selectedID: String?

    private var summary: ExplorationSummary { ExplorationSummary(completed: appState.completed) }

    // Pune and the Sahyadri treks around it.
    static let puneRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 18.62, longitude: 73.62),
        span: MKCoordinateSpan(latitudeDelta: 1.9, longitudeDelta: 1.6))
    // Maharashtra: the camera can't leave the state.
    static let maharashtra = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 18.95, longitude: 76.6),
        span: MKCoordinateSpan(latitudeDelta: 6.6, longitudeDelta: 8.4))

    var body: some View {
        map
            .ignoresSafeArea()
            .safeAreaInset(edge: .top, spacing: 0) {
                stats
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
            }
            .overlay(alignment: .bottomTrailing) { recenterButton }
            .navigationTitle("Your World, Discovered")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar(.hidden, for: .tabBar)
    }

    // Adventures | Total Distance, fixed over the top of the map.
    private var stats: some View {
        HStack(spacing: 0) {
            stat(symbol: "mountain.2.fill", value: "\(summary.adventures)", label: "Adventures")
            Rectangle().fill(.black.opacity(0.12)).frame(width: 1, height: 40)
            stat(symbol: "point.bottomleft.forward.to.point.topright.scurvepath", value: summary.distanceLabel, label: "Total Distance")
        }
        .padding(.vertical, 10)
        .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
    }

    private func stat(symbol: String, value: String, label: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(NewspaperFont.system(size: 18, weight: .medium))
                .foregroundStyle(.black)
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(WyldType.display(24, relativeTo: .title2))
                    .foregroundStyle(.black)
                Text(label)
                    .font(NewspaperFont.system(size: 12))
                    .foregroundStyle(.black.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    // The map: discovered places are green markers with their explored reach; the rest are grey dots.
    private var map: some View {
        let found = summary.discoveredIDs
        return Map(position: $position,
                   bounds: MapCameraBounds(centerCoordinateBounds: Self.maharashtra, minimumDistance: 8_000, maximumDistance: 1_400_000),
                   interactionModes: [.pan, .zoom]) {
            ForEach(summary.discovered) { place in
                MapCircle(center: place.coordinate, radius: 4_500)
                    .foregroundStyle(ProfileStyle.green.opacity(0.28))
                    .stroke(ProfileStyle.green.opacity(0.8), lineWidth: 1)
            }
            ForEach(summary.places) { place in
                Annotation(place.name, coordinate: place.coordinate, anchor: .bottom) {
                    PlaceMarker(place: place, isDiscovered: found.contains(place.id), isSelected: selectedID == place.id) {
                        withAnimation(.snappy) { selectedID = selectedID == place.id ? nil : place.id }
                    }
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(elevation: .realistic, emphasis: .muted, pointsOfInterest: .excludingAll))
        .mapControls { MapCompass() }
    }

    private var recenterButton: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.6)) { position = .region(Self.puneRegion) }
        } label: {
            Image(systemName: "scope")
                .font(NewspaperFont.system(size: 17, weight: .semibold))
                .foregroundStyle(.black)
                .frame(width: 48, height: 48)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .padding(.trailing, 16)
        .padding(.bottom, 8)
        .accessibilityLabel("Back to Pune")
    }
}

// Pin for one place. Tap to show its name.
private struct PlaceMarker: View {
    let place: WorldPlace
    let isDiscovered: Bool
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            if isSelected {
                Text(place.name)
                    .font(NewspaperFont.system(size: 12, weight: .semibold))
                    .foregroundStyle(isDiscovered ? Color(hex: 0x1E2A16) : Color.wyld.textPrimary)
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .background(isDiscovered ? ProfileStyle.green : .white, in: Capsule())
                    .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
                    .fixedSize()
                    .transition(.scale(scale: 0.8, anchor: .bottom).combined(with: .opacity))
            }
            Button(action: onTap) {
                Image(systemName: isDiscovered ? place.symbol : "circle.fill")
                    .font(NewspaperFont.system(size: isDiscovered ? 13 : 6, weight: .bold))
                    .foregroundStyle(isDiscovered ? Color(hex: 0x1E2A16) : Color.white)
                    .frame(width: isDiscovered ? 30 : 18, height: isDiscovered ? 30 : 18)
                    .background(isDiscovered ? ProfileStyle.green : Color(hex: 0x6F6A60), in: Circle())
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                    .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
                    .scaleEffect(isSelected ? 1.15 : 1)
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(place.name), \(isDiscovered ? "discovered" : "not discovered yet")")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onTap() }
    }
}

#Preview {
    NavigationStack { YourWorldView() }.environment(AppState())
}
