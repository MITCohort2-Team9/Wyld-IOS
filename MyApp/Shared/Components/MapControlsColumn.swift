import SwiftUI

// Map / layers / locate column on the light map screens (DI/5.1, A/01, A/02).
struct MapControlsColumn: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(["map", "square.3.layers.3d", "location"], id: \.self) { symbol in
                Image(systemName: symbol)
                    .font(NewspaperFont.system(size: 16, weight: .medium))
                    .foregroundStyle(JourneyStyle.mapText)
                    .frame(width: 45, height: 48.6)
            }
        }
        .frame(width: 45, height: 146)
        .background(.white.opacity(0.9), in: Capsule())
        .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
        .accessibilityHidden(true)
    }
}
