import SwiftUI

// "Open map" target: the trails at this place, the selected one drawn and labelled on the map,
// and a photo pin for each "What to expect now" find. Until the MapKit trail map is integrated.
struct TrailMapSheet: View {
    let trek: Trek
    @Binding var selectedRoute: Int
    @Environment(\.dismiss) private var dismiss
    @State private var story: StoryLaunch?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    TrailMapView(trek: trek, selectedRoute: selectedRoute) { i in
                        story = StoryLaunch(items: trek.findStories, start: i)
                    }
                    .frame(height: 340)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.top, 16)

                    VStack(spacing: 8) {
                        ForEach(Array(trek.routes.enumerated()), id: \.offset) { i, route in
                            routeRow(route, index: i)
                        }
                    }
                    .padding(.top, 16)

                    Text("Illustration with placeholder paths and sample find positions · real routes come from OpenStreetMap in the map module.")
                        .font(NewspaperFont.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
                        .padding(.top, 14)
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
            .background(Color.wyld.background)
            .navigationTitle("\(trek.name) map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.large])
        .sensoryFeedback(.selection, trigger: selectedRoute)
        .fullScreenCover(item: $story) { launch in
            PhotoStoryViewer(trek: trek, items: launch.items, start: launch.start)
        }
    }

    // Says what the list below is.
    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Trails at \(trek.name)")
                .font(WyldType.display(26, relativeTo: .title2))
                .foregroundStyle(Color.wyld.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("\(trek.routes.count) trails to choose from. Pick one to see it on the map; photo pins show what people have seen lately.")
                .font(NewspaperFont.system(size: 14))
                .foregroundStyle(Color.wyld.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // One trail. The selected one is filled and outlined, matching its solid line on the map.
    private func routeRow(_ route: String, index i: Int) -> some View {
        let selected = i == selectedRoute
        return Button {
            withAnimation(.snappy) { selectedRoute = i }
        } label: {
            HStack(spacing: 12) {
                RouteSwatch(selected: selected)
                VStack(alignment: .leading, spacing: 1) {
                    Text(route)
                        .font(NewspaperFont.system(size: 17))
                        .foregroundStyle(Color.wyld.textPrimary)
                    Text(selected ? "Shown on the map" : "Tap to show on the map")
                        .font(NewspaperFont.system(size: 12))
                        .foregroundStyle(selected ? Color.wyld.forest : Color.wyld.textSecondary)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(NewspaperFont.system(size: 20))
                    .foregroundStyle(selected ? Color.wyld.forest : Color.wyld.separator)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(selected ? Color.wyld.forestTint : Color.wyld.surfaceMuted,
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(selected ? Color.wyld.forest : .clear, lineWidth: 1.5)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// Small line sample: solid for the selected trail, dashed for the others (as on the map).
private struct RouteSwatch: View {
    let selected: Bool

    var body: some View {
        Canvas { ctx, size in
            var p = Path()
            p.move(to: CGPoint(x: 2, y: size.height / 2))
            p.addLine(to: CGPoint(x: size.width - 2, y: size.height / 2))
            if selected {
                ctx.stroke(p, with: .color(Color(hex: 0x7FA36D)), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                ctx.stroke(p, with: .color(Color(hex: 0x2E3A31)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            } else {
                ctx.stroke(p, with: .color(Color(hex: 0x2E3A31).opacity(0.5)), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [4, 4]))
            }
        }
        .frame(width: 28, height: 12)
        .accessibilityHidden(true)
    }
}
