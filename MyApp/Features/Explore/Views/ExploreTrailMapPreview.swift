import SwiftUI

// Trail map preview on a detail page, with an "Open map" button.
struct ExploreTrailMapPreview: View {
    let style: ExploreTrailMapStyle
    let routeCount: Int
    var onOpen: (() -> Void)?

    var body: some View {
        ZStack(alignment: .topLeading) {
            switch style {
            case .photo:
                ExploreCoverPhoto(hash: "da8a074e10")
            case .illustrated:
                ExploreColor.mapIllustrationBackground
                vector("map_forest", 346, 142.619, -0.5, -0.5)
                vector("map_forest_patch", 91.4005, 35.8412, 29.31, 19.5)
                vector("map_water", 91.3664, 37.3785, 229.3, 114.5)
                vector("map_contour1", 320.8, 70.8001, 19.6, 79.6)
                vector("map_contour2", 320.8, 66.8001, 27.6, 63.6)
                vector("map_contour3", 320.8, 62.8002, 35.6, 47.6)
            }
            vector("route_main", 214.001, 104.001, 38, 58)
            if routeCount >= 2 { vector("route_long", 212.501, 107.318, 38.75, 58.75) }
            if routeCount >= 3 { vector("route_nature", 212.501, 102.501, 38.75, 58.75) }
            vector("map_start", 12, 12, 34, 154)
            vector("map_summit", 12, 12, 244, 54)

            Group {
                if let onOpen {
                    Button(action: onOpen) { openMapLabel }.buttonStyle(.plain)
                } else {
                    openMapLabel
                }
            }
            .offset(x: 12, y: 142)
        }
        .frame(height: 190)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .onTapGesture { onOpen?() }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Trail map preview")
    }

    // "Open map" button label.
    private var openMapLabel: some View {
        Text("Open map")
            .font(NewspaperFont.system(size: 14, weight: .semibold))
            .foregroundStyle(ExploreColor.schedule)
            .frame(width: 112, height: 36)
            .background(Capsule().fill(.white))
    }

    // Places one map drawing at its Figma position.
    private func vector(_ name: String, _ w: CGFloat, _ h: CGFloat, _ x: CGFloat, _ y: CGFloat) -> some View {
        Image("explore_\(name)")
            .resizable()
            .frame(width: w, height: h)
            .offset(x: x, y: y)
            .accessibilityHidden(true)
    }
}
