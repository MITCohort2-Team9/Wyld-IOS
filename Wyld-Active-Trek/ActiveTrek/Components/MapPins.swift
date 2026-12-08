import SwiftUI

// GS / Map pin / … components, in the vintage atlas style: teardrop pins in
// oxblood (checkpoints) and olive (places), each with a cream centre.
// Pins point at their coordinate with the tip, so place them with a bottom anchor.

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

struct CheckpointPin: View {
    let state: CheckpointState
    var isSelected = false

    var body: some View {
        Group {
            switch state {
            case .locked:
                DropPin(fill: AtlasPalette.oxbloodFaded, width: 26) {
                    Image(systemName: "lock.fill").font(NewspaperFont.system(size: 6.5, weight: .bold))
                        .foregroundStyle(AtlasPalette.oxbloodFaded)
                }
            case .available:
                DropPin(fill: AtlasPalette.oxblood, width: 32) {
                    Image(systemName: "flag.fill").font(NewspaperFont.system(size: 8, weight: .bold))
                        .foregroundStyle(AtlasPalette.oxblood)
                }
            case .completed:
                DropPin(fill: AtlasPalette.oxblood, width: 28) {
                    Image(systemName: "checkmark").font(NewspaperFont.system(size: 7.5, weight: .heavy))
                        .foregroundStyle(AtlasPalette.oxblood)
                }
            }
        }
        .scaleEffect(isSelected ? 1.18 : 1, anchor: .bottom)
        .animation(.spring(duration: 0.3), value: state)
        .animation(.spring(duration: 0.3), value: isSelected)
    }
}

struct SpecialPlacePin: View {
    let place: SpecialPlace
    var showsLabel = true
    var isSelected = false

    var body: some View {
        DropPin(fill: AtlasPalette.olive, width: 28) {
            Image(systemName: place.kind.systemImage)
                .font(NewspaperFont.system(size: 7, weight: .bold))
                .foregroundStyle(AtlasPalette.olive)
        }
        .scaleEffect(isSelected ? 1.18 : 1, anchor: .bottom)
        // The label hangs under the tip without moving the tip off the coordinate.
        .overlay(alignment: .bottom) {
            if showsLabel {
                AtlasLabel(text: place.name)
                    .fixedSize()
                    .alignmentGuide(.bottom) { d in d[.top] - 2 }
            }
        }
        .animation(.spring(duration: 0.3), value: isSelected)
    }
}

/// Italic serif map label with a paper halo, as lettered on old survey maps.
struct AtlasLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(NewspaperFont.system(size: 11, weight: .medium, design: .serif).italic())
            .foregroundStyle(Color(hex: 0x4A4238))
            .shadow(color: AtlasPalette.paperColor, radius: 0.8)
            .shadow(color: AtlasPalette.paperColor, radius: 0.8)
            .shadow(color: AtlasPalette.paperColor, radius: 1.5)
            .lineLimit(1)
    }
}

struct RouteStartPin: View {
    var body: some View {
        Circle()
            .fill(AtlasPalette.cream)
            .frame(width: 16, height: 16)
            .overlay(Circle().strokeBorder(AtlasPalette.ink, lineWidth: 3.5))
            .shadow(color: .black.opacity(0.18), radius: 1.5, y: 1)
    }
}

struct RouteEndPin: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(AtlasPalette.ink)
            .frame(width: 20, height: 20)
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(AtlasPalette.cream, lineWidth: 2))
            .overlay(Rectangle().fill(AtlasPalette.cream).frame(width: 6, height: 6))
            .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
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
