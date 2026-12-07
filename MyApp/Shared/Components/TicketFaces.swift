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
                Text("WYLD · FIELD RECORD").font(.custom("MartianMono-SemiBold", fixedSize: 7.5)).tracking(1)
                Spacer()
                Text(record.content.numberText).font(.custom("MartianMono-SemiBold", fixedSize: 7.5))
            }
            .foregroundStyle(gold)

            Text(record.trail.destination.uppercased())
                .font(WyldType.displayFixed(28))
                .foregroundStyle(gold)
                .lineLimit(1).minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            Text("\(record.tier.title.uppercased()) · SCORE \(record.score.total) / 100 · \(record.dateText.uppercased())")
                .font(.custom("MartianMono-Medium", fixedSize: 6.5))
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
                        .font(.custom("MartianMono-Medium", fixedSize: 6.5))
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
                .font(.custom("MartianMono-SemiBold", fixedSize: 7))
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
                Text(group.rawValue).font(.system(size: 12, weight: .semibold)).foregroundStyle(paper)
                Spacer()
                Text("\(finds.count)").font(WyldType.displayFixed(18)).foregroundStyle(gold)
            }
            Text(finds.isEmpty ? "NONE LOGGED" : finds.map(TrekRecord.label(of:)).joined(separator: " · ").uppercased())
                .font(.custom("MartianMono-Medium", fixedSize: 6.5))
                .foregroundStyle(paper.opacity(0.6))
                .lineLimit(1)
            if !finds.isEmpty {
                HStack(spacing: 5) {
                    ForEach(finds.prefix(3)) { thumb($0) }
                    Text("Reported")
                        .font(.system(size: 7, weight: .semibold))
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
                Text("Photos captured").font(.system(size: 12, weight: .semibold)).foregroundStyle(paper)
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
            Text(label.uppercased()).font(.custom("MartianMono-Medium", fixedSize: 6.5)).foregroundStyle(paper.opacity(0.6))
            Text(date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)))
                .font(.custom("MartianMono-SemiBold", fixedSize: 22)).foregroundStyle(paper)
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
            Image(ticket.ticketImage).resizable()
        }
    }
}
