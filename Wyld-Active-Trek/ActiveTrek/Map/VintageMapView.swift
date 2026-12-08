import SwiftUI
import UIKit
import CoreLocation
import MapLibre
import Observation

// MARK: - Data drawn on the map

/// The app's own lines and areas, drawn as MapLibre layers above the base map.
struct AtlasOverlays: Equatable {
    var routeAhead: [Coordinate] = []
    var routeDone: [Coordinate] = []
    /// Before a trek the whole route is drawn strongly; during one, the part ahead fades.
    var isTrekActive = false
    var detours: [[Coordinate]] = []
    var closedAreas: [ClosedArea] = []

    struct ClosedArea: Equatable {
        var center: Coordinate
        var radiusMeters: Double
    }
}

/// A SwiftUI view pinned to a coordinate. Its `anchor` point sits on the coordinate.
struct AtlasMarker: Identifiable {
    let id: String
    let coordinate: CLLocationCoordinate2D
    var anchor: UnitPoint = .center
    let view: AnyView
}

// MARK: - Camera controller

/// Camera commands and state for a `VintageMapView`, shared with SwiftUI.
/// Commands issued before the map has loaded are applied once it has.
@Observable
final class AtlasMapController {
    /// Bumps whenever the camera moves, so marker positions are recomputed.
    private(set) var cameraRevision = 0
    private(set) var isFollowing = false
    /// Map rotation in degrees (0 = north up).
    private(set) var heading: Double = 0

    @ObservationIgnored fileprivate weak var mapView: MLNMapView?
    @ObservationIgnored private var pending: ((MLNMapView) -> Void)?
    @ObservationIgnored private var isReady = false
    /// `follow` was asked for before any GPS fix: centre and zoom on the first one.
    @ObservationIgnored private var awaitingFirstFix = false

    static let followZoom = 15.8

    func point(for coordinate: CLLocationCoordinate2D) -> CGPoint? {
        guard let mapView else { return nil }
        return mapView.convert(coordinate, toPointTo: mapView)
    }

    /// Shows all `coordinates`, keeping clear of on-screen chrome via `padding`.
    func fit(_ coordinates: [CLLocationCoordinate2D], padding: UIEdgeInsets, animated: Bool = true) {
        guard !coordinates.isEmpty else { return }
        isFollowing = false
        awaitingFirstFix = false
        run { mapView in
            var sw = coordinates[0], ne = coordinates[0]
            for c in coordinates {
                sw.latitude = min(sw.latitude, c.latitude); sw.longitude = min(sw.longitude, c.longitude)
                ne.latitude = max(ne.latitude, c.latitude); ne.longitude = max(ne.longitude, c.longitude)
            }
            let bounds = MLNCoordinateBoundsMake(sw, ne)
            mapView.setVisibleCoordinateBounds(bounds, edgePadding: padding, animated: animated, completionHandler: nil)
        }
    }

    /// Centres on the person and keeps following them until they pan the map.
    func follow(_ coordinate: CLLocationCoordinate2D?, animated: Bool = true) {
        isFollowing = true
        guard let coordinate else { awaitingFirstFix = true; return }
        awaitingFirstFix = false
        run { mapView in
            let zoom = max(mapView.zoomLevel, Self.followZoom)
            mapView.setCenter(coordinate, zoomLevel: zoom, direction: mapView.direction, animated: animated, completionHandler: nil)
        }
    }

    /// Call on every location update; moves the camera only while following.
    func userMoved(to coordinate: CLLocationCoordinate2D) {
        guard isFollowing else { return }
        if awaitingFirstFix { follow(coordinate); return }
        guard isReady, let mapView else { return }
        mapView.setCenter(coordinate, animated: true)
    }

    func stopFollowing() { isFollowing = false }

    func resetNorth() { mapView?.resetNorth() }

    fileprivate func attach(_ mapView: MLNMapView) {
        self.mapView = mapView
    }

    fileprivate func styleDidLoad() {
        isReady = true
        if let mapView, let action = pending {
            pending = nil
            action(mapView)
        }
    }

    fileprivate func cameraChanged(heading: Double) {
        self.heading = heading
        cameraRevision &+= 1
    }

    private func run(_ action: @escaping (MLNMapView) -> Void) {
        if isReady, let mapView { action(mapView) } else { pending = action }
    }
}

// MARK: - Map view

/// Vintage atlas map (MapLibre + OpenStreetMap) with the app's overlays and
/// SwiftUI markers. Geography stays exact: markers are placed by projecting
/// their coordinates through the map's own camera on every frame.
struct VintageMapView: View {
    let controller: AtlasMapController
    var overlays = AtlasOverlays()
    var markers: [AtlasMarker] = []
    /// Trail id whose bundled contour file (`<id>.geojson`) is drawn.
    var contoursTrailID: String?
    var showsContours = true
    var showsRelief = true
    var isInteractive = true
    /// Shows a paper grain and soft edge mist over the map.
    var showsPaperFinish = true
    var showsAttribution = true
    /// Screen edges covered by app chrome. "Centre" (e.g. when following) means
    /// the centre of the uncovered area.
    var contentInsets: UIEdgeInsets = .zero

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            AtlasMapRepresentable(controller: controller, overlays: overlays,
                                  contoursTrailID: contoursTrailID, showsContours: showsContours,
                                  showsRelief: showsRelief, isInteractive: isInteractive,
                                  contentInsets: contentInsets)
            if showsPaperFinish {
                PaperFinish().allowsHitTesting(false)
            }
            AtlasMarkerLayer(controller: controller, markers: markers)
            if showsAttribution {
                Link(AtlasStyle.attribution, destination: AtlasStyle.attributionURL)
                    .font(NewspaperFont.system(size: 8.5))
                    .foregroundStyle(Color(hex: 0x6B6357))
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(AtlasPalette.paperColor.opacity(0.8), in: Capsule())
                    .padding(.leading, 8)
                    .padding(.bottom, 2)
            }
        }
    }
}

/// Places SwiftUI markers over the map at their projected screen points.
/// Each marker hangs off a zero-size point placed with `.position`, so markers
/// never shift each other (a plain ZStack would size itself around them).
private struct AtlasMarkerLayer: View {
    let controller: AtlasMapController
    let markers: [AtlasMarker]

    var body: some View {
        // Read here, in body, so SwiftUI observes it: markers re-layout whenever the camera moves.
        // (Reads inside GeometryReader's closure are not tracked.)
        let revision = controller.cameraRevision
        GeometryReader { proxy in
            let visible = proxy.frame(in: .local).insetBy(dx: -60, dy: -60)
            ZStack {
                ForEach(markers) { marker in
                    if let point = controller.point(for: marker.coordinate), visible.contains(point) {
                        Color.clear
                            .frame(width: 0, height: 0)
                            .overlay(alignment: Self.alignment(for: marker.anchor)) {
                                marker.view.fixedSize()
                            }
                            .position(point)
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .id(revision)
    }

    /// The marker's `anchor` point is the one that sits on the coordinate.
    private static func alignment(for anchor: UnitPoint) -> Alignment {
        let h: HorizontalAlignment = anchor.x < 0.25 ? .leading : anchor.x > 0.75 ? .trailing : .center
        let v: VerticalAlignment = anchor.y < 0.25 ? .top : anchor.y > 0.75 ? .bottom : .center
        return Alignment(horizontal: h, vertical: v)
    }
}

// MARK: - MapLibre bridge

private struct AtlasMapRepresentable: UIViewRepresentable {
    let controller: AtlasMapController
    let overlays: AtlasOverlays
    let contoursTrailID: String?
    let showsContours: Bool
    let showsRelief: Bool
    let isInteractive: Bool
    let contentInsets: UIEdgeInsets

    func makeCoordinator() -> Coordinator { Coordinator(controller: controller) }

    func makeUIView(context: Context) -> MLNMapView {
        let mapView = MLNMapView(frame: .zero, styleURL: AtlasStyle.url)
        mapView.delegate = context.coordinator
        mapView.logoView.isHidden = true
        mapView.attributionButton.isHidden = true   // shown as text by VintageMapView
        mapView.compassView.compassVisibility = .hidden
        mapView.showsUserLocation = false            // the app's own LocationService drives "you"
        mapView.isPitchEnabled = false
        mapView.automaticallyAdjustsContentInset = false
        mapView.minimumZoomLevel = 5
        mapView.maximumZoomLevel = 18
        mapView.isUserInteractionEnabled = isInteractive
        mapView.contentInset = contentInsets
        controller.attach(mapView)
        context.coordinator.desired = self
        return mapView
    }

    func updateUIView(_ mapView: MLNMapView, context: Context) {
        mapView.isUserInteractionEnabled = isInteractive
        if mapView.contentInset != contentInsets {
            mapView.setContentInset(contentInsets, animated: true, completionHandler: nil)
        }
        context.coordinator.desired = self
        context.coordinator.apply(to: mapView)
    }

    final class Coordinator: NSObject, MLNMapViewDelegate {
        let controller: AtlasMapController
        var desired: AtlasMapRepresentable?
        private var applied: AtlasOverlays?
        private var appliedContours: String??
        private var styleLoaded = false

        init(controller: AtlasMapController) { self.controller = controller }

        func mapView(_ mapView: MLNMapView, didFinishLoading style: MLNStyle) {
            installOverlayLayers(in: style)
            styleLoaded = true
            applied = nil
            appliedContours = nil
            apply(to: mapView)
            controller.styleDidLoad()
            controller.cameraChanged(heading: mapView.direction)
        }

        func mapView(_ mapView: MLNMapView, regionWillChangeWith reason: MLNCameraChangeReason, animated: Bool) {
            if reason.contains(.gesturePan) { controller.stopFollowing() }
        }

        func mapView(_ mapView: MLNMapView, regionIsChangingWith reason: MLNCameraChangeReason) {
            controller.cameraChanged(heading: mapView.direction)
        }

        func mapView(_ mapView: MLNMapView, regionDidChangeWith reason: MLNCameraChangeReason, animated: Bool) {
            controller.cameraChanged(heading: mapView.direction)
        }

        // MARK: Layers

        private enum ID {
            static let contours = "wyld-contours"
            static let route = "wyld-route", routeCasing = "wyld-route-casing"
            static let routeDone = "wyld-route-done"
            static let detours = "wyld-detours"
            static let closed = "wyld-closed"
        }

        private func installOverlayLayers(in style: MLNStyle) {
            func add(_ layer: MLNStyleLayer, below anchorID: String) {
                if let anchor = style.layer(withIdentifier: anchorID) {
                    style.insertLayer(layer, below: anchor)
                } else {
                    style.addLayer(layer)
                }
            }
            func const(_ value: Any) -> NSExpression { NSExpression(forConstantValue: value) }

            // Contours: faint sepia lines, every 100 m a little stronger.
            let contourSource = MLNShapeSource(identifier: ID.contours, shape: nil, options: nil)
            style.addSource(contourSource)
            let contour = MLNLineStyleLayer(identifier: ID.contours, source: contourSource)
            contour.predicate = NSPredicate(format: "index == NO")
            contour.lineColor = const(AtlasPalette.ui(AtlasPalette.contour))
            contour.lineOpacity = const(0.24)
            contour.lineWidth = const(0.6)
            add(contour, below: AtlasStyle.Anchor.contoursBelow)
            let contourIndex = MLNLineStyleLayer(identifier: ID.contours + "-index", source: contourSource)
            contourIndex.predicate = NSPredicate(format: "index == YES")
            contourIndex.lineColor = const(AtlasPalette.ui(AtlasPalette.contour))
            contourIndex.lineOpacity = const(0.4)
            contourIndex.lineWidth = const(1.0)
            add(contourIndex, below: AtlasStyle.Anchor.contoursBelow)

            // Closed sections: oxblood wash with a dashed edge.
            let closedSource = MLNShapeSource(identifier: ID.closed, shape: nil, options: nil)
            style.addSource(closedSource)
            let closedFill = MLNFillStyleLayer(identifier: ID.closed + "-fill", source: closedSource)
            closedFill.fillColor = const(AtlasPalette.ui(AtlasPalette.restricted))
            closedFill.fillOpacity = const(0.14)
            add(closedFill, below: AtlasStyle.Anchor.overlaysBelow)
            let closedEdge = MLNLineStyleLayer(identifier: ID.closed + "-edge", source: closedSource)
            closedEdge.lineColor = const(AtlasPalette.ui(AtlasPalette.restricted))
            closedEdge.lineWidth = const(1.4)
            closedEdge.lineDashPattern = const([3, 2])
            add(closedEdge, below: AtlasStyle.Anchor.overlaysBelow)

            // Route: ink line on a cream casing (the dark band in the site-plan reference).
            let routeSource = MLNShapeSource(identifier: ID.route, shape: nil, options: nil)
            style.addSource(routeSource)
            let casing = MLNLineStyleLayer(identifier: ID.routeCasing, source: routeSource)
            casing.lineColor = const(AtlasPalette.ui(AtlasPalette.road))
            casing.lineWidth = const(9)
            casing.lineCap = const("round"); casing.lineJoin = const("round")
            add(casing, below: AtlasStyle.Anchor.overlaysBelow)
            let route = MLNLineStyleLayer(identifier: ID.route, source: routeSource)
            route.lineColor = const(AtlasPalette.ui(AtlasPalette.routeInk))
            route.lineWidth = const(4.5)
            route.lineCap = const("round"); route.lineJoin = const("round")
            add(route, below: AtlasStyle.Anchor.overlaysBelow)

            // Walked part in olive, over the route.
            let doneSource = MLNShapeSource(identifier: ID.routeDone, shape: nil, options: nil)
            style.addSource(doneSource)
            let done = MLNLineStyleLayer(identifier: ID.routeDone, source: doneSource)
            done.lineColor = const(AtlasPalette.ui(AtlasPalette.routeWalked))
            done.lineWidth = const(5.5)
            done.lineCap = const("round"); done.lineJoin = const("round")
            add(done, below: AtlasStyle.Anchor.overlaysBelow)

            // Detours: dotted terracotta.
            let detourSource = MLNShapeSource(identifier: ID.detours, shape: nil, options: nil)
            style.addSource(detourSource)
            let detours = MLNLineStyleLayer(identifier: ID.detours, source: detourSource)
            detours.lineColor = const(AtlasPalette.ui(AtlasPalette.detour))
            detours.lineWidth = const(4)
            detours.lineCap = const("round")
            detours.lineDashPattern = const([0.1, 2])
            add(detours, below: AtlasStyle.Anchor.overlaysBelow)
        }

        func apply(to mapView: MLNMapView) {
            guard styleLoaded, let style = mapView.style, let desired else { return }

            style.layer(withIdentifier: AtlasStyle.Anchor.relief)?.isVisible = desired.showsRelief
            style.layer(withIdentifier: ID.contours)?.isVisible = desired.showsContours
            style.layer(withIdentifier: ID.contours + "-index")?.isVisible = desired.showsContours

            if appliedContours != .some(desired.contoursTrailID) {
                appliedContours = .some(desired.contoursTrailID)
                let source = style.source(withIdentifier: ID.contours) as? MLNShapeSource
                if let id = desired.contoursTrailID,
                   let url = Bundle.main.url(forResource: id, withExtension: "geojson") {
                    source?.url = url
                } else {
                    source?.shape = nil
                }
            }

            guard applied != desired.overlays else { return }
            applied = desired.overlays
            let o = desired.overlays

            (style.layer(withIdentifier: ID.route) as? MLNLineStyleLayer)?.lineOpacity =
                NSExpression(forConstantValue: o.isTrekActive ? 0.6 : 1)
            (style.source(withIdentifier: ID.route) as? MLNShapeSource)?.shape =
                polyline(o.routeDone.isEmpty ? o.routeAhead : Array(o.routeDone.dropLast()) + o.routeAhead)
            (style.source(withIdentifier: ID.routeDone) as? MLNShapeSource)?.shape = polyline(o.routeDone)
            (style.source(withIdentifier: ID.detours) as? MLNShapeSource)?.shape =
                MLNShapeCollectionFeature(shapes: o.detours.compactMap { polyline($0) as? MLNPolylineFeature })
            (style.source(withIdentifier: ID.closed) as? MLNShapeSource)?.shape =
                MLNShapeCollectionFeature(shapes: o.closedAreas.map { circle($0.center, radius: $0.radiusMeters) })
        }

        private func polyline(_ coordinates: [Coordinate]) -> MLNShape? {
            guard coordinates.count > 1 else { return nil }
            var points = coordinates.map(\.clCoordinate)
            return MLNPolylineFeature(coordinates: &points, count: UInt(points.count))
        }

        /// Geodesic-enough circle for areas of tens to hundreds of metres.
        private func circle(_ center: Coordinate, radius: Double) -> MLNPolygonFeature {
            let steps = 48
            let latDelta = radius / 110_540
            let lonDelta = radius / (111_320 * cos(center.latitude * .pi / 180))
            var points = (0...steps).map { i -> CLLocationCoordinate2D in
                let a = Double(i) / Double(steps) * 2 * .pi
                return CLLocationCoordinate2D(latitude: center.latitude + latDelta * sin(a),
                                              longitude: center.longitude + lonDelta * cos(a))
            }
            return MLNPolygonFeature(coordinates: &points, count: UInt(points.count))
        }
    }
}

// MARK: - Paper finish

/// Fine paper grain and a soft mist at the top and bottom edges, as in the
/// references. Purely decorative: drawn once, ignores touches.
struct PaperFinish: View {
    var body: some View {
        ZStack {
            Canvas(rendersAsynchronously: true) { context, size in
                var rng = SeededGenerator(seed: 0x5EED)
                let count = Int(size.width * size.height / 90)
                for _ in 0..<count {
                    let x = CGFloat.random(in: 0..<size.width, using: &rng)
                    let y = CGFloat.random(in: 0..<size.height, using: &rng)
                    let dark = Bool.random(using: &rng)
                    let s = CGFloat.random(in: 0.6...1.4, using: &rng)
                    context.fill(Path(CGRect(x: x, y: y, width: s, height: s)),
                                 with: .color(dark ? Color(hex: 0x5A5045, opacity: 0.07) : .white.opacity(0.10)))
                }
            }
            VStack(spacing: 0) {
                LinearGradient(colors: [AtlasPalette.paperColor.opacity(0.85), AtlasPalette.paperColor.opacity(0)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 120)
                Spacer(minLength: 0)
                LinearGradient(colors: [AtlasPalette.paperColor.opacity(0), AtlasPalette.paperColor.opacity(0.7)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 140)
            }
        }
        .drawingGroup()
    }
}

/// Deterministic random numbers so the grain doesn't shimmer between redraws.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

/// Compass for the vintage map: appears when the map is rotated; tap for north-up.
struct AtlasCompassButton: View {
    let heading: Double
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Image(systemName: "location.north.fill")
                    .font(NewspaperFont.system(size: 16, weight: .semibold))
                    .foregroundStyle(AtlasPalette.oxblood)
                    .rotationEffect(.degrees(-heading))
            }
            .frame(width: 44, height: 44)
            .glass(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Compass, reset to north")
        .opacity(abs(heading.truncatingRemainder(dividingBy: 360)) > 1 ? 1 : 0)
        .animation(.easeInOut(duration: 0.2), value: heading == 0)
    }
}
