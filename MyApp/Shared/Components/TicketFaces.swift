import SwiftUI

// Faces of a ticket filed from a real (recorded) trek. Sample tickets keep their
// Figma artwork; recorded ones are drawn from `TrekRecord`, so the printed numbers
// are always the trek's own.

/// Front: the live Adventure Card, scaled like a printed object.
struct RecordTicketFront: View {
    let record: TrekRecord
    var tilt: CGSize = .zero

    var body: some View {
        ScaledArtboard(size: AdventureCardFront.size) {
            AdventureCardFront(content: record.content, tilt: tilt)
        }
    }
}

/// Back: a field-guide page — finds by kind, photos, times, the postmark.
/// Laid out on a 280 × 622 canvas (the size My Journey flips tickets at).
struct RecordTicketBack: View {
    static let size = CGSize(width: 280, height: 622)
    let record: TrekRecord

    @Environment(AppEnvironment.self) private var env

    private let gold = WyldPalette.goldLight
    private let paper = Color(hex: 0xEDE3CC)

    var body: some View {
        ScaledArtboard(size: Self.size) {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(hex: 0x2A2119))
                Image(uiImage: PaperGrain.tile).resizable(resizingMode: .tile).opacity(0.35).blendMode(.screen)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                RoundedRectangle(cornerRadius: 4).strokeBorder(gold.opacity(0.6), lineWidth: 0.8).padding(10)
                content.padding(.horizontal, 22).padding(.vertical, 22)
            }
            .frame(width: Self.size.width, height: Self.size.height)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("WYLD · FIELD RECORD").font(NewspaperFont.fixed(7.5)).tracking(1)
                Spacer()
                Text(record.content.numberText).font(NewspaperFont.fixed(7.5))
            }
            .foregroundStyle(gold)

            Text(record.trail.destination.uppercased())
                .font(WyldType.displayFixed(28))
                .foregroundStyle(gold)
                .lineLimit(1).minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            Text("\(record.tier.title.uppercased()) · SCORE \(record.score.total) / 100 · \(record.dateText.uppercased())")
                .font(NewspaperFont.fixed(6.5))
                .foregroundStyle(paper.opacity(0.75))
                .frame(maxWidth: .infinity)
                .padding(.top, 2)

            rule.padding(.vertical, 10)

            ForEach(TrekRecord.FieldGroup.allCases, id: \.self) { group in
                fieldRow(group)
            }
            photosRow

            Spacer(minLength: 8)
            dashed
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(record.trail.startPlace.uppercased()) → \(record.trail.shortDestination.uppercased())")
                        .font(NewspaperFont.fixed(6.5))
                        .foregroundStyle(paper.opacity(0.7))
                        .lineLimit(1).minimumScaleFactor(0.6)
                    timeBlock("Start", record.session.startedAt)
                    timeBlock("Finish", record.session.endedAt ?? record.session.startedAt)
                }
                Spacer(minLength: 0)
                TicketStamp(trail: record.trail, date: record.session.endedAt ?? record.session.startedAt,
                            number: record.content.ticketNumber, ink: gold)
                    .frame(width: 104, height: 76)
                    .rotationEffect(.degrees(-8))
            }
            .padding(.top, 10)
            Text("WALK · NOTICE · KEEP")
                .font(NewspaperFont.fixed(7))
                .tracking(1)
                .foregroundStyle(gold)
                .padding(.top, 8)
        }
    }

    private var rule: some View { Rectangle().fill(gold.opacity(0.35)).frame(height: 0.6) }

    private var dashed: some View {
        Rectangle().fill(.clear).frame(height: 1)
            .overlay(Rectangle().stroke(gold.opacity(0.55), style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
    }

    private func fieldRow(_ group: TrekRecord.FieldGroup) -> some View {
        let finds = record.findings(in: group)
        return VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(group.rawValue).font(NewspaperFont.system(size: 12, weight: .semibold)).foregroundStyle(paper)
                Spacer()
                Text("\(finds.count)").font(WyldType.displayFixed(18)).foregroundStyle(gold)
            }
            Text(finds.isEmpty ? "NONE LOGGED" : finds.map(TrekRecord.label(of:)).joined(separator: " · ").uppercased())
                .font(NewspaperFont.fixed(6.5))
                .foregroundStyle(paper.opacity(0.6))
                .lineLimit(1)
            if !finds.isEmpty {
                HStack(spacing: 5) {
                    ForEach(finds.prefix(3)) { thumb($0) }
                    Text("Reported")
                        .font(NewspaperFont.system(size: 7, weight: .semibold))
                        .foregroundStyle(paper)
                        .padding(.horizontal, 6).frame(height: 14)
                        .background(Color.white.opacity(0.18), in: Capsule())
                        .accessibilityLabel("Reported, not yet verified")
                }
            }
            rule.padding(.top, 4)
        }
        .padding(.bottom, 6)
    }

    private var photosRow: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text("Photos captured").font(NewspaperFont.system(size: 12, weight: .semibold)).foregroundStyle(paper)
                Spacer()
                Text("\(record.findings.count)").font(WyldType.displayFixed(18)).foregroundStyle(gold)
            }
            HStack(spacing: 5) { ForEach(record.findings.prefix(5)) { thumb($0) } }
        }
    }

    @ViewBuilder private func thumb(_ finding: Finding) -> some View {
        if let image = env.store.photo(named: finding.photoFileName) {
            Image(uiImage: image).resizable().scaledToFill()
                .frame(width: 30, height: 22).clipShape(RoundedRectangle(cornerRadius: 3))
                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(gold.opacity(0.5), lineWidth: 0.5))
        }
    }

    private func timeBlock(_ label: String, _ date: Date) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label.uppercased()).font(NewspaperFont.fixed(6.5)).foregroundStyle(paper.opacity(0.6))
            Text(date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)))
                .font(NewspaperFont.fixed(22)).foregroundStyle(paper)
        }
    }

    private var accessibilityText: String {
        let groups = TrekRecord.FieldGroup.allCases.map { "\($0.rawValue): \(record.findings(in: $0).count)" }
        return "Back of the \(record.trail.destination) ticket. \(groups.joined(separator: ", ")). \(record.findings.count) photos."
    }
}

/// Either face of any ticket, for places that show one face (rising card, recap, Wrapped).
struct TicketFrontFace: View {
    let ticket: CompletedTrek

    var body: some View {
        if let record = ticket.record, !ticket.isPartial {
            RecordTicketFront(record: record)
        } else {
            SampleTicketFront(ticket: ticket)
        }
    }
}

// MARK: - Sample tickets, drawn live

// Sample tickets (SAMPLE data from the Figma file) are drawn with the same live
// Adventure Card as recorded ones, from the ticket's own text, so every word on
// them is set in the one WYLD typeface. The illustration is the Figma art with
// its printed text cropped away (`TicketArt/ticket_art_<id>`).
extension CompletedTrek {
    /// Trailhead town printed on the sample tickets' title plates and stamps.
    private static let sampleStartPlaces = [
        "lohagad-fort": "Lonavala", "kaas-plateau": "Satara", "devkund-waterfall": "Bhira",
        "andharban": "Pimpri", "visapur-fort": "Malavli",
    ]

    var startPlace: String { Self.sampleStartPlaces[id] ?? "Pune" }

    /// The date printed on the ticket, parsed from the sample's "14 Aug 2026".
    var printedDate: Date {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "d MMM yyyy"
        return f.date(from: date) ?? .now
    }

    var tier: RarityTier {
        switch rarity {
        case .common: .common
        case .uncommon: .uncommon
        case .rare: .rare
        case .epic: .epic
        case .legendary: .legendary
        }
    }

    /// Position in the sample stack, used as the ticket number.
    var sampleNumber: Int { (CompletedTrek.samples.firstIndex { $0.id == id } ?? 0) + 1 }

    var cardFace: AdventureCardFace {
        let d = printedDate
        let season: String = switch Calendar.current.component(.month, from: d) {
        case 6...9: "monsoon"
        case 10...11: "post-monsoon"
        case 12, 1, 2: "winter"
        default: "summer"
        }
        return AdventureCardFace(
            destination: name,
            subtitle: "\(startPlace) · Sahyadri · \(season)",
            numberText: String(format: "№ %03d", sampleNumber),
            tier: tier,
            dateText: d.formatted(.dateTime.day(.twoDigits).month(.abbreviated).year(.twoDigits)).uppercased(),
            distanceText: distance.uppercased(),
            durationText: duration.uppercased().replacingOccurrences(of: " ", with: ""),
            climbText: (climb ?? "—").uppercased(),
            questsText: "\(questsDone)/\(questsTotal)",
            artImageName: "ticket_art_\(id)",
            artSeed: id,
            route: [],
            stampTrailID: id,
            stampStartPlace: startPlace,
            stampDestination: shortName,
            stampDate: d,
            ticketNumber: sampleNumber,
            accessibilityText: "\(name) ticket, \(rarity.rawValue). \(date), \(distance), \(duration), quests \(questsDone) of \(questsTotal). Sample."
        )
    }
}

/// Front of a sample ticket.
struct SampleTicketFront: View {
    let ticket: CompletedTrek
    var tilt: CGSize = .zero

    var body: some View {
        ScaledArtboard(size: AdventureCardFront.size) {
            AdventureCardFront(face: ticket.cardFace, tilt: tilt)
        }
    }
}

/// Back of a sample ticket: the field record, from the ticket's own text.
struct SampleTicketBack: View {
    let ticket: CompletedTrek

    private let gold = WyldPalette.goldLight
    private let paper = Color(hex: 0xEDE3CC)

    var body: some View {
        ScaledArtboard(size: RecordTicketBack.size) {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(hex: 0x2A2119))
                Image(uiImage: PaperGrain.tile).resizable(resizingMode: .tile).opacity(0.35).blendMode(.screen)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                RoundedRectangle(cornerRadius: 4).strokeBorder(gold.opacity(0.6), lineWidth: 0.8).padding(10)
                content.padding(22)
            }
            .frame(width: RecordTicketBack.size.width, height: RecordTicketBack.size.height)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Back of the \(ticket.name) ticket. Finds: \(ticket.finds.joined(separator: ", ")). Quests \(ticket.questsDone) of \(ticket.questsTotal). Sample.")
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("WYLD · FIELD RECORD")
                Spacer()
                Text(String(format: "№ %03d", ticket.sampleNumber))
            }
            .font(NewspaperFont.fixed(9)).tracking(1)
            .foregroundStyle(gold)

            Text(ticket.name.uppercased())
                .font(WyldType.displayFixed(28))
                .foregroundStyle(gold)
                .lineLimit(1).minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            Text("\(ticket.rarity.rawValue.uppercased()) · \(ticket.date.uppercased()) · SAMPLE")
                .font(NewspaperFont.fixed(9))
                .foregroundStyle(paper.opacity(0.75))
                .frame(maxWidth: .infinity)
                .padding(.top, 2)

            rule.padding(.vertical, 10)
            row("Highest point", ticket.highestPoint)
            row("Steps", ticket.steps)
            row("Rarest find", ticket.rarestFind)
            list("Finds", ticket.finds)
            list("Quests · \(ticket.questsDone) of \(ticket.questsTotal)", ticket.quests)

            Spacer(minLength: 8)
            HStack(alignment: .bottom) {
                Text("Next time: \(ticket.nextQuest)")
                    .font(NewspaperFont.fixed(11))
                    .foregroundStyle(paper.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                TicketStamp(trailID: ticket.id, startPlace: ticket.startPlace, shortDestination: ticket.shortName,
                            date: ticket.printedDate, number: ticket.sampleNumber, ink: gold)
                    .frame(width: 104, height: 76)
                    .rotationEffect(.degrees(-8))
            }
            Text("WALK · NOTICE · KEEP")
                .font(NewspaperFont.fixed(9)).tracking(1)
                .foregroundStyle(gold)
                .padding(.top, 8)
        }
    }

    private var rule: some View { Rectangle().fill(gold.opacity(0.35)).frame(height: 0.6) }

    private func row(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(label).font(NewspaperFont.fixed(12)).foregroundStyle(paper.opacity(0.75))
                Spacer()
                Text(value).font(NewspaperFont.fixed(14)).foregroundStyle(gold)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            rule
        }
        .padding(.bottom, 6)
    }

    private func list(_ label: String, _ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(NewspaperFont.fixed(12)).foregroundStyle(paper.opacity(0.75))
            ForEach(items, id: \.self) { item in
                Text("· \(item)").font(NewspaperFont.fixed(13)).foregroundStyle(paper)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            rule.padding(.top, 3)
        }
        .padding(.bottom, 6)
    }
}
