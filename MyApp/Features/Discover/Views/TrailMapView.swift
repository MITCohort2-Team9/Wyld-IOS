import SwiftUI
import MapKit

// Colours for the route drawn on Apple Maps. Orange-red stands apart from the map's greens
// and from every rarity colour used on the find pins.
enum TrekMapStyle {
    static let route = WyldColor.mapRoute
    static let routeCasing = WyldColor.mapRouteCasing
    static let checkpoint = WyldColor.mapInk
}

// The trek's real route (OpenStreetMap geometry from TrekCatalog) on Apple Maps, with start
// and end markers and a photo pin for each "What to expect now" find, ringed in its rarity colour.
// Used on the trail page, the full-screen map and the find viewer.
struct TrailMapView: View {
    @Environment(AppEnvironment.self) private var env
    let trek: Trek
    let selectedRoute: Int
    var showsFinds = true
    // A find drawn larger, with the others faded (the find viewer).
    var highlightedFind: Int? = nil
    var pinSize: CGFloat = 34
    var showsCheckpoints = false
    var showsPlaces = false
    var showsRouteLabel = true
    var isInteractive = false
    // Camera for the full-screen map; small maps frame the trail themselves.
    var camera: Binding<MapCameraPosition>? = nil
    var onTapFind: ((Int) -> Void)? = nil
    var onTapCheckpoint: ((Checkpoint) -> Void)? = nil
    var onTapPlace: ((SpecialPlace) -> Void)? = nil

    @State private var ownCamera: MapCameraPosition?

    private var facts: TrekFacts { trek.facts }
    private var route: [CLLocationCoordinate2D] { facts.route.map(\.clCoordinate) }

    var body: some View {
        Map(position: camera ?? Binding(get: { ownCamera ?? trek.mapCamera() }, set: { ownCamera = $0 }),
            interactionModes: isInteractive ? .all : []) {
            if route.count > 1 {
                MapPolyline(coordinates: route)
                    .stroke(TrekMapStyle.routeCasing, style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
                MapPolyline(coordinates: route)
                    .stroke(TrekMapStyle.route, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }

            if let start = route.first {
                Annotation("Start", coordinate: start) { EndpointDot(isEnd: false) }
                    .annotationTitles(.hidden)
            }
            if route.count > 1, let end = route.last {
                Annotation("End", coordinate: end) { EndpointDot(isEnd: true) }
                    .annotationTitles(.hidden)
            }

            if route.count > 1, showsRouteLabel, highlightedFind == nil, trek.routes.indices.contains(selectedRoute) {
                Annotation(trek.routes[selectedRoute], coordinate: trek.pointAlongRoute(0.5), anchor: .top) {
                    RouteNameTag(name: trek.routes[selectedRoute])
                        .padding(.top, 8)
                }
                .annotationTitles(.hidden)
            }

            if showsCheckpoints, facts.isMapped {
                ForEach(facts.checkpoints) { cp in
                    Annotation(cp.name, coordinate: cp.coordinate.clCoordinate) {
                        CheckpointDot(index: cp.index)
                            .onTapGesture { onTapCheckpoint?(cp) }
                            .accessibilityLabel("Checkpoint \(cp.index), \(cp.name)")
                            .accessibilityAddTraits(.isButton)
                    }
                    .annotationTitles(.hidden)
                }
            }

            if showsPlaces {
                ForEach(facts.specialPlaces) { place in
                    Annotation(place.name, coordinate: place.coordinate.clCoordinate, anchor: .bottom) {
                        PlacePin(symbol: place.kind.systemImage)
                            .onTapGesture { onTapPlace?(place) }
                            .accessibilityLabel("\(place.kind.label), \(place.name)")
                            .accessibilityAddTraits(.isButton)
                    }
                    .annotationTitles(.hidden)
                }
            }

            if showsFinds {
                ForEach(trek.finds.indices, id: \.self) { i in
                    Annotation(trek.finds[i].name, coordinate: trek.findCoordinate(i), anchor: .bottom) {
                        findPin(i)
                    }
                    .annotationTitles(.hidden)
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
        .mapControlVisibility(.hidden)
        .accessibilityLabel("Map of \(facts.routeName) at \(trek.name)")
    }

    @ViewBuilder private func findPin(_ i: Int) -> some View {
        let find = trek.finds[i]
        let isHighlighted = highlightedFind == i
        let pin = FindMapPin(imageName: trek.findImageName(i), symbol: find.symbol,
                             size: isHighlighted ? pinSize * 1.35 : pinSize, rarity: trek.rarity(of: find, nature: env.nature))
            .opacity(highlightedFind == nil || isHighlighted ? 1 : 0.45)
            .zIndex(isHighlighted ? 1 : 0)
        if let onTapFind {
            pin
                .onTapGesture { onTapFind(i) }
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("\(find.name), \(trek.rarity(of: find, nature: env.nature).rawValue), \(find.when)")
        } else {
            pin.accessibilityLabel("\(find.name), \(trek.rarity(of: find, nature: env.nature).rawValue), \(find.when)")
        }
    }
}

// The route's name, drawn on the route.
struct RouteNameTag: View {
    let name: String

    var body: some View {
        Text(name)
            .font(AppFont.system(size: 12, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .frame(height: 22)
            .background(TrekMapStyle.route, in: Capsule())
            .overlay(Capsule().stroke(.white, lineWidth: 1.5))
            .fixedSize()
            .accessibilityLabel("Route: \(name)")
    }
}

// White dot with the route colour for the start; a flag for the end.
private struct EndpointDot: View {
    let isEnd: Bool

    var body: some View {
        ZStack {
            Circle().fill(isEnd ? TrekMapStyle.route : .white)
            Circle().stroke(isEnd ? .white : TrekMapStyle.route, lineWidth: 3)
            if isEnd {
                Image(systemName: "flag.fill")
                    .font(AppFont.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: isEnd ? 22 : 14, height: isEnd ? 22 : 14)
        .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
        .accessibilityLabel(isEnd ? "End of the route" : "Start of the route")
    }
}

// Numbered checkpoint on the route.
private struct CheckpointDot: View {
    let index: Int

    var body: some View {
        Text("\(index)")
            .font(AppFont.system(size: 11, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(TrekMapStyle.checkpoint, in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
    }
}

// Viewpoint, landmark, historic feature or water point.
private struct PlacePin: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(AppFont.system(size: 12, weight: .semibold))
            .foregroundStyle(TrekMapStyle.checkpoint)
            .frame(width: 28, height: 28)
            .background(.white, in: Circle())
            .overlay(Circle().stroke(TrekMapStyle.checkpoint.opacity(0.6), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
    }
}

// A round photo ringed in the find's rarity colour, with a small point underneath.
struct FindMapPin: View {
    static let tail: CGFloat = 7
    let imageName: String
    let symbol: String
    let size: CGFloat
    var rarity: Rarity? = nil

    private var ring: Color { rarity?.color ?? .white }

    var body: some View {
        VStack(spacing: -1) {
            ZStack {
                if trekImageExists(imageName) {
                    TrekPhotoView(imageName: imageName)
                } else {
                    Color.wyld.forestMid
                    Image(systemName: symbol)
                        .font(AppFont.system(size: size * 0.42))
                        .foregroundStyle(.white)
                }
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(Circle().stroke(ring, lineWidth: rarity == nil ? 2.5 : 3.5))
            .overlay(Circle().inset(by: -1.75).stroke(rarity?.mapEdge ?? .clear, lineWidth: 0.75))
            PinTail()
                .fill(ring)
                .frame(width: 10, height: Self.tail)
        }
        .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
        .frame(height: size + Self.tail)
    }
}

// Downward triangle under a map pin.
private struct PinTail: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

extension Trek {
    // Roughly where along the route the i-th find was reported (community posts carry no coordinates).
    func findSpot(_ i: Int) -> (route: Int, t: CGFloat) {
        let along: [CGFloat] = [0.3, 0.62, 0.88, 0.45]
        return (0, along[i % along.count])
    }

    // The point a fraction `t` of the way along the route, by walking distance.
    func pointAlongRoute(_ t: CGFloat) -> CLLocationCoordinate2D {
        let points = facts.route.map(\.clCoordinate)
        guard points.count > 1 else { return points.first ?? CLLocationCoordinate2D() }
        var lengths: [Double] = []
        for k in 1..<points.count {
            let a = CLLocation(latitude: points[k - 1].latitude, longitude: points[k - 1].longitude)
            let b = CLLocation(latitude: points[k].latitude, longitude: points[k].longitude)
            lengths.append(a.distance(from: b))
        }
        var remaining = lengths.reduce(0, +) * Double(max(0, min(1, t)))
        for k in 1..<points.count {
            let segment = lengths[k - 1]
            if remaining <= segment, segment > 0 {
                let f = remaining / segment
                let a = points[k - 1], b = points[k]
                return CLLocationCoordinate2D(latitude: a.latitude + (b.latitude - a.latitude) * f,
                                              longitude: a.longitude + (b.longitude - a.longitude) * f)
            }
            remaining -= segment
        }
        return points[points.count - 1]
    }

    // Approximate spot of the i-th find: along the route, or around the start when there's no mapped route.
    func findCoordinate(_ i: Int) -> CLLocationCoordinate2D {
        if facts.isMapped { return pointAlongRoute(findSpot(i).t) }
        let start = facts.route.first?.clCoordinate ?? CLLocationCoordinate2D()
        let bearings: [Double] = [35, 120, 230, 300]
        let distances: [Double] = [260, 430, 600, 350]
        let b = bearings[i % bearings.count] * .pi / 180
        let d = distances[i % distances.count]
        return CLLocationCoordinate2D(latitude: start.latitude + d * cos(b) / 111_320,
                                      longitude: start.longitude + d * sin(b) / (111_320 * cos(start.latitude * .pi / 180)))
    }

    // Camera that fits the route and the finds. `bottomShare` leaves that share of the
    // view free at the bottom (for a panel drawn over the map).
    func mapCamera(bottomShare: Double = 0, topShare: Double = 0) -> MapCameraPosition {
        var coordinates = facts.route.map(\.clCoordinate)
        coordinates += finds.indices.map(findCoordinate)
        let points = coordinates.map(MKMapPoint.init)
        guard let first = points.first else { return .automatic }
        var minX = first.x, maxX = first.x, minY = first.y, maxY = first.y
        for p in points {
            minX = min(minX, p.x); maxX = max(maxX, p.x)
            minY = min(minY, p.y); maxY = max(maxY, p.y)
        }
        // At least ~1.2 km across so a single point or a short route isn't zoomed right in.
        let minSpan = 1_200 * MKMapPointsPerMeterAtLatitude(first.coordinate.latitude)
        var width = max(maxX - minX, minSpan), height = max(maxY - minY, minSpan)
        let midX = (minX + maxX) / 2, midY = (minY + maxY) / 2
        width *= 1.35; height *= 1.35
        let free = max(0.05, 1 - bottomShare - topShare)
        let fullHeight = height / free
        let originY = midY - height / 2 - fullHeight * topShare
        return .rect(MKMapRect(x: midX - width / 2, y: originY, width: width, height: fullHeight))
    }
}
