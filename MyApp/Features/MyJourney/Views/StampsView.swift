import SwiftUI

// Stamps: a grid of the trek stamps you have collected.
struct StampsView: View {
    let onAtlas: () -> Void
    @Environment(\.dismiss) private var dismiss

    private let stamps = ["stamp-1-karvi-in-bloom", "stamp-2-thrush", "stamp-3-blue-mormon", "stamp-4-bladderwort",
                          "stamp-5-smithia", "stamp-6-pond-heron", "stamp-7-crimson-rose", "stamp-8-locked"]
    private let names = ["Karvi in bloom", "Thrush", "Blue Mormon", "Bladderwort", "Smithia", "Pond heron", "Crimson Rose", "Locked stamp"]

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(stops: [.init(color: Color(hex: 0x13261B), location: 0),
                                   .init(color: Color(hex: 0x0D1A12), location: 0.6),
                                   .init(color: Color(hex: 0x080F0A), location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            Ellipse().fill(Color(hex: 0x2E7A39, opacity: 0.25))
                .frame(width: 520, height: 260)
                .blur(radius: 60)
                .position(x: -63 + 260, y: 520 + 130)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("FIELD STAMPS · 7 FINDS · SAMPLE")
                        .font(.martian(12))
                        .foregroundStyle(JourneyStyle.muted)
                        .padding(.leading, 20)
                        .padding(.top, JourneyStyle.y(170) - 56)
                    LazyVGrid(columns: [GridItem(.fixed(185), spacing: 0), GridItem(.fixed(185), spacing: 0)], spacing: -10) {
                        ForEach(Array(stamps.enumerated()), id: \.offset) { i, name in
                            Image("Journey/\(name)")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 185, height: 228)
                                .accessibilityLabel(names[i])
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 14)
                    .padding(.bottom, 120)
                }
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .top, spacing: 0) { header }
        }
        .toolbar(.hidden, for: .navigationBar)
        .swipeBackEnabled()
    }

    // Back button, title and the map button.
    private var header: some View {
        HStack(spacing: 12) {
            JourneyCircleButton(systemImage: "chevron.left", size: 40, label: "Back") { dismiss() }
            Text("Stamps").font(WyldType.display(36, relativeTo: .largeTitle)).foregroundStyle(JourneyStyle.text)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            JourneyCircleButton(systemImage: "map", label: "Atlas", action: onAtlas)
        }
        .padding(.leading, 16)
        .padding(.trailing, 16)
        .frame(height: 56)
    }
}
