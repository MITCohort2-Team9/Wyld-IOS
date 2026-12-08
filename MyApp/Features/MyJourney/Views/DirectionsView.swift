import SwiftUI

// Directions to the meet point for a scheduled pass, with Open in Maps.
struct DirectionsView: View {
    let passID: UUID

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private var pass: TrekPlan? { appState.scheduled.first { $0.id == passID } }

    var body: some View {
        ZStack(alignment: .topLeading) {
            JourneyMapBackground(image: "Journey/map-directions-visapur")

            JourneyCircleButton(systemImage: "chevron.left", size: 44, fill: .white.opacity(0.72),
                                tint: JourneyStyle.mapText, label: "Back") { dismiss() }
                .padding(.leading, 16)
                .padding(.top, JourneyStyle.y(58))

            VStack(spacing: 10) {
                MapControlsColumn()
                Image(systemName: "camera")
                    .font(NewspaperFont.system(size: 18, weight: .medium))
                    .foregroundStyle(JourneyStyle.mapText)
                    .frame(width: 52, height: 52)
                    .background(.white.opacity(0.9), in: Circle())
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.trailing, 16)
            .padding(.top, JourneyStyle.y(120))

            VStack { Spacer(); sheet }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .swipeBackEnabled()
    }

    private var destinationName: String {
        guard let pass else { return "" }
        return pass.trek.id == "visapur-fort" ? "Bhaje village trailhead, Malavli" : "\(pass.meetPoint) (sample)"
    }

    // White sheet with the route summary and buttons.
    private var sheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(Color.black.opacity(0.18)).frame(width: 36, height: 5)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            Text("Getting to the trailhead")
                .font(NewspaperFont.system(size: 20, weight: .bold))
                .foregroundStyle(JourneyStyle.mapText)
                .padding(.top, 18)

            VStack(spacing: 0) {
                place(symbol: "location", kicker: "From · current location", name: "MIT World Peace University, Kothrud")
                Divider().padding(.leading, 16)
                place(symbol: "mappin.and.ellipse", kicker: "To · trailhead", name: destinationName)
            }
            .frame(height: 130)
            .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.black.opacity(0.08)))
            .padding(.top, 14)

            Text("About 1 h 30 min by car · 52 km (estimate)")
                .font(NewspaperFont.system(size: 17, weight: .semibold))
                .foregroundStyle(JourneyStyle.mapText)
                .padding(.top, 16)

            Label("Forest entry fee at the base. Rules can change — confirm locally before you go.",
                  systemImage: "exclamationmark.triangle")
                .font(NewspaperFont.system(size: 13))
                .foregroundStyle(Color(hex: 0x8A5A12))
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(JourneyStyle.warning, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.top, 12)

            JourneyCapsuleButton(title: "Open directions", systemImage: "arrow.triangle.turn.up.right.diamond",
                                 height: 56, font: NewspaperFont.system(size: 17, weight: .semibold), action: openDirections)
                .padding(.top, 14)
                .padding(.bottom, 8)
        }
        .padding(.horizontal, 20)
        .background(
            JourneyStyle.sheet
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    // A start or end point row.
    private func place(symbol: String, kicker: String, name: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(NewspaperFont.system(size: 14)).foregroundStyle(JourneyStyle.mapBody).frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(kicker).font(NewspaperFont.system(size: 12)).foregroundStyle(JourneyStyle.mapBody)
                Text(name).font(NewspaperFont.system(size: 16)).foregroundStyle(JourneyStyle.mapText).lineLimit(1).minimumScaleFactor(0.85)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .frame(maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }

    // Apple Maps to the trailhead (sample: approximate coordinates for Bhaje village).
    private func openDirections() {
        let query: String
        if pass?.trek.id == "visapur-fort" {
            query = "daddr=18.7215,73.4865"
        } else {
            let name = pass?.meetPoint ?? ""
            query = "daddr=" + (name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")
        }
        if let url = URL(string: "maps://?\(query)") { openURL(url) }
    }
}
