import SwiftUI

// The illustrated trail map with the selected route's name and a photo pin for each
// "What to expect now" find. Used on the trail page, the routes sheet and the find viewer.
struct TrailMapView: View {
    let trek: Trek
    let selectedRoute: Int
    var showsFinds = true
    // A find drawn larger, with the others faded (the find viewer).
    var highlightedFind: Int? = nil
    var pinSize: CGFloat = 34
    var onTapFind: ((Int) -> Void)? = nil

    var body: some View {
        TrailMapPreview(routeCount: trek.routes.count, selected: selectedRoute, seed: trek.mapSeed)
            .overlay {
                GeometryReader { geo in
                    routeLabel(in: geo.size)
                    if showsFinds { pins(in: geo.size) }
                }
            }
    }

    // The selected route's name, on the route itself.
    @ViewBuilder private func routeLabel(in size: CGSize) -> some View {
        if trek.routes.indices.contains(selectedRoute), highlightedFind == nil {
            let p = TrailMapGeometry.labelPoint(route: selectedRoute, in: size)
            Text(trek.routes[selectedRoute])
                .font(NewspaperFont.system(size: 12))
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .frame(height: 22)
                .background(Color(hex: 0x2E3A31), in: Capsule())
                .overlay(Capsule().stroke(.white.opacity(0.9), lineWidth: 1.5))
                .fixedSize()
                .position(x: p.x, y: p.y)
                .id(selectedRoute)
                .transition(.opacity)
                .animation(.snappy, value: selectedRoute)
                .accessibilityLabel("Selected route: \(trek.routes[selectedRoute])")
        }
    }

    // One pin per find, its tip on the spot it was reported.
    private func pins(in size: CGSize) -> some View {
        let curves = TrailMapGeometry.routes(in: size)
        return ForEach(trek.finds.indices, id: \.self) { i in
            let spot = trek.findSpot(i)
            let p = curves[min(spot.route, curves.count - 1)].point(at: spot.t)
            let isHighlighted = highlightedFind == i
            let s = isHighlighted ? pinSize * 1.35 : pinSize
            let pin = FindMapPin(imageName: trek.findImageName(i), symbol: trek.finds[i].symbol, size: s)
                .opacity(highlightedFind == nil || isHighlighted ? 1 : 0.45)
                .position(x: p.x, y: p.y - (s + FindMapPin.tail) / 2)
                .zIndex(isHighlighted ? 1 : 0)
            if let onTapFind {
                pin
                    .onTapGesture { onTapFind(i) }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel("\(trek.finds[i].name), \(trek.finds[i].when)")
            } else {
                pin.accessibilityLabel("\(trek.finds[i].name), \(trek.finds[i].when)")
            }
        }
    }
}

// A round photo with a white ring and a small point underneath.
struct FindMapPin: View {
    static let tail: CGFloat = 7
    let imageName: String
    let symbol: String
    let size: CGFloat

    var body: some View {
        VStack(spacing: -1) {
            ZStack {
                if trekImageExists(imageName) {
                    TrekPhotoView(imageName: imageName)
                } else {
                    Color.wyld.forestMid
                    Image(systemName: symbol)
                        .font(NewspaperFont.system(size: size * 0.42))
                        .foregroundStyle(.white)
                }
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2.5))
            PinTail()
                .fill(.white)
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
    // Sample spot for the i-th find on the illustrated map: a route and how far along it.
    // Placeholder positions until finds carry real coordinates.
    func findSpot(_ i: Int) -> (route: Int, t: CGFloat) {
        let n = max(1, min(routes.count, 3))
        let along: [CGFloat] = [0.26, 0.74, 0.8, 0.4]
        return (i % n, along[i % along.count])
    }
}
