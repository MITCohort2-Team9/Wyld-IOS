import SwiftUI

/// TM/06 · Discoveries — photo-led list of places documented along the trail,
/// followed by the explorer's own findings.
struct DiscoveriesView: View {
    @Environment(AppEnvironment.self) private var env
    let trail: Trail
    let discoveries: [TrailDiscovery]
    let findings: [Finding]

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("On this trail").font(WyldFont.displayL.weight(.bold)).foregroundStyle(WyldColor.textPrimary)
                    Text("Places people documented along \(trail.name)")
                        .font(NewspaperFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary)
                }

                if let hero = discoveries.first {
                    DiscoveryTile(discovery: hero, height: 170, showsSubtitle: true)
                }
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(Array(discoveries.dropFirst().enumerated()), id: \.element.id) { index, item in
                        DiscoveryTile(discovery: item, height: index % 3 == 0 ? 156 : 130, showsSubtitle: true)
                    }
                }

                if !findings.isEmpty {
                    Text("Your findings").font(WyldFont.titleS).foregroundStyle(WyldColor.textPrimary)
                        .padding(.top, 8)
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(findings) { finding in
                            FindingTile(finding: finding, image: env.store.photo(named: finding.photoFileName))
                        }
                    }
                }

                if discoveries.isEmpty && findings.isEmpty {
                    Text("Nothing documented on this trail yet. Findings you capture will appear here.")
                        .font(NewspaperFont.font(.subheadline)).foregroundStyle(WyldColor.textSecondary)
                        .padding(.top, 24)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 64)
            .padding(.bottom, 24)
        }
        .background(WyldColor.bgBase.ignoresSafeArea())
    }
}

private struct DiscoveryTile: View {
    let discovery: TrailDiscovery
    let height: CGFloat
    let showsSubtitle: Bool

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Fixed-size frame first, photo as overlay: a fill-scaled image otherwise
            // reports its full width and pushes the grid off screen.
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .overlay { Image(discovery.imageName).resizable().scaledToFill() }
                .clipped()
            LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 3) {
                Text(discovery.title).font(NewspaperFont.font(.headline)).foregroundStyle(.white)
                    .lineLimit(2)
                if showsSubtitle {
                    Text(discovery.subtitle).font(NewspaperFont.font(.caption2)).foregroundStyle(.white.opacity(0.85))
                        .lineLimit(2)
                }
            }
            .padding(10)
        }
        .overlay(alignment: .topLeading) {
            Text(discovery.category)
                .stampStyle(.white)
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 6))
                .padding(8)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}

private struct FindingTile: View {
    let finding: Finding
    let image: UIImage?

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: 130)
                .overlay {
                    if let image { Image(uiImage: image).resizable().scaledToFill() } else { WyldColor.lineSeparator }
                }
                .clipped()
            LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 2) {
                Text(finding.type ?? "Finding").font(NewspaperFont.font(.subheadline).weight(.semibold)).foregroundStyle(.white)
                Text(WyldFormat.capturedTime(finding.capturedAt)).font(NewspaperFont.font(.caption2)).foregroundStyle(.white.opacity(0.85))
            }
            .padding(10)
        }
        .overlay(alignment: .topLeading) {
            Text(syncLabel)
                .stampStyle(syncColor)
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 6))
                .padding(8)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var syncLabel: String {
        switch finding.syncState {
        case .queued: "Saved offline"
        case .uploading: "Uploading"
        case .pendingReview: "Pending review"
        case .failed: "Retrying"
        }
    }

    private var syncColor: Color {
        finding.syncState == .pendingReview ? WyldColor.statusWarning : WyldColor.textSecondary
    }
}
