import SwiftUI

// "Open map" target. Larger preview + route picker until the MapKit trail map is integrated.
struct TrailMapSheet: View {
    let trek: Trek
    @Binding var selectedRoute: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                TrailMapPreview(routeCount: trek.routes.count, selected: selectedRoute, seed: trek.mapSeed)
                    .frame(height: 360)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                ForEach(Array(trek.routes.enumerated()), id: \.offset) { i, route in
                    Button {
                        withAnimation(.snappy) { selectedRoute = i }
                    } label: {
                        HStack {
                            Text(route).font(NewspaperFont.system(size: 16, weight: .semibold)).foregroundStyle(Color.wyld.textPrimary)
                            Spacer()
                            if i == selectedRoute {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.wyld.forest)
                            }
                        }
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Text("Illustration with placeholder paths · real routes come from OpenStreetMap in the map module.")
                    .font(NewspaperFont.system(size: 12)).foregroundStyle(Color.wyld.textSecondary)
                Spacer()
            }
            .padding(20)
            .navigationTitle("\(trek.name) map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.large])
    }
}
