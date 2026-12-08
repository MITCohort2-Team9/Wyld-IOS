import SwiftUI

// Scheduled or saved passes in a two-column grid.
struct PassGrid: View {
    let items: [PassGridItem]
    let onTap: (PassGridItem) -> Void

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 16) {
                ForEach(items) { item in
                    Button { onTap(item) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            face(item)
                                .aspectRatio(1.96, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
                            Text(label(item))
                                .font(NewspaperFont.system(size: 11, weight: .semibold))
                                .foregroundStyle(JourneyStyle.text.opacity(0.75))
                                .lineLimit(1)
                        }
                    }
                    .buttonStyle(PressScaleStyle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
    }

    // The pass picture for an item.
    @ViewBuilder private func face(_ item: PassGridItem) -> some View {
        switch item {
        case .scheduled(let p): ScheduledPassFace(pass: p)
        case .saved(let s): SavedPassFace(saved: s)
        }
    }

    // VoiceOver label for an item.
    private func label(_ item: PassGridItem) -> String {
        switch item {
        case .scheduled(let p): "\(p.trek.name) · \(p.date.formatted(.dateTime.day().month(.abbreviated)))"
        case .saved(let s): s.trek.name
        }
    }
}
