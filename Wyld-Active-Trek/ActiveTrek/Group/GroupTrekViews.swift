import SwiftUI
import CoreLocation

// MARK: - Group Trek on the trail map
//
// The Trek / Group switch, the crew status card, quick messages ("pings"), the regroup
// point and the SOS options. Other members' positions and replies are SIMULATED (see
// CrewSimulation): there is no group-sync backend yet, and every screen says so.
// The SOS options that do reach people (calling 112, texting your location) are real.

/// A quick message to the crew.
enum CrewPing: String, CaseIterable, Identifiable {
    case waitForMe, imOK, takingBreak, headingBack

    var id: String { rawValue }

    var title: String {
        switch self {
        case .waitForMe: "Wait for me"
        case .imOK: "I’m OK"
        case .takingBreak: "Taking a break"
        case .headingBack: "Heading back"
        }
    }

    var systemImage: String {
        switch self {
        case .waitForMe: "hand.raised"
        case .imOK: "checkmark.circle"
        case .takingBreak: "cup.and.saucer"
        case .headingBack: "arrow.uturn.backward"
        }
    }

    /// The SAMPLE reply shown a moment later.
    var sampleReply: String {
        switch self {
        case .waitForMe: "Okay, waiting for you"
        case .imOK: "Got it, thanks"
        case .takingBreak: "We’ll slow down"
        case .headingBack: "See you at the trailhead"
        }
    }
}

/// "Trek" / "Group · 4" above the stats card during a group trek.
struct TrekGroupSwitch: View {
    @Binding var showsGroup: Bool
    /// Everyone on the trek, you included.
    let partySize: Int

    var body: some View {
        HStack(spacing: 2) {
            option("Trek", systemImage: "figure.hiking", selected: !showsGroup) { showsGroup = false }
            option(partySize > 1 ? "Group · \(partySize)" : "Group", systemImage: "person.3.fill", selected: showsGroup) { showsGroup = true }
        }
        .padding(3)
        .glass(Capsule())
        .sensoryFeedback(.selection, trigger: showsGroup)
    }

    private func option(_ title: String, systemImage: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy) { action() }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: systemImage).font(AppFont.system(size: 12, weight: .semibold))
                Text(title).font(AppFont.font(.subheadline).weight(.semibold))
            }
            .foregroundStyle(selected ? WyldColor.bgBase : WyldColor.textSecondary)
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background(selected ? WyldColor.lineInk : .clear, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// The Group side of the stats card: where everyone is, the regroup point, and
/// Message / Regroup / SOS.
struct GroupStatusCard: View {
    let positions: [CrewPosition]
    let crewCount: Int
    let isPaused: Bool
    /// Metres from you to the regroup point; nil when there's none or no GPS fix.
    let regroupDistance: Int?
    let hasRegroupPoint: Bool
    let onPing: (CrewPing) -> Void
    let onSetRegroup: () -> Void
    let onShowRegroup: () -> Void
    let onClearRegroup: () -> Void
    let onSOS: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Your crew").stampStyle()
                Spacer(minLength: 8)
                if let spread = CrewSimulation.spread(positions) {
                    Text("Spread \(spread) m")
                        .stampStyle(spread > CrewSimulation.spreadThreshold ? WyldColor.statusWarning : WyldColor.textTertiary)
                }
                if crewCount > 0 { SampleTag() }
            }

            ScrollView {
                VStack(spacing: 8) {
                    youRow
                    ForEach(positions) { row($0) }
                    if positions.isEmpty {
                        Text(crewCount == 0 ? "No one has joined yet. Share the invite link from your pass."
                                            : "Crew positions appear once you have a GPS fix.")
                            .font(AppFont.font(.footnote))
                            .foregroundStyle(WyldColor.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: 132)

            if hasRegroupPoint {
                regroupLine
            }

            HStack(spacing: 8) {
                Menu {
                    ForEach(CrewPing.allCases) { ping in
                        Button { onPing(ping) } label: { Label(ping.title, systemImage: ping.systemImage) }
                    }
                } label: {
                    pillLabel("Message", systemImage: "bubble.left", kind: .neutral)
                }
                .accessibilityHint("Sends a quick message to your crew")

                Button(action: hasRegroupPoint ? onClearRegroup : onSetRegroup) {
                    pillLabel(hasRegroupPoint ? "Clear" : "Regroup", systemImage: hasRegroupPoint ? "flag.slash" : "flag",
                              kind: .neutral)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(hasRegroupPoint ? "Clear regroup point" : "Set regroup point here")

                Button(action: onSOS) {
                    pillLabel("SOS", systemImage: "exclamationmark.triangle.fill", kind: .primary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Emergency help")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(WyldColor.bgSurface, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(WyldColor.lineSeparator, lineWidth: 1))
        .shadow(color: .black.opacity(0.16), radius: 7, y: 8)
    }

    private var youRow: some View {
        HStack(spacing: 10) {
            Circle().fill(WyldColor.userLocation)
                .frame(width: 14, height: 14)
                .overlay(Circle().strokeBorder(.white, lineWidth: 2.5))
                .frame(width: 28, height: 28)
            Text("You").font(AppFont.font(.subheadline).weight(.semibold)).foregroundStyle(WyldColor.textPrimary)
            Spacer(minLength: 8)
            Text(isPaused ? "Paused" : "On the trail · sharing")
                .font(AppFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func row(_ p: CrewPosition) -> some View {
        let far = abs(p.metersAhead) > CrewSimulation.spreadThreshold / 2
        return HStack(spacing: 10) {
            CrewMemberPin(member: p.member)
            VStack(alignment: .leading, spacing: 1) {
                Text(p.member.name).font(AppFont.font(.subheadline).weight(.semibold)).foregroundStyle(WyldColor.textPrimary)
                    .lineLimit(1)
                Text(p.status).font(AppFont.font(.caption)).foregroundStyle(WyldColor.textTertiary)
            }
            Spacer(minLength: 8)
            Text(CrewSimulation.relativeText(p.metersAhead))
                .font(AppFont.font(.footnote).weight(.semibold))
                .foregroundStyle(far ? WyldColor.statusWarning : WyldColor.textSecondary)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    private var regroupLine: some View {
        Button(action: onShowRegroup) {
            HStack(spacing: 8) {
                Image(systemName: "flag.fill").font(AppFont.system(size: 12, weight: .semibold))
                    .foregroundStyle(WyldColor.actionPrimary)
                Text("Regroup point").font(AppFont.font(.footnote).weight(.semibold)).foregroundStyle(WyldColor.textPrimary)
                Text(regroupDistance.map { $0 < 15 ? "· you’re here" : "· \(WyldFormat.distance(Double($0))) away" } ?? "")
                    .font(AppFont.font(.footnote)).foregroundStyle(WyldColor.textSecondary)
                Spacer(minLength: 4)
                Text("Show").font(AppFont.font(.footnote).weight(.semibold)).foregroundStyle(WyldColor.actionPrimaryText)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 36)
            .background(WyldColor.actionDangerSoft.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows the regroup point on the map")
    }

    private func pillLabel(_ title: String, systemImage: String, kind: PillKind) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage).font(AppFont.system(size: 13, weight: .semibold))
            Text(title).font(AppFont.font(.subheadline).weight(.semibold)).lineLimit(1)
        }
        .foregroundStyle(kind.foreground)
        .frame(maxWidth: .infinity)
        .frame(height: 44)
        .background(kind.background, in: Capsule())
        .contentShape(Capsule())
    }
}

/// "SAMPLE" tag, as on the crew chip.
struct SampleTag: View {
    var body: some View {
        Text("SAMPLE").font(AppFont.system(size: 9, weight: .bold, design: .monospaced))
            .foregroundStyle(WyldColor.textPrimary)
            .padding(.horizontal, 4).padding(.vertical, 1)
            .background(Color(hex: 0xE8D9B5), in: RoundedRectangle(cornerRadius: 3))
            .accessibilityLabel("Sample data")
    }
}

/// Map pin for the regroup point: a flag on a laterite disc.
struct RegroupPin: View {
    var body: some View {
        Image(systemName: "flag.fill")
            .font(AppFont.system(size: 13, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 32, height: 32)
            .background(WyldColor.actionPrimary, in: Circle())
            .overlay(Circle().strokeBorder(Color(hex: 0xF4ECDA), lineWidth: 2.5))
            .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
            .accessibilityLabel("Regroup point")
    }
}

enum CrewSOS {
    /// A text with your position, ready to send from Messages to whoever you choose.
    static func messageURL(trailName: String, location: CLLocation?) -> URL? {
        var body = "SOS: I need help on \(trailName)."
        if let c = location?.coordinate {
            body += String(format: " My location: https://maps.apple.com/?ll=%.5f,%.5f", c.latitude, c.longitude)
        }
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&=?+")
        guard let encoded = body.addingPercentEncoding(withAllowedCharacters: allowed) else { return nil }
        return URL(string: "sms:&body=\(encoded)")
    }

    /// India's single emergency number.
    static let emergencyCallURL = URL(string: "tel://112")
}
