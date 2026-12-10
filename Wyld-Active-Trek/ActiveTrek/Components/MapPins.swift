import SwiftUI

// GS / Map pin / … components. Markers match the Discover trail map and sit centred
// on their coordinate.

/// Classic map-pin teardrop: a circle tapering to a point at the bottom centre.
struct PinDrop: Shape {
    func path(in rect: CGRect) -> Path {
        let r = rect.width / 2
        let center = CGPoint(x: rect.midX, y: rect.minY + r)
        let tip = CGPoint(x: rect.midX, y: rect.maxY)
        // The sides run from the tip to the circle's tangent points, which sit
        // ±α either side of straight down (y grows downward, so "down" is π/2).
        let d = tip.y - center.y
        let alpha = acos(min(1, r / d))
        var path = Path()
        path.move(to: tip)
        // Sweep from the lower-left tangent point, over the top, to the lower-right one.
        let start = Double.pi / 2 + alpha, end = Double.pi / 2 - alpha + 2 * .pi
        let steps = 40
        for i in 0...steps {
            let theta = start + (end - start) * Double(i) / Double(steps)
            path.addLine(to: CGPoint(x: center.x + r * cos(theta), y: center.y + r * sin(theta)))
        }
        path.closeSubpath()
        return path
    }
}

private struct DropPin<Glyph: View>: View {
    let fill: Color
    var width: CGFloat = 28
    @ViewBuilder let glyph: Glyph

    var body: some View {
        ZStack(alignment: .top) {
            PinDrop()
                .fill(fill)
                .overlay(PinDrop().stroke(.black.opacity(0.18), lineWidth: 0.6))
            Circle()
                .fill(AtlasPalette.cream)
                .frame(width: width * 0.52, height: width * 0.52)
                .overlay(glyph)
                .padding(.top, width * 0.24)
        }
        .frame(width: width, height: width * 1.32)
        .shadow(color: .black.opacity(0.22), radius: 2, y: 2)
    }
}

// Same look as the Discover trail map: round markers on the orange route.
struct CheckpointPin: View {
    let state: CheckpointState
    var isSelected = false

    var body: some View {
        ZStack {
            Circle().fill(fill)
            Circle().stroke(.white, lineWidth: 2)
            Image(systemName: symbol)
                .font(AppFont.system(size: 10, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: 24, height: 24)
        .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
        .scaleEffect(isSelected ? 1.25 : 1)
        .animation(.spring(duration: 0.3), value: state)
        .animation(.spring(duration: 0.3), value: isSelected)
    }

    private var fill: Color {
        switch state {
        case .locked: Color(hex: 0x8A8F8B)
        case .available: WyldColor.mapInk
        case .completed: WyldColor.mapRoute
        }
    }

    private var symbol: String {
        switch state {
        case .locked: "lock.fill"
        case .available: "flag.fill"
        case .completed: "checkmark"
        }
    }
}

struct SpecialPlacePin: View {
    let place: SpecialPlace
    var showsLabel = true
    var isSelected = false

    var body: some View {
        Image(systemName: place.kind.systemImage)
            .font(AppFont.system(size: 12, weight: .semibold))
            .foregroundStyle(WyldColor.mapInk)
            .frame(width: 28, height: 28)
            .background(.white, in: Circle())
            .overlay(Circle().stroke(WyldColor.mapInk.opacity(0.6), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
            .scaleEffect(isSelected ? 1.2 : 1)
            // The label hangs under the marker without moving it off the coordinate.
            .overlay(alignment: .bottom) {
                if showsLabel {
                    AtlasLabel(text: place.name)
                        .fixedSize()
                        .alignmentGuide(.bottom) { d in d[.top] - 4 }
                }
            }
            .animation(.spring(duration: 0.3), value: isSelected)
    }
}

/// Place name under its marker, with a white halo so it reads on any map.
struct AtlasLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(AppFont.system(size: 11, weight: .semibold))
            .foregroundStyle(WyldColor.mapInk)
            .shadow(color: .white, radius: 0.8)
            .shadow(color: .white, radius: 0.8)
            .shadow(color: .white, radius: 1.5)
            .lineLimit(1)
    }
}

struct RouteStartPin: View {
    var body: some View {
        Circle()
            .fill(.white)
            .frame(width: 14, height: 14)
            .overlay(Circle().stroke(WyldColor.mapRoute, lineWidth: 3))
            .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
    }
}

struct RouteEndPin: View {
    var body: some View {
        ZStack {
            Circle().fill(WyldColor.mapRoute)
            Circle().stroke(.white, lineWidth: 3)
            Image(systemName: "flag.fill")
                .font(AppFont.system(size: 9, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: 22, height: 22)
        .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
    }
}

/// GS / Map pin / You — ink-blue dot with a cream ring and soft accuracy halo.
struct UserLocationPin: View {
    var body: some View {
        ZStack {
            Circle().fill(AtlasPalette.you.opacity(0.16)).frame(width: 44, height: 44)
            Circle().fill(AtlasPalette.cream).frame(width: 18, height: 18)
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            Circle().fill(AtlasPalette.you).frame(width: 12, height: 12)
        }
    }
}
