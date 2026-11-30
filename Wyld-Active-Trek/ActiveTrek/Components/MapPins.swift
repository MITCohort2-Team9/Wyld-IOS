import SwiftUI

// GS / Map pin / … components.

struct CheckpointPin: View {
    let state: CheckpointState
    var isSelected = false

    var body: some View {
        ZStack {
            switch state {
            case .locked:
                Circle()
                    .fill(WyldColor.bgRaised)
                    .frame(width: 30, height: 30)
                    .overlay(Circle().strokeBorder(WyldColor.textTertiary, style: StrokeStyle(lineWidth: 1.5, dash: [3, 2.5])))
                Image(systemName: "lock.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(WyldColor.textTertiary)
            case .available:
                Circle()
                    .fill(WyldColor.accentYellow)
                    .frame(width: 34, height: 34)
                    .overlay(Circle().strokeBorder(WyldColor.lineInk, lineWidth: 2))
                Image(systemName: "flag.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(WyldColor.onYellow)
            case .completed:
                Circle()
                    .fill(WyldColor.statusSuccess)
                    .frame(width: 30, height: 30)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: 34, height: 34)
        .scaleEffect(isSelected ? 1.15 : 1)
        .shadow(color: .black.opacity(0.22), radius: 3, y: 2)
        .animation(.spring(duration: 0.3), value: state)
        .animation(.spring(duration: 0.3), value: isSelected)
    }
}

struct SpecialPlacePin: View {
    let place: SpecialPlace
    var showsLabel = true
    var isSelected = false

    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: place.kind.systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(WyldColor.bandViewpoint, in: RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white, lineWidth: 2).padding(-2))
                .shadow(color: .black.opacity(0.2), radius: 1.5, y: 2)
                .scaleEffect(isSelected ? 1.15 : 1)
            if showsLabel {
                Text(place.name)
                    .font(.caption2)
                    .foregroundStyle(WyldColor.textPrimary)
                    .lineLimit(1)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(WyldColor.bgRaised, in: RoundedRectangle(cornerRadius: 8))
                    .fixedSize()
            }
        }
        .animation(.spring(duration: 0.3), value: isSelected)
    }
}

struct RouteStartPin: View {
    var body: some View {
        Circle()
            .fill(WyldColor.bgRaised)
            .frame(width: 18, height: 18)
            .overlay(Circle().strokeBorder(WyldColor.lineInk, lineWidth: 4))
    }
}

struct RouteEndPin: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(WyldColor.lineInk)
            .frame(width: 24, height: 24)
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.white, lineWidth: 2))
            .overlay(Rectangle().fill(WyldColor.accentYellow).frame(width: 8, height: 8))
            .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
    }
}

/// GS / Map pin / You — blue dot with accuracy halo.
struct UserLocationPin: View {
    var body: some View {
        ZStack {
            Circle().fill(WyldColor.userLocation.opacity(0.18)).frame(width: 44, height: 44)
            Circle().fill(.white).frame(width: 18, height: 18)
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            Circle().fill(WyldColor.userLocation).frame(width: 13, height: 13)
        }
    }
}
