import SwiftUI
import UIKit

// Distance slider in Filters that snaps to 10, 25, 50, 100 km or Any.
struct ExploreDistanceSlider: View {
    @Binding var stop: ExploreDistanceStop
    private let stops = ExploreDistanceStop.allCases

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Distance from you")
                    .font(NewspaperFont.system(size: 17, weight: .semibold))
                    .foregroundStyle(ExploreColor.textPrimary)
                Spacer()
                Text(stop.headerText)
                    .font(ExploreFont.martian(12, weight: 500))
                    .foregroundStyle(stop == .any ? ExploreColor.textPrimary : ExploreColor.primaryButton)
            }
            GeometryReader { geo in
                let inset: CGFloat = 18
                let trackWidth = geo.size.width - inset * 2
                let step = trackWidth / CGFloat(stops.count - 1)
                let knobX = inset + step * CGFloat(stop.rawValue)
                ZStack(alignment: .topLeading) {
                    Capsule().fill(ExploreColor.textPrimary.opacity(0.14))
                        .frame(width: trackWidth, height: 4).offset(x: inset, y: 16)
                    Capsule().fill(ExploreColor.textPrimary)
                        .frame(width: max(1, knobX - inset), height: 4).offset(x: inset, y: 16)
                    ForEach(stops) { s in
                        let x = inset + step * CGFloat(s.rawValue)
                        Circle().fill(s.rawValue <= stop.rawValue ? ExploreColor.textPrimary : ExploreColor.stopInactive)
                            .frame(width: 6, height: 6).offset(x: x - 3, y: 15)
                        Text(s.label)
                            .font(ExploreFont.martian(11, weight: 500))
                            .foregroundStyle(ExploreColor.textTertiary.opacity(s == stop ? 1 : 0.8))
                            .fixedSize()
                            .frame(width: 70, alignment: s == .km10 ? .leading : (s == .any ? .trailing : .center))
                            .offset(x: s == .km10 ? 0 : (s == .any ? geo.size.width - 70 : x - 35), y: 38)
                    }
                    Circle().fill(.white)
                        .frame(width: 28, height: 28)
                        .exploreShadow(opacity: 0.22, radius: 3, y: 2)
                        .offset(x: knobX - 14, y: 4)
                }
                .frame(width: geo.size.width, height: 60, alignment: .topLeading)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let index = Int(((value.location.x - inset) / step).rounded())
                            let new = ExploreDistanceStop(rawValue: min(max(index, 0), stops.count - 1)) ?? .any
                            if new != stop { withAnimation(.easeInOut(duration: 0.25)) { stop = new } }
                        }
                )
            }
            .frame(height: 60)
            .padding(.top, 8)
        }
        .frame(height: 92, alignment: .top)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Distance from you")
        .accessibilityValue(stop.headerText)
        .accessibilityAdjustableAction { direction in
            let i = stop.rawValue + (direction == .increment ? 1 : -1)
            if let s = ExploreDistanceStop(rawValue: i) { stop = s }
        }
    }
}
