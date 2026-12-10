import SwiftUI
import MapKit

// Full-screen trail map (the map card and Full screen button on the trail page): Apple Maps
// with the real route, checkpoints and special places from TrekCatalog, and a photo pin for each
// "What to expect now" find ringed in its rarity colour. A panel over the map lists the
// available paths at this place.
struct TrailMapSheet: View {
    @Environment(AppEnvironment.self) private var env
    let trek: Trek
    @Binding var selectedRoute: Int

    @Environment(\.dismiss) private var dismiss
    @State private var camera: MapCameraPosition = .automatic
    @State private var story: StoryLaunch?
    @State private var selection: Selection?
    @State private var panelExpanded = true

    private enum Selection: Equatable {
        case checkpoint(Int)
        case place(String)
    }

    private var facts: TrekFacts { trek.facts }
    // Share of the screen the bottom panel covers, so the camera frames the trail above it.
    private var panelShare: Double { panelExpanded ? 0.42 : 0.16 }

    var body: some View {
        ZStack {
            TrailMapView(
                trek: trek, selectedRoute: selectedRoute,
                pinSize: 38, showsCheckpoints: true, showsPlaces: true, showsRouteLabel: false,
                isInteractive: true, camera: $camera,
                onTapFind: { i in story = StoryLaunch(items: trek.findStories, start: i) },
                onTapCheckpoint: { cp in select(.checkpoint(cp.index), at: cp.coordinate.clCoordinate) },
                onTapPlace: { place in select(.place(place.id), at: place.coordinate.clCoordinate) }
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 0)
                if let info = selectedInfo {
                    infoCard(info)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 10)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                pathsPanel
            }
        }
        .background(Color.wyld.background)
        .animation(.snappy, value: selection)
        .animation(.snappy, value: panelExpanded)
        .sensoryFeedback(.selection, trigger: selectedRoute)
        .onAppear { showWholeTrail(animated: false) }
        .fullScreenCover(item: $story) { launch in
            PhotoStoryViewer(trek: trek, items: launch.items, start: launch.start)
        }
        .task(id: trek.id) { await trek.loadFindRarities(env.nature) }
    }

    // MARK: Top bar

    private var topBar: some View {
        HStack(spacing: 12) {
            PhotoGlassButton(systemImage: "chevron.left") { dismiss() }
                .accessibilityLabel("Back")
            VStack(alignment: .leading, spacing: 0) {
                Text(trek.name)
                    .font(AppFont.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.wyld.textPrimary)
                Text(facts.isMapped ? "Trail map · \(facts.distanceLabel) one way" : "Around the trailhead")
                    .font(AppFont.system(size: 12))
                    .foregroundStyle(Color.wyld.textSecondary)
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .glassEffect(.regular, in: .capsule)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    // MARK: Available paths panel

    private var pathsPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { panelExpanded.toggle() } label: {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Available paths")
                            .font(AppFont.system(size: 20, weight: .bold))
                            .foregroundStyle(Color.wyld.textPrimary)
                        Text(pathsSummary)
                            .font(AppFont.system(size: 13))
                            .foregroundStyle(Color.wyld.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(AppFont.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.wyld.textSecondary)
                        .rotationEffect(.degrees(panelExpanded ? 0 : 180))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(panelExpanded ? "Collapses the panel" : "Expands the panel")

            if panelExpanded {
                VStack(spacing: 8) {
                    ForEach(Array(trek.routes.enumerated()), id: \.offset) { i, route in
                        routeRow(route, index: i)
                    }
                }

                if !trek.finds.isEmpty {
                    findsLegend
                }

                Text("Route and checkpoints from OpenStreetMap. Find pins sit roughly where people reported them; posts don't carry GPS.")
                    .font(AppFont.system(size: 11))
                    .foregroundStyle(Color.wyld.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(Color.wyld.background)
                .shadow(color: .black.opacity(0.18), radius: 16, y: -2)
                .ignoresSafeArea(edges: .bottom)
        }
        .onChange(of: panelExpanded) { _, _ in showWholeTrail(animated: true) }
    }

    private var pathsSummary: String {
        guard facts.isMapped else {
            return "No surveyed route here yet. The map shows the start point and recent finds."
        }
        let checkpoints = facts.checkpoints.count
        return trek.routes.count == 1
            ? "1 path at \(trek.name) · \(facts.distanceLabel) one way · \(checkpoints) checkpoints"
            : "\(trek.routes.count) paths at \(trek.name). Pick one to show it on the map."
    }

    // One path. The mapped one is drawn on the map in the route colour.
    private func routeRow(_ route: String, index i: Int) -> some View {
        let selected = i == selectedRoute
        let mapped = facts.isMapped && route == facts.routeName
        return Button {
            withAnimation(.snappy) { selectedRoute = i }
        } label: {
            HStack(spacing: 12) {
                RouteSwatch(mapped: mapped)
                VStack(alignment: .leading, spacing: 1) {
                    Text(route)
                        .font(AppFont.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.wyld.textPrimary)
                    Text(mapped
                         ? "\(facts.distanceLabel) · \(trek.climbValue) · \(trek.difficulty)"
                         : "Not mapped yet")
                        .font(AppFont.system(size: 12))
                        .foregroundStyle(Color.wyld.textSecondary)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(AppFont.system(size: 20))
                    .foregroundStyle(selected ? TrekMapStyle.route : Color.wyld.separator)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.wyld.surfaceMuted, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(selected ? TrekMapStyle.route : .clear, lineWidth: 1.5)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // The finds along the trail, each in its rarity colour. Tap to open the photo.
    private var findsLegend: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Found along the trail")
                .font(AppFont.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.wyld.textSecondary)
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(trek.finds.indices, id: \.self) { i in
                        let find = trek.finds[i]
                        Button { story = StoryLaunch(items: trek.findStories, start: i) } label: {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(trek.rarity(of: find, nature: env.nature).color)
                                    .overlay(Circle().stroke(trek.rarity(of: find, nature: env.nature).mapEdge, lineWidth: 0.75))
                                    .frame(width: 10, height: 10)
                                Text(find.name)
                                    .font(AppFont.system(size: 13, weight: .medium))
                                    .foregroundStyle(Color.wyld.textPrimary)
                                Text(trek.rarity(of: find, nature: env.nature).rawValue)
                                    .font(AppFont.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Color.wyld.textSecondary)
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 32)
                            .background(Color.wyld.surfaceMuted, in: Capsule())
                            .overlay(Capsule().stroke(trek.rarity(of: find, nature: env.nature).color, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(find.name), \(trek.rarity(of: find, nature: env.nature).rawValue)")
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    // MARK: Selection

    private struct Info { let title: String; let kind: String; let detail: String }

    private var selectedInfo: Info? {
        switch selection {
        case .checkpoint(let n):
            guard let cp = facts.checkpoints.first(where: { $0.index == n }) else { return nil }
            return Info(title: cp.name, kind: "Checkpoint \(cp.index) of \(facts.checkpoints.count)",
                        detail: "On the \(facts.routeName). Checkpoints unlock in order when you reach them on a trek.")
        case .place(let id):
            guard let place = facts.specialPlaces.first(where: { $0.id == id }) else { return nil }
            let off = place.offTrailMeters > 0 ? " · \(place.offTrailMeters) m off the trail" : ""
            return Info(title: place.name, kind: place.kind.label + off, detail: place.summary)
        case nil:
            return nil
        }
    }

    private func infoCard(_ info: Info) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(info.kind)
                    .font(AppFont.system(size: 12, weight: .semibold))
                    .foregroundStyle(TrekMapStyle.route)
                Text(info.title)
                    .font(AppFont.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.wyld.textPrimary)
                Text(info.detail)
                    .font(AppFont.system(size: 13))
                    .foregroundStyle(Color.wyld.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button { selection = nil } label: {
                Image(systemName: "xmark")
                    .font(AppFont.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.wyld.textPrimary)
                    .frame(width: 32, height: 32)
                    .background(Color.wyld.surfaceMuted, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
        .padding(14)
        .background(Color.wyld.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 10, y: 3)
    }

    private func select(_ item: Selection, at coordinate: CLLocationCoordinate2D) {
        selection = item
        withAnimation(.snappy) {
            camera = .camera(MapCamera(centerCoordinate: coordinate, distance: 1_500))
        }
    }

    // Fits the whole trail and the finds above the panel.
    private func showWholeTrail(animated: Bool) {
        let target = trek.mapCamera(bottomShare: panelShare, topShare: 0.1)
        if animated {
            selection = nil
            withAnimation(.snappy) { camera = target }
        } else {
            camera = target
        }
    }
}

// Small line sample: the route colour for the mapped path, dashed grey for one not mapped yet.
private struct RouteSwatch: View {
    let mapped: Bool

    var body: some View {
        Canvas { ctx, size in
            var p = Path()
            p.move(to: CGPoint(x: 2, y: size.height / 2))
            p.addLine(to: CGPoint(x: size.width - 2, y: size.height / 2))
            if mapped {
                ctx.stroke(p, with: .color(TrekMapStyle.routeCasing), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                ctx.stroke(p, with: .color(TrekMapStyle.route), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            } else {
                ctx.stroke(p, with: .color(Color.gray.opacity(0.6)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 4]))
            }
        }
        .frame(width: 28, height: 12)
        .accessibilityHidden(true)
    }
}
