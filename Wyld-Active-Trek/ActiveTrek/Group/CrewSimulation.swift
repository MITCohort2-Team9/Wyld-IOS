import SwiftUI
import CoreLocation

// MARK: - Group Trek (SIMULATED)
//
// There is no group-sync backend yet, so other crew members' positions cannot be
// real. Everything in this file is a clearly labelled SIMULATION: members are
// placed at fixed offsets around the explorer's own (real) position, so the group
// UI can be designed and demoed. Every screen that shows it says "Sample".
// Replace `CrewSimulation.positions` with live data once group sync exists.

/// One person in the crew of a group trek.
struct CrewMember: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    /// Pin colour (hex), picked from the vintage palette.
    let colorHex: UInt32

    var initials: String {
        let parts = name.split(separator: " ")
        let letters = parts.prefix(2).compactMap(\.first)
        return String(letters).uppercased()
    }

    var color: Color { Color(hex: colorHex) }

    private static let palette: [UInt32] = [0x6B7A3A, 0x7A2E2E, 0x2F4A5C, 0x8A6A2A, 0x4A3B5C]

    /// Builds the crew from names, leaving out "You".
    static func crew(named names: [String]) -> [CrewMember] {
        names
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && $0.caseInsensitiveCompare("you") != .orderedSame }
            .enumerated()
            .map { i, name in CrewMember(id: "crew-\(i)-\(name)", name: name, colorHex: palette[i % palette.count]) }
    }
}

/// Where a simulated member is, relative to the explorer.
struct CrewPosition: Identifiable, Hashable {
    let member: CrewMember
    let coordinate: CLLocationCoordinate2D
    /// Positive = ahead of you along the route.
    let metersAhead: Int
    let status: String
    var id: String { member.id }

    static func == (l: Self, r: Self) -> Bool { l.member == r.member && l.metersAhead == r.metersAhead }
    func hash(into h: inout Hasher) { h.combine(member); h.combine(metersAhead) }
}

enum CrewSimulation {
    /// Base offsets (m along the route) so the layout is stable and repeatable.
    private static let offsets: [Double] = [-140, 85, -180, 40, -60]
    /// How far each member drifts either side of their base offset over a few minutes,
    /// so "ahead / behind" changes and the group can spread out (then close up again).
    private static let drifts: [Double] = [60, 50, 150, 35, 70]
    private static let driftPeriod: Double = 240
    private static let statuses = ["Taking photos", "Walking", "Resting", "Walking", "Looking at the map"]

    /// Gap (m along the route) at which the group counts as spread out.
    static let spreadThreshold = 300

    /// SIMULATED positions for `crew`. On a mapped trail they spread along the
    /// route around your progress; on a GPS-only trail they sit around you.
    /// `time` (seconds on the trail) makes them drift slowly; 0 gives the base layout.
    static func positions(crew: [CrewMember], progressMeters: Double, geometry: RouteGeometry,
                          userLocation: CLLocation?, isMapped: Bool, time: TimeInterval = 0) -> [CrewPosition] {
        crew.enumerated().compactMap { i, member in
            let phase = Double(i) * 1.3
            let offset = offsets[i % offsets.count]
                + drifts[i % drifts.count] * sin(time / driftPeriod * 2 * .pi + phase) - drifts[i % drifts.count] * sin(phase)
            if isMapped {
                let along = min(max(progressMeters + offset, 0), geometry.length)
                let c = geometry.coordinate(atDistance: along)
                return CrewPosition(member: member, coordinate: c.clCoordinate,
                                    metersAhead: Int((along - progressMeters).rounded()),
                                    status: statuses[i % statuses.count])
            }
            guard let here = userLocation?.coordinate else { return nil }
            // Spread around you at 40–100 m, each on its own bearing.
            let bearing = Double(i) * 1.9 + 0.6
            let distance = 40 + Double(i) * 18
            let dLat = cos(bearing) * distance / 110_540
            let dLon = sin(bearing) * distance / (111_320 * cos(here.latitude * .pi / 180))
            return CrewPosition(member: member,
                                coordinate: CLLocationCoordinate2D(latitude: here.latitude + dLat, longitude: here.longitude + dLon),
                                metersAhead: Int(offset.rounded()), status: statuses[i % statuses.count])
        }
    }

    /// "120 m ahead" / "60 m behind" / "with you".
    static func relativeText(_ meters: Int) -> String {
        if abs(meters) < 25 { return "with you" }
        return meters > 0 ? "\(meters) m ahead" : "\(-meters) m behind"
    }

    /// How far apart the group is: from whoever is furthest behind to whoever is furthest
    /// ahead, counting you (at 0). nil when no one's position is known.
    static func spread(_ positions: [CrewPosition]) -> Int? {
        guard !positions.isEmpty else { return nil }
        let all = positions.map(\.metersAhead) + [0]
        return (all.max() ?? 0) - (all.min() ?? 0)
    }

    /// The member furthest from you, for the spread warning.
    static func furthest(_ positions: [CrewPosition]) -> CrewPosition? {
        positions.max { abs($0.metersAhead) < abs($1.metersAhead) }
    }
}

// MARK: - Views

/// Map pin for a simulated crew member: initials in a coloured disc with a cream ring.
struct CrewMemberPin: View {
    let member: CrewMember

    var body: some View {
        Text(member.initials)
            .font(AppFont.system(size: 11, weight: .bold, design: .serif))
            .foregroundStyle(Color(hex: 0xF4ECDA))
            .frame(width: 28, height: 28)
            .background(member.color, in: Circle())
            .overlay(Circle().strokeBorder(Color(hex: 0xF4ECDA), lineWidth: 2))
            .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
            .accessibilityLabel("\(member.name), sample position")
    }
}

/// Small chip under the top bar: "Crew · 3 · sample".
struct CrewChip: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "person.3.fill").font(AppFont.system(size: 12, weight: .semibold))
                Text("Crew · \(count)").font(AppFont.font(.footnote).weight(.semibold))
                Text("SAMPLE").font(AppFont.system(size: 9, weight: .bold, design: .monospaced))
                    .padding(.horizontal, 4).padding(.vertical, 1)
                    .background(Color(hex: 0xE8D9B5), in: RoundedRectangle(cornerRadius: 3))
            }
            .foregroundStyle(Color(hex: 0x2B2118))
            .padding(.horizontal, 12)
            .frame(minHeight: 34)
            .background(Color(hex: 0xF4ECDA), in: Capsule())
            .overlay(Capsule().strokeBorder(Color(hex: 0x2B2118).opacity(0.25), lineWidth: 1))
            .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Crew, \(count) members, sample positions")
        .accessibilityHint("Shows where your crew is")
    }
}

/// The crew roster during a group trek (simulated positions).
struct CrewSheet: View {
    let positions: [CrewPosition]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Your crew").font(AppFont.font(.title3).weight(.semibold)).foregroundStyle(Color(hex: 0x2B2118))
                    Text("Sample positions · group sync isn’t connected yet")
                        .font(AppFont.font(.footnote)).foregroundStyle(Color(hex: 0x6B5E4B))
                }
                Spacer()
                Button("Done") { dismiss() }.font(AppFont.font(.headline)).foregroundStyle(Color(hex: 0x7A2E2E))
            }
            ForEach(positions) { p in
                HStack(spacing: 12) {
                    CrewMemberPin(member: p.member)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.member.name).font(AppFont.font(.body).weight(.semibold)).foregroundStyle(Color(hex: 0x2B2118))
                        Text("\(p.status) · \(CrewSimulation.relativeText(p.metersAhead))")
                            .font(AppFont.font(.subheadline)).foregroundStyle(Color(hex: 0x6B5E4B))
                    }
                    Spacer()
                }
                .padding(12)
                .background(Color(hex: 0xFBF6EA), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: 0x2B2118).opacity(0.12)))
                .accessibilityElement(children: .combine)
            }
            if positions.isEmpty {
                Text("Crew positions appear once you have a GPS fix.")
                    .font(AppFont.font(.subheadline)).foregroundStyle(Color(hex: 0x6B5E4B))
            }
            Spacer(minLength: 0)
        }
        .padding(20)
    }
}
