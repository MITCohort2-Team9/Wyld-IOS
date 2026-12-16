import SwiftUI
import CoreLocation

// Map pin, chip and sheet for crew members (positions are SIMULATED, see CrewSimulation).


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
