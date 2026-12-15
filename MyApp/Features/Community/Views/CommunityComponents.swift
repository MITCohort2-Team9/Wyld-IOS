import SwiftUI

// Building blocks for the Community tab, on the same cream / ink / laterite palette as Explore
// and the trail page (Figma CO/8.1 and the Group Trek frames G/01–G/07).
enum CommunityColor {
    static let card = ExploreColor.bgRaised
    static let line = ExploreColor.lineSeparator
    static let ink = ExploreColor.textPrimary
    static let inkSoft = ExploreColor.textSecondary
    static let muted = ExploreColor.textTertiary
    static let action = ExploreColor.primaryButton      // laterite: Join, Volunteer
    static let nature = WyldPalette.olive                 // causes, verified finds
    static let gold = WyldPalette.gold
    static let segmentFill = ExploreColor.fillSegmented

    // Meters and the records chart: one olive hue (checked with the dataviz validator against
    // #FBF6EA: fill 5.6:1, fill vs track 4.6:1). The track is a lighter step of the same hue
    // with a hairline so it still reads on cream.
    static let meterFill = Color(hex: 0x56692F)
    static let meterMid = Color(hex: 0x9DAE72)
    static let meterTrack = Color(hex: 0xDCE2C8)
}

// MARK: - Cards

extension View {
    // Raised cream card with a hairline, as Explore's notices.
    func communityCard(radius: CGFloat = 18, padding: CGFloat = 14) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(CommunityColor.card))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(CommunityColor.line, lineWidth: 1))
    }
}

// Section title with an optional line under it and an optional trailing action.
struct CommunitySectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var action: (title: String, run: () -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(ExploreFont.titleS)
                    .foregroundStyle(CommunityColor.ink)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .font(NewspaperFont.system(size: 13))
                        .foregroundStyle(CommunityColor.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            if let action {
                Button(action: action.run) {
                    HStack(spacing: 3) {
                        Text(action.title)
                        Image(systemName: "chevron.right").font(NewspaperFont.system(size: 10))
                    }
                    .font(NewspaperFont.system(size: 14))
                    .foregroundStyle(CommunityColor.action)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// "Community posts · sample data" — the same honest note as the trail pages.
struct CommunitySampleNote: View {
    var text = "Community posts, people and numbers · sample data"
    var body: some View {
        Text(text)
            .font(NewspaperFont.system(size: 12))
            .foregroundStyle(CommunityColor.muted)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 8)
    }
}

// MARK: - People

// Initials on a two-tone circle (no photos of people in the sample data). Experts get an olive seal.
struct TrekkerAvatar: View {
    let trekker: Trekker
    var size: CGFloat = 40
    var showsBadge = true

    var body: some View {
        ZStack {
            LinearGradient(colors: [trekker.tint.opacity(0.85), trekker.tint], startPoint: .topLeading, endPoint: .bottomTrailing)
            Text(trekker.initials)
                .font(NewspaperFont.system(size: size * 0.38))
                .foregroundStyle(Color(hex: 0xF4ECDA))
                .minimumScaleFactor(0.5)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(.white.opacity(0.85), lineWidth: size > 50 ? 2.5 : 1.5))
        .overlay(alignment: .bottomTrailing) {
            if showsBadge, trekker.role != .explorer {
                Image(systemName: trekker.role.symbol)
                    .font(.system(size: size * 0.2, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: size * 0.36, height: size * 0.36)
                    .background(Circle().fill(trekker.role.isExpert ? CommunityColor.nature : CommunityColor.gold))
                    .overlay(Circle().strokeBorder(CommunityColor.card, lineWidth: 1.5))
                    .offset(x: 2, y: 2)
            }
        }
        .accessibilityHidden(true)
    }
}

// "✓ Herpetologist" / "⚑ Trail leader".
struct RoleBadge: View {
    let role: Trekker.Role
    var onPhoto = false

    var body: some View {
        if let label = role.label {
            HStack(spacing: 4) {
                Image(systemName: role.symbol).font(.system(size: 9, weight: .bold))
                Text(role.isExpert ? "Verified \(label.lowercased())" : label)
            }
            .font(NewspaperFont.system(size: 11))
            .foregroundStyle(onPhoto ? .white : (role.isExpert ? CommunityColor.nature : Color(hex: 0x8A6A2E)))
            .padding(.horizontal, 7)
            .frame(height: 20)
            .background(Capsule().fill(onPhoto ? .black.opacity(0.3) : (role.isExpert ? CommunityColor.nature.opacity(0.12) : CommunityColor.gold.opacity(0.16))))
        }
    }
}

// Filter chip styled like the segmented control above it: the selected chip is the white
// thumb with a soft shadow, the others sit on the same light track. No outline.
struct CommunityFilterChip: View {
    let label: String
    var selected = false

    var body: some View {
        Text(label)
            .font(NewspaperFont.system(size: 14))
            .foregroundStyle(selected ? CommunityColor.ink : CommunityColor.inkSoft)
            .padding(.horizontal, 14)
            .frame(height: 34)
            .background {
                Capsule().fill(selected ? CommunityColor.card : CommunityColor.segmentFill)
                    .shadow(color: .black.opacity(selected ? 0.1 : 0), radius: 3, y: 1)
            }
    }
}

// Follow / Following capsule.
struct FollowButton: View {
    let trekkerID: String
    @Environment(CommunityStore.self) private var store
    var compact = false

    var body: some View {
        let following = store.isFollowing(trekkerID)
        Button {
            withAnimation(.spring(duration: 0.3, bounce: 0.2)) { store.toggleFollow(trekkerID) }
        } label: {
            Text(following ? "Following" : "Follow")
                .font(NewspaperFont.system(size: compact ? 13 : 15))
                .foregroundStyle(following ? CommunityColor.ink : ExploreColor.bgBase)
                .padding(.horizontal, compact ? 12 : 18)
                .frame(height: compact ? 30 : 38)
                .background(Capsule().fill(following ? .clear : CommunityColor.ink))
                .overlay(Capsule().strokeBorder(CommunityColor.ink, lineWidth: 1.2))
                .frame(minHeight: 44)
                .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
        .sensoryFeedback(.selection, trigger: following)
        .accessibilityLabel(following ? "Following, double tap to unfollow" : "Follow")
    }
}

// Overlapping member initials + "8 going".
struct MemberStack: View {
    let ids: [String]
    let label: String
    var size: CGFloat = 26

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: -size * 0.3) {
                ForEach(ids.prefix(4), id: \.self) { id in
                    TrekkerAvatar(trekker: CommunitySamples.trekker(id), size: size, showsBadge: false)
                }
            }
            Text(label)
                .font(NewspaperFont.system(size: 13))
                .foregroundStyle(CommunityColor.inkSoft)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }
}

// MARK: - Finds

// A logged find as a small chip: kind symbol, name, verified tick, or a lock when the spot is hidden.
struct FindChip: View {
    let find: StoryFind
    var onPhoto = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: find.kind.symbol).font(.system(size: 10))
            Text(find.name).lineLimit(1)
            if find.verified { Image(systemName: "checkmark.seal.fill").font(.system(size: 10)).foregroundStyle(onPhoto ? .white : CommunityColor.nature) }
            if find.sensitive { Image(systemName: "lock.fill").font(.system(size: 9)) }
        }
        .font(NewspaperFont.system(size: 12))
        .foregroundStyle(onPhoto ? .white : CommunityColor.ink)
        .padding(.horizontal, 9)
        .frame(height: 26)
        .background(Capsule().fill(onPhoto ? .black.opacity(0.32) : ExploreColor.detailPanel))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(find.name)\(find.verified ? ", verified" : "")\(find.sensitive ? ", location hidden" : "")")
    }
}

// The rule for sensitive species: their exact spot is hidden on public maps.
struct SensitiveNote: View {
    var text = "Exact location hidden to protect sensitive species. Verified experts can still see it."
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lock.shield").font(.system(size: 13)).foregroundStyle(CommunityColor.nature)
            Text(text)
                .font(NewspaperFont.system(size: 12))
                .foregroundStyle(CommunityColor.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Dates

// Ticket-style date block: SAT / 13 / DEC.
struct DateStamp: View {
    let date: Date
    var onPhoto = false

    var body: some View {
        let p = CommunityDate.parts(date)
        VStack(spacing: 0) {
            Text(p.weekday).font(NewspaperFont.fixed(10)).tracking(0.8)
            Text(p.day).font(WyldType.displayFixed(24)).frame(height: 26)
            Text(p.month).font(NewspaperFont.fixed(10)).tracking(0.8)
        }
        .foregroundStyle(onPhoto ? CommunityColor.ink : CommunityColor.ink)
        .frame(width: 50, height: 62)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(ExploreColor.bgBase))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(CommunityColor.ink.opacity(0.7), lineWidth: 1))
        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(CommunityColor.ink.opacity(0.25), lineWidth: 0.6).padding(3))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(CommunityDate.short(date))
    }
}

// MARK: - Data displays (dataviz: meter, stat tiles, single-series bars)

// Meter: one ratio against a limit. Fill on a lighter step of the same hue; the figure sits beside it.
struct CommunityMeter: View {
    let value: Double
    let total: Double
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            let f = total > 0 ? min(max(value / total, 0), 1) : 0
            ZStack(alignment: .leading) {
                Capsule().fill(CommunityColor.meterTrack)
                    .overlay(Capsule().strokeBorder(CommunityColor.meterFill.opacity(0.18), lineWidth: 0.5))
                Capsule().fill(CommunityColor.meterFill)
                    .frame(width: f > 0 ? max(geo.size.width * f, height) : 0)
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

// Meter with its name and figure: "1,840 of 5,000 records" · 37 %.
struct LabeledMeter: View {
    let label: String
    let value: Int
    let total: Int
    let unit: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(NewspaperFont.system(size: 13))
                    .foregroundStyle(CommunityColor.inkSoft)
                Spacer(minLength: 8)
                Text("\(value.formatted()) of \(total.formatted())\(unit.isEmpty ? "" : " \(unit)")")
                    .font(NewspaperFont.system(size: 13))
                    .foregroundStyle(CommunityColor.ink)
                    .monospacedDigit()
            }
            CommunityMeter(value: Double(value), total: Double(total))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value) of \(total) \(unit), \(Int((Double(value) / Double(max(total, 1)) * 100).rounded())) percent")
    }
}

// Stat tile: label, value (auto-compact), optional note.
struct StatTile: View {
    let label: String
    let value: Int
    var note: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(NewspaperFont.system(size: 12))
                .foregroundStyle(CommunityColor.inkSoft)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Text(Self.compact(value))
                .font(WyldType.display(26, relativeTo: .title2))
                .foregroundStyle(CommunityColor.ink)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let note {
                Text(note)
                    .font(NewspaperFont.system(size: 11))
                    .foregroundStyle(CommunityColor.muted)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(CommunityColor.card))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(CommunityColor.line, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value)\(note.map { ", \($0)" } ?? "")")
    }

    // 1,284 / 12,400 / 128K. No decimal point: the newspaper face's full stop is too faint to read in figures.
    static func compact(_ n: Int) -> String {
        n >= 100_000 ? "\(n / 1000)K" : n.formatted()
    }
}

// Records per month: one series, one hue. The latest month is the accent, earlier months the
// lighter step (emphasis). Tap or drag across a bar to read its value.
struct MonthlyBars: View {
    let months: [(label: String, value: Int)]
    @State private var selected: Int?

    var body: some View {
        let maxValue = max(months.map(\.value).max() ?? 1, 1)
        let shown = selected ?? months.count - 1
        VStack(alignment: .leading, spacing: 8) {
            // Readout: the selected month (or the latest), so no number is printed on every bar.
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(months[shown].value.formatted())
                    .font(WyldType.display(22, relativeTo: .title3))
                    .foregroundStyle(CommunityColor.ink)
                    .monospacedDigit()
                Text("records in \(months[shown].label)")
                    .font(NewspaperFont.system(size: 13))
                    .foregroundStyle(CommunityColor.inkSoft)
            }
            .contentTransition(.numericText())
            GeometryReader { geo in
                let gap: CGFloat = 6
                let w = (geo.size.width - gap * CGFloat(months.count - 1)) / CGFloat(months.count)
                ZStack(alignment: .bottomLeading) {
                    // Recessive grid: baseline + half line.
                    VStack(spacing: 0) {
                        Spacer()
                        Rectangle().fill(CommunityColor.line.opacity(0.6)).frame(height: 0.5)
                        Spacer()
                        Rectangle().fill(CommunityColor.line).frame(height: 1)
                    }
                    HStack(alignment: .bottom, spacing: gap) {
                        ForEach(months.indices, id: \.self) { i in
                            UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4, style: .continuous)
                                .fill(i == shown ? CommunityColor.meterFill : CommunityColor.meterMid)
                                .frame(width: w, height: max(geo.size.height * CGFloat(months[i].value) / CGFloat(maxValue), 2))
                        }
                    }
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        let i = Int((g.location.x / (w + gap)).rounded(.down))
                        let clamped = min(max(i, 0), months.count - 1)
                        if clamped != selected { withAnimation(.easeOut(duration: 0.15)) { selected = clamped } }
                    })
            }
            .frame(height: 96)
            HStack(spacing: 6) {
                ForEach(months.indices, id: \.self) { i in
                    Text(months[i].label)
                        .font(NewspaperFont.system(size: 11))
                        .foregroundStyle(i == shown ? CommunityColor.ink : CommunityColor.muted)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: selected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Records per month")
        .accessibilityValue(months.map { "\($0.label) \($0.value)" }.joined(separator: ", "))
    }
}

// MARK: - Buttons

// Laterite capsule, as "Join group" in G/06.
struct CommunityPrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var style: Style = .filled
    let action: () -> Void

    enum Style { case filled, done, outline }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage { Image(systemName: systemImage).font(.system(size: 15, weight: .semibold)) }
                Text(title).font(NewspaperFont.system(size: 17))
            }
            .foregroundStyle(style == .filled ? Color.white : (style == .done ? CommunityColor.nature : CommunityColor.action))
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(Capsule().fill(style == .filled ? CommunityColor.action : (style == .done ? CommunityColor.nature.opacity(0.12) : .clear)))
            .overlay(Capsule().strokeBorder(style == .outline ? CommunityColor.action : .clear, lineWidth: 1.5))
            .contentShape(Capsule())
        }
        .buttonStyle(PressScaleStyle())
    }
}

// Floating bottom bar for a pushed page's main action.
struct CommunityBottomBar<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        content
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background {
                LinearGradient(colors: [ExploreColor.bgBase.opacity(0), ExploreColor.bgBase.opacity(0.95), ExploreColor.bgBase],
                               startPoint: .top, endPoint: .center)
                    .ignoresSafeArea()
            }
    }
}

// A row of stat tiles, all as tall as the tallest.
struct StatTileRow<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        HStack(alignment: .top, spacing: 8) { content }
            .fixedSize(horizontal: false, vertical: true)
    }
}
